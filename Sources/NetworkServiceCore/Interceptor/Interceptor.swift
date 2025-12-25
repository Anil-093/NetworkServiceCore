import Foundation

/// Protocol for request interceptors
public protocol RequestInterceptor {
    /// Intercept and potentially modify a request before it's sent
    func intercept(request: URLRequest) async throws -> URLRequest
}

/// Protocol for response interceptors
public protocol ResponseInterceptor {
    /// Intercept a response after it's received
    func intercept(response: NetworkResponse, request: URLRequest) async throws -> NetworkResponse
}

/// Combined interceptor protocol
public protocol Interceptor: RequestInterceptor, ResponseInterceptor {}

