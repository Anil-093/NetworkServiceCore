import Foundation

/// Two-tier cache (memory + disk) for network responses
final class NetworkCache {
    private let memoryCache: MemoryCache
    private let diskCache: DiskCache
    private let config: CacheConfig
    
    init(config: CacheConfig) throws {
        self.config = config
        self.memoryCache = MemoryCache(capacity: config.memoryCapacity)
        self.diskCache = try DiskCache(capacity: config.diskCapacity)
    }
    
    /// Get cached response
    func get(for key: String, policy: CachePolicy) -> Data? {
        switch policy {
        case .noCache, .networkOnly:
            return nil
        case .cacheOnly, .cacheFirst, .default:
            // Try memory first
            if let entry = memoryCache.get(key: key) {
                if !entry.isExpired || policy == .cacheOnly {
                    return entry.data
                }
            }
            
            // Try disk
            if let data = diskCache.get(key: key) {
                // Promote to memory cache
                let expiration = Date().addingTimeInterval(config.expirationTime)
                memoryCache.set(key: key, value: data, expiration: expiration)
                return data
            }
            
            return nil
        case .custom:
            return memoryCache.get(key: key)?.data ?? diskCache.get(key: key)
        }
    }
    
    /// Cache response
    func set(for key: String, data: Data, policy: CachePolicy) {
        guard shouldCache(policy: policy) else { return }
        
        let expiration: Date
        switch policy {
        case .custom(let duration):
            expiration = Date().addingTimeInterval(duration)
        default:
            expiration = Date().addingTimeInterval(config.expirationTime)
        }
        
        memoryCache.set(key: key, value: data, expiration: expiration)
        diskCache.set(key: key, value: data, expiration: expiration)
    }
    
    /// Remove cached response
    func remove(for key: String) {
        memoryCache.remove(key: key)
        diskCache.remove(key: key)
    }
    
    /// Clear all caches
    func clearAll() {
        memoryCache.clear()
        diskCache.clear()
    }
    
    private func shouldCache(policy: CachePolicy) -> Bool {
        switch policy {
        case .noCache:
            return false
        default:
            return true
        }
    }
    
    /// Generate cache key from request
    static func cacheKey(for request: URLRequest) -> String {
        var key = request.url?.absoluteString ?? ""
        
        if let body = request.httpBody {
            key += String(data: body, encoding: .utf8) ?? ""
        }
        
        return key.sha256()
    }
}

