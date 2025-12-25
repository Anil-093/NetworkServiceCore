import Foundation

/// Interceptor that adds authentication headers to requests
final class AuthInterceptor: RequestInterceptor {
    private let authProvider: AuthProvider
    
    init(authProvider: AuthProvider) {
        self.authProvider = authProvider
    }
    
    func intercept(request: URLRequest) async throws -> URLRequest {
        var modifiedRequest = request
        
        // Add auth token if available
        if let token = await authProvider.getToken() {
            modifiedRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        
        return modifiedRequest
    }
}

