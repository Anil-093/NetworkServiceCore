import Foundation

/// Represents an API endpoint with all necessary request information
public protocol Endpoint {
    /// The path component of the URL (e.g., "/users/123")
    var path: String { get }
    
    /// HTTP method for the request
    var method: HTTPMethod { get }
    
    /// Query parameters to append to the URL
    var queryItems: [String: String]? { get }
    
    /// Request headers
    var headers: [String: String]? { get }
    
    /// Request body (for POST, PUT, PATCH)
    var body: Data? { get }
    
    /// Request timeout (overrides default if set)
    var timeout: TimeInterval? { get }
    
    /// Cache policy for this endpoint
    var cachePolicy: CachePolicy { get }
    
    /// Whether this request requires authentication
    var requiresAuth: Bool { get }
}

// Provide default implementations
public extension Endpoint {
    var queryItems: [String: String]? { nil }
    var headers: [String: String]? { nil }
    var body: Data? { nil }
    var timeout: TimeInterval? { nil }
    var cachePolicy: CachePolicy { .default }
    var requiresAuth: Bool { true }
}

/// Helper to create endpoint from Encodable body
public extension Endpoint {
    func encoded<T: Encodable>(_ body: T) throws -> Data {
        try JSONEncoder().encode(body)
    }
}

