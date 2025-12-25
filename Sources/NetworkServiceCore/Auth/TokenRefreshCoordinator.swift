import Foundation

/// Coordinates token refresh to ensure only one refresh happens at a time
actor TokenRefreshCoordinator {
    private var refreshTask: Task<String, Error>?
    private let authProvider: AuthProvider
    
    init(authProvider: AuthProvider) {
        self.authProvider = authProvider
    }
    
    /// Refresh token, ensuring only one refresh happens at a time
    func refresh() async throws -> String {
        // If a refresh is already in progress, wait for it
        if let existingTask = refreshTask {
            return try await existingTask.value
        }
        
        // Start a new refresh task
        let task = Task<String, Error> {
            do {
                let token = try await authProvider.refreshToken()
                return token
            } catch {
                throw NetworkError.tokenRefreshFailed
            }
        }
        
        refreshTask = task
        
        defer {
            refreshTask = nil
        }
        
        return try await task.value
    }
}

