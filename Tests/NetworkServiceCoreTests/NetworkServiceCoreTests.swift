import XCTest
@testable import NetworkServiceCore

final class NetworkServiceCoreTests: XCTestCase {
    var networkService: NetworkService!
    
    override func setUp() {
        super.setUp()
        
        let config = NetworkConfig(
            baseURL: "https://api.example.com",
            logLevel: .none
        )
        
        networkService = NetworkService(config: config)
    }
    
    override func tearDown() {
        networkService = nil
        super.tearDown()
    }
    
    func testNetworkServiceInitialization() {
        XCTAssertNotNil(networkService)
    }
    
    func testEndpointCreation() {
        struct TestEndpoint: Endpoint {
            let path = "/users"
            let method = HTTPMethod.get
        }
        
        let endpoint = TestEndpoint()
        XCTAssertEqual(endpoint.path, "/users")
        XCTAssertEqual(endpoint.method, .get)
    }
    
    func testHTTPMethodIdempotency() {
        XCTAssertTrue(HTTPMethod.get.isIdempotent)
        XCTAssertTrue(HTTPMethod.put.isIdempotent)
        XCTAssertTrue(HTTPMethod.delete.isIdempotent)
        XCTAssertFalse(HTTPMethod.post.isIdempotent)
        XCTAssertFalse(HTTPMethod.patch.isIdempotent)
    }
    
    func testNetworkErrorMapping() {
        let unauthorized = NetworkError.from(statusCode: 401)
        if case .unauthorized = unauthorized {} else {
            XCTFail("Expected unauthorized error")
        }
        
        let notFound = NetworkError.from(statusCode: 404)
        if case .notFound = notFound {} else {
            XCTFail("Expected not found error")
        }
        
        let serverError = NetworkError.from(statusCode: 500)
        if case .serverError(let code) = serverError {
            XCTAssertEqual(code, 500)
        } else {
            XCTFail("Expected server error")
        }
    }
    
    func testMockNetworkClient() {
        let mockClient = MockNetworkClient()
        
        struct TestResponse: Codable {
            let message: String
        }
        
        let response = TestResponse(message: "Hello")
        XCTAssertNoThrow(try mockClient.register(path: "/test", response: response))
        
        XCTAssertNotNil(mockClient.mockResponses["/test"])
    }
}

