import Foundation

/// Mock network client for testing
public final class MockNetworkClient {
    public var mockResponses: [String: Result<Data, NetworkError>] = [:]
    public var requestDelay: TimeInterval = 0
    public var recordedRequests: [URLRequest] = []
    
    public init() {}
    
    /// Register a mock response for an endpoint path
    public func register(path: String, response: Result<Data, NetworkError>) {
        mockResponses[path] = response
    }
    
    /// Register a successful JSON response
    public func register<T: Encodable>(path: String, response: T) throws {
        let data = try JSONEncoder().encode(response)
        mockResponses[path] = .success(data)
    }
    
    /// Register an error response
    public func register(path: String, error: NetworkError) {
        mockResponses[path] = .failure(error)
    }
    
    /// Clear all mocks
    public func clearMocks() {
        mockResponses.removeAll()
        recordedRequests.removeAll()
    }
    
    /// Simulate a network request
    func performRequest(for endpoint: Endpoint) async throws -> Data {
        // Record request
        // Note: We don't have the full URLRequest here, so we'll just track the path
        
        // Simulate delay
        if requestDelay > 0 {
            try await Task.sleep(nanoseconds: UInt64(requestDelay * 1_000_000_000))
        }
        
        // Return mock response
        guard let result = mockResponses[endpoint.path] else {
            throw NetworkError.notFound
        }
        
        switch result {
        case .success(let data):
            return data
        case .failure(let error):
            throw error
        }
    }
}

