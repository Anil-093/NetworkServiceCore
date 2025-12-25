import Foundation

/// Builds URLRequest from Endpoint configuration
struct RequestBuilder {
    private let config: NetworkConfig
    
    init(config: NetworkConfig) {
        self.config = config
    }
    
    /// Builds a URLRequest from an endpoint
    func buildRequest(from endpoint: Endpoint) throws -> URLRequest {
        let url = try buildURL(from: endpoint)
        var request = URLRequest(url: url)
        
        // Set HTTP method
        request.httpMethod = endpoint.method.rawValue
        
        // Set timeout
        request.timeoutInterval = endpoint.timeout ?? config.timeout
        
        // Add default headers
        for (key, value) in config.defaultHeaders {
            request.setValue(value, forHTTPHeaderField: key)
        }
        
        // Add endpoint-specific headers
        if let headers = endpoint.headers {
            for (key, value) in headers {
                request.setValue(value, forHTTPHeaderField: key)
            }
        }
        
        // Add body if present
        if let body = endpoint.body {
            request.httpBody = body
            // Set content type if not already set
            if request.value(forHTTPHeaderField: "Content-Type") == nil {
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            }
        }
        
        return request
    }
    
    /// Builds a multipart request for file upload
    func buildMultipartRequest(
        from endpoint: Endpoint,
        fileURL: URL,
        mimeType: String?,
        fieldName: String = "file"
    ) throws -> URLRequest {
        var request = try buildRequest(from: endpoint)
        
        let boundary = "Boundary-\(UUID().uuidString)"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        
        // Note: Body will be set by the upload task using stream
        return request
    }
    
    // MARK: - Private Helpers
    
    private func buildURL(from endpoint: Endpoint) throws -> URL {
        // Combine base URL with path
        guard let baseURL = URL(string: config.baseURL) else {
            throw NetworkError.invalidURL(config.baseURL)
        }
        
        guard let url = URL(string: endpoint.path, relativeTo: baseURL) else {
            throw NetworkError.invalidURL(endpoint.path)
        }
        
        // Add query items if present
        if let queryItems = endpoint.queryItems, !queryItems.isEmpty {
            guard var components = URLComponents(url: url, resolvingAgainstBaseURL: true) else {
                throw NetworkError.invalidURL(url.absoluteString)
            }
            
            components.queryItems = queryItems.map { URLQueryItem(name: $0.key, value: $0.value) }
            
            guard let finalURL = components.url else {
                throw NetworkError.invalidURL(url.absoluteString)
            }
            
            return finalURL
        }
        
        return url
    }
}

