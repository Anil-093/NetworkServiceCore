import Foundation

/// Represents a network response with data and metadata
public struct NetworkResponse {
    /// Response data
    public let data: Data
    
    /// HTTP response
    public let httpResponse: HTTPURLResponse
    
    /// Status code
    public var statusCode: Int {
        httpResponse.statusCode
    }
    
    /// Response headers
    public var headers: [AnyHashable: Any] {
        httpResponse.allHeaderFields
    }
    
    init(data: Data, response: URLResponse) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        
        self.data = data
        self.httpResponse = httpResponse
    }
}

