import Foundation

/// Main entry point for the networking framework
public final class NetworkService {
    private let config: NetworkConfig
    private let client: URLSessionNetworkClient
    private let requestBuilder: RequestBuilder
    private let responseHandler: ResponseHandler
    private let uploadTask: UploadTask
    private let downloadTask: DownloadTask
    private let authProvider: AuthProvider
    private let refreshCoordinator: TokenRefreshCoordinator
    
    /// Initialize NetworkService with configuration
    public init(
        config: NetworkConfig,
        authProvider: AuthProvider? = nil,
        requestInterceptors: [RequestInterceptor] = [],
        responseInterceptors: [ResponseInterceptor] = []
    ) {
        self.config = config
        self.authProvider = authProvider ?? NoAuthProvider()
        self.refreshCoordinator = TokenRefreshCoordinator(authProvider: self.authProvider)
        
        self.client = URLSessionNetworkClient(
            config: config,
            authProvider: self.authProvider,
            requestInterceptors: requestInterceptors,
            responseInterceptors: responseInterceptors
        )
        
        self.requestBuilder = RequestBuilder(config: config)
        self.responseHandler = ResponseHandler()
        
        // Setup URLSession for uploads/downloads
        let sessionConfig = URLSessionConfiguration.default
        sessionConfig.timeoutIntervalForRequest = config.timeout
        let session = URLSession(configuration: sessionConfig)
        
        do {
            let cache = try NetworkCache(config: config.cacheConfig)
            self.uploadTask = UploadTask(session: session)
            self.downloadTask = DownloadTask(session: session, cache: cache)
        } catch {
            self.uploadTask = UploadTask(session: session)
            self.downloadTask = DownloadTask(session: session, cache: nil)
        }
    }
    
    // MARK: - Public API
    
    /// Execute a network request and decode the response
    public func request<T: Decodable>(endpoint: Endpoint) async throws -> T {
        let response = try await executeRequest(endpoint: endpoint)
        return try responseHandler.decode(response, as: T.self)
    }
    
    /// Execute a network request without decoding (returns raw data)
    public func request(endpoint: Endpoint) async throws {
        _ = try await executeRequest(endpoint: endpoint)
    }
    
    /// Upload a file
    public func upload(
        endpoint: Endpoint,
        fileURL: URL,
        mimeType: String? = nil
    ) async throws {
        let request = try requestBuilder.buildRequest(from: endpoint)
        
        let response = try await withRetry(
            policy: RetryPolicy(maxAttempts: config.maxRetries),
            method: endpoint.method
        ) {
            try await self.uploadTask.upload(
                request: request,
                fileURL: fileURL,
                mimeType: mimeType
            )
        }
        
        try responseHandler.validate(response)
    }
    
    /// Download a file from URL
    public func download(from url: String, cache: Bool = true) async throws -> URL {
        return try await downloadTask.download(from: url, useCache: cache)
    }
    
    // MARK: - Private Helpers
    
    private func executeRequest(endpoint: Endpoint) async throws -> NetworkResponse {
        let request = try requestBuilder.buildRequest(from: endpoint)
        
        let response = try await withRetry(
            policy: RetryPolicy(maxAttempts: config.maxRetries),
            method: endpoint.method
        ) {
            try await self.performRequest(request: request, endpoint: endpoint)
        }
        
        try responseHandler.validate(response)
        return response
    }
    
    private func performRequest(
        request: URLRequest,
        endpoint: Endpoint
    ) async throws -> NetworkResponse {
        do {
            // Execute with cache if applicable
            if endpoint.method == .get {
                return try await client.executeWithCache(
                    request: request,
                    cachePolicy: endpoint.cachePolicy
                )
            } else {
                return try await client.execute(request: request)
            }
        } catch NetworkError.unauthorized where endpoint.requiresAuth {
            // Handle 401 by refreshing token and retrying
            return try await handleUnauthorized(request: request, endpoint: endpoint)
        }
    }
    
    private func handleUnauthorized(
        request: URLRequest,
        endpoint: Endpoint
    ) async throws -> NetworkResponse {
        // Refresh token
        _ = try await refreshCoordinator.refresh()
        
        // Rebuild request with new token
        let newRequest = try requestBuilder.buildRequest(from: endpoint)
        
        // Retry request
        if endpoint.method == .get {
            return try await client.executeWithCache(
                request: newRequest,
                cachePolicy: endpoint.cachePolicy
            )
        } else {
            return try await client.execute(request: newRequest)
        }
    }
}

// MARK: - Convenience Methods

public extension NetworkService {
    /// Perform a GET request
    func get<T: Decodable>(path: String, queryItems: [String: String]? = nil) async throws -> T {
        let endpoint = SimpleEndpoint(
            path: path,
            method: .get,
            queryItems: queryItems
        )
        return try await request(endpoint: endpoint)
    }
    
    /// Perform a POST request
    func post<T: Decodable, B: Encodable>(
        path: String,
        body: B
    ) async throws -> T {
        let endpoint = try SimpleEndpoint(
            path: path,
            method: .post,
            body: body
        )
        return try await request(endpoint: endpoint)
    }
    
    /// Perform a PUT request
    func put<T: Decodable, B: Encodable>(
        path: String,
        body: B
    ) async throws -> T {
        let endpoint = try SimpleEndpoint(
            path: path,
            method: .put,
            body: body
        )
        return try await request(endpoint: endpoint)
    }
    
    /// Perform a DELETE request
    func delete(path: String) async throws {
        let endpoint = SimpleEndpoint(path: path, method: .delete)
        try await request(endpoint: endpoint)
    }
}

// MARK: - Simple Endpoint Implementation

private struct SimpleEndpoint: Endpoint {
    let path: String
    let method: HTTPMethod
    let queryItems: [String: String]?
    let body: Data?
    
    init(path: String, method: HTTPMethod, queryItems: [String: String]? = nil) {
        self.path = path
        self.method = method
        self.queryItems = queryItems
        self.body = nil
    }
    
    init<T: Encodable>(path: String, method: HTTPMethod, body: T) throws {
        self.path = path
        self.method = method
        self.queryItems = nil
        self.body = try JSONEncoder().encode(body)
    }
}

