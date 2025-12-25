import Foundation

/// Defines caching behavior for network requests
public enum CachePolicy: Equatable {
    /// Use default caching (cache GET requests)
    case `default`
    
    /// Never cache
    case noCache
    
    /// Always use cache if available, ignore expiration
    case cacheOnly
    
    /// Use cache if available and not expired, otherwise fetch from network
    case cacheFirst
    
    /// Always fetch from network, update cache
    case networkOnly
    
    /// Custom cache duration in seconds
    case custom(duration: TimeInterval)
}

