import Foundation

/// Interceptor for logging requests and responses
final class LoggingInterceptor: Interceptor {
    private let logger: NetworkLogger
    
    init(logger: NetworkLogger) {
        self.logger = logger
    }
    
    func intercept(request: URLRequest) async throws -> URLRequest {
        logger.logRequest(request)
        return request
    }
    
    func intercept(response: NetworkResponse, request: URLRequest) async throws -> NetworkResponse {
        logger.logResponse(response, for: request)
        return response
    }
}

