import Foundation

/// Disk-based cache for network responses
final class DiskCache {
    private let fileManager = FileManager.default
    private let cacheDirectory: URL
    private let capacity: Int
    private let lock = NSLock()
    
    init(capacity: Int) throws {
        self.capacity = capacity
        
        // Create cache directory
        let cachesDirectory = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first!
        self.cacheDirectory = cachesDirectory.appendingPathComponent("NetworkServiceCore", isDirectory: true)
        
        try fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }
    
    func get(key: String) -> Data? {
        lock.lock()
        defer { lock.unlock() }
        
        let fileURL = cacheDirectory.appendingPathComponent(key.sha256())
        
        guard fileManager.fileExists(atPath: fileURL.path),
              let data = try? Data(contentsOf: fileURL),
              let entry = try? JSONDecoder().decode(DiskCacheEntry.self, from: data) else {
            return nil
        }
        
        // Check expiration
        if entry.isExpired {
            try? fileManager.removeItem(at: fileURL)
            return nil
        }
        
        return entry.data
    }
    
    func set(key: String, value: Data, expiration: Date) {
        lock.lock()
        defer { lock.unlock() }
        
        let fileURL = cacheDirectory.appendingPathComponent(key.sha256())
        let entry = DiskCacheEntry(data: value, expiration: expiration)
        
        if let encoded = try? JSONEncoder().encode(entry) {
            try? encoded.write(to: fileURL)
        }
        
        // Evict old entries if over capacity
        evictIfNeeded()
    }
    
    func remove(key: String) {
        lock.lock()
        defer { lock.unlock() }
        
        let fileURL = cacheDirectory.appendingPathComponent(key.sha256())
        try? fileManager.removeItem(at: fileURL)
    }
    
    func clear() {
        lock.lock()
        defer { lock.unlock() }
        
        if let files = try? fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: nil) {
            for file in files {
                try? fileManager.removeItem(at: file)
            }
        }
    }
    
    private func evictIfNeeded() {
        guard let files = try? fileManager.contentsOfDirectory(
            at: cacheDirectory,
            includingPropertiesForKeys: [.fileSizeKey, .creationDateKey]
        ) else {
            return
        }
        
        let totalSize = files.compactMap { url -> Int? in
            try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize
        }.reduce(0, +)
        
        if totalSize > capacity {
            // Sort by creation date and remove oldest
            let sorted = files.compactMap { url -> (URL, Date)? in
                guard let date = try? url.resourceValues(forKeys: [.creationDateKey]).creationDate else {
                    return nil
                }
                return (url, date)
            }.sorted { $0.1 < $1.1 }
            
            var currentSize = totalSize
            for (url, _) in sorted {
                if currentSize <= capacity {
                    break
                }
                
                if let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                    try? fileManager.removeItem(at: url)
                    currentSize -= size
                }
            }
        }
    }
}

/// Disk cache entry
struct DiskCacheEntry: Codable {
    let data: Data
    let expiration: Date
    
    var isExpired: Bool {
        Date() > expiration
    }
}

