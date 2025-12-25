import Foundation

/// Protocol for providing authentication tokens
public protocol AuthProvider {
    /// Get the current auth token
    func getToken() async -> String?
    
    /// Refresh the auth token
    func refreshToken() async throws -> String
    
    /// Check if token refresh is needed
    func needsRefresh() async -> Bool
}

/// Default implementation that always returns nil
public final class NoAuthProvider: AuthProvider {
    public init() {}
    
    public func getToken() async -> String? {
        return nil
    }
    
    public func refreshToken() async throws -> String {
        throw NetworkError.authenticationFailed
    }
    
    public func needsRefresh() async -> Bool {
        return false
    }
}

