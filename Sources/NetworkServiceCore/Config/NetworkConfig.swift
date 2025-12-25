import Foundation

/// Configuration object for NetworkService
public struct NetworkConfig {
    /// Base URL for all API requests
    public let baseURL: String
    
    /// Default timeout interval for requests (in seconds)
    public let timeout: TimeInterval
    
    /// Default headers applied to all requests
    public let defaultHeaders: [String: String]
    
    /// Logging level
    public let logLevel: LogLevel
    
    /// Maximum number of retry attempts
    public let maxRetries: Int
    
    /// Enable certificate pinning
    public let certificatePinningEnabled: Bool
    
    /// Pinned certificates (DER format)
    public let pinnedCertificates: [Data]
    
    /// Cache configuration
    public let cacheConfig: CacheConfig
    
    public init(
        baseURL: String,
        timeout: TimeInterval = 30,
        defaultHeaders: [String: String] = [:],
        logLevel: LogLevel = .none,
        maxRetries: Int = 3,
        certificatePinningEnabled: Bool = false,
        pinnedCertificates: [Data] = [],
        cacheConfig: CacheConfig = CacheConfig()
    ) {
        self.baseURL = baseURL
        self.timeout = timeout
        self.defaultHeaders = defaultHeaders
        self.logLevel = logLevel
        self.maxRetries = maxRetries
        self.certificatePinningEnabled = certificatePinningEnabled
        self.pinnedCertificates = pinnedCertificates
        self.cacheConfig = cacheConfig
    }
}

/// Cache configuration
public struct CacheConfig {
    /// Maximum memory cache size in bytes (default: 50 MB)
    public let memoryCapacity: Int
    
    /// Maximum disk cache size in bytes (default: 100 MB)
    public let diskCapacity: Int
    
    /// Cache expiration time in seconds (default: 1 hour)
    public let expirationTime: TimeInterval
    
    public init(
        memoryCapacity: Int = 50 * 1024 * 1024,
        diskCapacity: Int = 100 * 1024 * 1024,
        expirationTime: TimeInterval = 3600
    ) {
        self.memoryCapacity = memoryCapacity
        self.diskCapacity = diskCapacity
        self.expirationTime = expirationTime
    }
}

