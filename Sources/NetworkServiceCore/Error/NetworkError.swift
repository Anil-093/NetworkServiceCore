import Foundation

/// Unified error type for all networking operations
public enum NetworkError: Error, LocalizedError {
    /// Invalid URL provided
    case invalidURL(String)
    
    /// No internet connection
    case noConnection
    
    /// Request timed out
    case timeout
    
    /// Unauthorized (401)
    case unauthorized
    
    /// Forbidden (403)
    case forbidden
    
    /// Not found (404)
    case notFound
    
    /// Server error (5xx)
    case serverError(statusCode: Int)
    
    /// Client error (4xx)
    case clientError(statusCode: Int)
    
    /// Failed to decode response
    case decodingError(Error)
    
    /// Failed to encode request
    case encodingError(Error)
    
    /// Request was cancelled
    case cancelled
    
    /// Invalid response received
    case invalidResponse
    
    /// Certificate pinning failed
    case certificatePinningFailed
    
    /// Authentication failed
    case authenticationFailed
    
    /// Token refresh failed
    case tokenRefreshFailed
    
    /// File not found (for uploads)
    case fileNotFound
    
    /// Unknown error
    case unknown(Error)
    
    public var errorDescription: String? {
        switch self {
        case .invalidURL(let url):
            return "Invalid URL: \(url)"
        case .noConnection:
            return "No internet connection"
        case .timeout:
            return "Request timed out"
        case .unauthorized:
            return "Unauthorized access"
        case .forbidden:
            return "Access forbidden"
        case .notFound:
            return "Resource not found"
        case .serverError(let code):
            return "Server error (code: \(code))"
        case .clientError(let code):
            return "Client error (code: \(code))"
        case .decodingError(let error):
            return "Failed to decode response: \(error.localizedDescription)"
        case .encodingError(let error):
            return "Failed to encode request: \(error.localizedDescription)"
        case .cancelled:
            return "Request was cancelled"
        case .invalidResponse:
            return "Invalid response received"
        case .certificatePinningFailed:
            return "Certificate pinning validation failed"
        case .authenticationFailed:
            return "Authentication failed"
        case .tokenRefreshFailed:
            return "Failed to refresh authentication token"
        case .fileNotFound:
            return "File not found"
        case .unknown(let error):
            return "Unknown error: \(error.localizedDescription)"
        }
    }
    
    /// Maps URLError to NetworkError
    static func from(_ error: URLError) -> NetworkError {
        switch error.code {
        case .notConnectedToInternet, .networkConnectionLost:
            return .noConnection
        case .timedOut:
            return .timeout
        case .cancelled:
            return .cancelled
        default:
            return .unknown(error)
        }
    }
    
    /// Maps HTTP status code to NetworkError
    static func from(statusCode: Int) -> NetworkError? {
        switch statusCode {
        case 200...299:
            return nil
        case 401:
            return .unauthorized
        case 403:
            return .forbidden
        case 404:
            return .notFound
        case 400...499:
            return .clientError(statusCode: statusCode)
        case 500...599:
            return .serverError(statusCode: statusCode)
        default:
            return .invalidResponse
        }
    }
}

