import Foundation

/// Protocol defining the network client interface
protocol NetworkClient {
    func execute(request: URLRequest) async throws -> NetworkResponse
}

/// URLSession-based network client implementation
final class URLSessionNetworkClient: NSObject, NetworkClient {
    private let session: URLSession
    private let config: NetworkConfig
    private let cache: NetworkCache?
    private let reachability: NetworkReachability
    private let certificatePinner: CertificatePinner
    private let requestInterceptors: [RequestInterceptor]
    private let responseInterceptors: [ResponseInterceptor]
    private let logger: NetworkLogger
    private let retryPolicy: RetryPolicy
    
    init(
        config: NetworkConfig,
        authProvider: AuthProvider,
        requestInterceptors: [RequestInterceptor] = [],
        responseInterceptors: [ResponseInterceptor] = []
    ) {
        self.config = config
        self.reachability = NetworkReachability()
        self.certificatePinner = CertificatePinner(
            pinnedCertificates: config.pinnedCertificates,
            enabled: config.certificatePinningEnabled
        )
        self.logger = NetworkLogger(logLevel: config.logLevel)
        self.retryPolicy = RetryPolicy(maxAttempts: config.maxRetries)
        
        // Setup cache
        do {
            self.cache = try NetworkCache(config: config.cacheConfig)
        } catch {
            print("Failed to initialize cache: \(error)")
            self.cache = nil
        }
        
        // Setup interceptors
        var allRequestInterceptors = requestInterceptors
        allRequestInterceptors.insert(AuthInterceptor(authProvider: authProvider), at: 0)
        self.requestInterceptors = allRequestInterceptors
        
        var allResponseInterceptors = responseInterceptors
        allResponseInterceptors.append(LoggingInterceptor(logger: logger))
        self.responseInterceptors = allResponseInterceptors
        
        // Configure URLSession
        let sessionConfig = URLSessionConfiguration.default
        sessionConfig.timeoutIntervalForRequest = config.timeout
        sessionConfig.requestCachePolicy = .reloadIgnoringLocalCacheData
        
        self.session = URLSession(
            configuration: sessionConfig,
            delegate: nil,
            delegateQueue: nil
        )
        
        super.init()
    }
    
    func execute(request: URLRequest) async throws -> NetworkResponse {
        // Check reachability
        guard reachability.checkConnection() else {
            throw NetworkError.noConnection
        }
        
        // Apply request interceptors
        var interceptedRequest = request
        for interceptor in requestInterceptors {
            interceptedRequest = try await interceptor.intercept(request: interceptedRequest)
        }
        
        // Log request
        logger.logRequest(interceptedRequest)
        
        // Execute request
        do {
            let (data, urlResponse) = try await session.data(for: interceptedRequest)
            var response = try NetworkResponse(data: data, response: urlResponse)
            
            // Apply response interceptors
            for interceptor in responseInterceptors {
                response = try await interceptor.intercept(response: response, request: interceptedRequest)
            }
            
            return response
        } catch let error as URLError {
            let networkError = NetworkError.from(error)
            logger.logError(networkError, for: interceptedRequest)
            throw networkError
        } catch {
            logger.logError(error, for: interceptedRequest)
            throw NetworkError.unknown(error)
        }
    }
    
    func executeWithCache(
        request: URLRequest,
        cachePolicy: CachePolicy
    ) async throws -> NetworkResponse {
        let cacheKey = NetworkCache.cacheKey(for: request)
        
        // Try cache first for certain policies
        if let cache = cache,
           let cachedData = cache.get(for: cacheKey, policy: cachePolicy) {
            // Create response from cached data
            let httpResponse = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: "HTTP/1.1",
                headerFields: ["X-Cache": "HIT"]
            )!
            return try NetworkResponse(data: cachedData, response: httpResponse)
        }
        
        // Execute network request
        let response = try await execute(request: request)
        
        // Cache response if applicable
        if let cache = cache, response.statusCode == 200 {
            cache.set(for: cacheKey, data: response.data, policy: cachePolicy)
        }
        
        return response
    }
}

