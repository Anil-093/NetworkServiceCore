import Foundation

/// Mock URL protocol for testing
public final class MockURLProtocol: URLProtocol {
    static var mockResponses: [String: MockResponse] = [:]
    static var requestHandler: ((URLRequest) throws -> (Data, HTTPURLResponse))?
    
    public struct MockResponse {
        let data: Data
        let statusCode: Int
        let headers: [String: String]
        let error: Error?
        
        public init(
            data: Data = Data(),
            statusCode: Int = 200,
            headers: [String: String] = [:],
            error: Error? = nil
        ) {
            self.data = data
            self.statusCode = statusCode
            self.headers = headers
            self.error = error
        }
    }
    
    public override class func canInit(with request: URLRequest) -> Bool {
        return true
    }
    
    public override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        return request
    }
    
    public override func startLoading() {
        // Try custom request handler first
        if let handler = MockURLProtocol.requestHandler {
            do {
                let (data, response) = try handler(request)
                client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
                client?.urlProtocol(self, didLoad: data)
                client?.urlProtocolDidFinishLoading(self)
            } catch {
                client?.urlProtocol(self, didFailWithError: error)
            }
            return
        }
        
        // Try mock responses
        guard let url = request.url,
              let mockResponse = MockURLProtocol.mockResponses[url.absoluteString] else {
            client?.urlProtocol(
                self,
                didFailWithError: NetworkError.notFound
            )
            return
        }
        
        if let error = mockResponse.error {
            client?.urlProtocol(self, didFailWithError: error)
            return
        }
        
        let response = HTTPURLResponse(
            url: url,
            statusCode: mockResponse.statusCode,
            httpVersion: "HTTP/1.1",
            headerFields: mockResponse.headers
        )!
        
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: mockResponse.data)
        client?.urlProtocolDidFinishLoading(self)
    }
    
    public override func stopLoading() {
        // Nothing to do
    }
    
    /// Register a mock response for a URL
    public static func register(url: String, response: MockResponse) {
        mockResponses[url] = response
    }
    
    /// Clear all mock responses
    public static func clearMocks() {
        mockResponses.removeAll()
        requestHandler = nil
    }
}

