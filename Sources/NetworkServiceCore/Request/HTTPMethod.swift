import Foundation

/// HTTP request methods
public enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case patch = "PATCH"
    case delete = "DELETE"
    case head = "HEAD"
    case options = "OPTIONS"
    case trace = "TRACE"
    case connect = "CONNECT"
    
    /// Returns true if the method is considered idempotent (safe to retry)
    var isIdempotent: Bool {
        switch self {
        case .get, .head, .put, .delete, .options, .trace:
            return true
        case .post, .patch, .connect:
            return false
        }
    }
}

