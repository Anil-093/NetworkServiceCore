import Foundation

/// Thread-safe memory cache using NSCache
final class MemoryCache {
    private let cache = NSCache<NSString, CacheEntry>()
    private let lock = NSLock()
    
    init(capacity: Int) {
        cache.totalCostLimit = capacity
    }
    
    func get(key: String) -> CacheEntry? {
        lock.lock()
        defer { lock.unlock() }
        return cache.object(forKey: key as NSString)
    }
    
    func set(key: String, value: Data, expiration: Date) {
        lock.lock()
        defer { lock.unlock() }
        
        let entry = CacheEntry(data: value, expiration: expiration)
        cache.setObject(entry, forKey: key as NSString, cost: value.count)
    }
    
    func remove(key: String) {
        lock.lock()
        defer { lock.unlock() }
        cache.removeObject(forKey: key as NSString)
    }
    
    func clear() {
        lock.lock()
        defer { lock.unlock() }
        cache.removeAllObjects()
    }
}

/// Cache entry wrapper
final class CacheEntry {
    let data: Data
    let expiration: Date
    
    init(data: Data, expiration: Date) {
        self.data = data
        self.expiration = expiration
    }
    
    var isExpired: Bool {
        Date() > expiration
    }
}

