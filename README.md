# NetworkServiceCore

A production-ready, plug-and-play networking framework for iOS 17+ built with Swift Package Manager.

## Features

✅ **Protocol-oriented architecture** - Clean, testable, and modular design  
✅ **Async/Await based** - Modern concurrency support  
✅ **Full HTTP support** - GET, POST, PUT, PATCH, DELETE, HEAD, OPTIONS, TRACE, CONNECT  
✅ **Upload support** - Multipart file uploads with streaming (images, videos, any file)  
✅ **Download support** - Background downloads with resume capability  
✅ **Two-tier caching** - Memory + Disk cache with configurable policies  
✅ **Authentication** - Automatic token injection and refresh on 401  
✅ **Interceptors** - Request/response interceptors for logging, analytics, etc.  
✅ **Error handling** - Unified NetworkError with proper mapping  
✅ **Retry logic** - Exponential backoff for failed requests  
✅ **Logging** - Configurable log levels with cURL output  
✅ **Security** - Certificate pinning and secure token storage  
✅ **Reachability** - Network connection monitoring  
✅ **Mock support** - Easy testing with MockNetworkClient  
✅ **Zero dependencies** - No third-party libraries

## Installation

### Swift Package Manager

Add NetworkServiceCore to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/yourusername/NetworkServiceCore.git", from: "1.0.0")
]
```

Or in Xcode: File → Add Packages → Enter repository URL

## Quick Start

### 1. Create Your App Network Class

```swift
import NetworkServiceCore

final class AppNetwork {
    static let shared = AppNetwork()
    
    let service: NetworkService
    
    private init() {
        let config = NetworkConfig(
            baseURL: "https://api.example.com",
            timeout: 30,
            logLevel: .basic
        )
        
        self.service = NetworkService(config: config)
    }
}
```

### 2. Define Your Endpoints

```swift
struct UserEndpoint: Endpoint {
    let userId: String
    
    var path: String {
        "/users/\(userId)"
    }
    
    var method: HTTPMethod {
        .get
    }
}

struct CreatePostEndpoint: Endpoint {
    let title: String
    let body: String
    
    var path: String {
        "/posts"
    }
    
    var method: HTTPMethod {
        .post
    }
    
    var body: Data? {
        try? JSONEncoder().encode([
            "title": title,
            "body": body
        ])
    }
}
```

### 3. Make Requests

```swift
// GET request with decoding
struct User: Decodable {
    let id: Int
    let name: String
    let email: String
}

Task {
    do {
        let user: User = try await AppNetwork.shared.service.request(
            endpoint: UserEndpoint(userId: "123")
        )
        print("User: \(user.name)")
    } catch {
        print("Error: \(error)")
    }
}

// POST request
Task {
    do {
        let post: Post = try await AppNetwork.shared.service.request(
            endpoint: CreatePostEndpoint(title: "Hello", body: "World")
        )
        print("Created post: \(post.id)")
    } catch {
        print("Error: \(error)")
    }
}

// Convenience methods
Task {
    do {
        let users: [User] = try await AppNetwork.shared.service.get(
            path: "/users",
            queryItems: ["page": "1"]
        )
        print("Got \(users.count) users")
    } catch {
        print("Error: \(error)")
    }
}
```

## Advanced Usage

### Authentication

Implement the `AuthProvider` protocol:

```swift
final class MyAuthProvider: AuthProvider {
    private let storage = KeychainStorage()
    
    func getToken() async -> String? {
        try? storage.retrieve(key: "auth_token")
    }
    
    func refreshToken() async throws -> String {
        // Call your refresh endpoint
        let response: TokenResponse = try await AppNetwork.shared.service.post(
            path: "/auth/refresh",
            body: ["refreshToken": getRefreshToken()]
        )
        
        try storage.save(key: "auth_token", value: response.accessToken)
        return response.accessToken
    }
    
    func needsRefresh() async -> Bool {
        // Check if token is expired
        return false
    }
}

// Use it
let config = NetworkConfig(baseURL: "https://api.example.com")
let service = NetworkService(
    config: config,
    authProvider: MyAuthProvider()
)
```

### File Upload

```swift
Task {
    do {
        let fileURL = URL(fileURLWithPath: "/path/to/image.jpg")
        
        try await AppNetwork.shared.service.upload(
            endpoint: UploadEndpoint(),
            fileURL: fileURL,
            mimeType: "image/jpeg"
        )
        
        print("Upload successful")
    } catch {
        print("Upload failed: \(error)")
    }
}
```

### File Download

```swift
Task {
    do {
        let localURL = try await AppNetwork.shared.service.download(
            from: "https://example.com/image.jpg",
            cache: true
        )
        
        print("Downloaded to: \(localURL)")
    } catch {
        print("Download failed: \(error)")
    }
}
```

### Custom Caching

```swift
struct CachedEndpoint: Endpoint {
    var path: String { "/data" }
    var method: HTTPMethod { .get }
    
    // Cache for 1 hour
    var cachePolicy: CachePolicy {
        .custom(duration: 3600)
    }
}

// Other cache policies:
// .default        - Use default caching (cache GET requests)
// .noCache        - Never cache
// .cacheOnly      - Always use cache, ignore expiration
// .cacheFirst     - Use cache if available and not expired
// .networkOnly    - Always fetch from network, update cache
```

### Request Interceptors

```swift
final class CustomHeaderInterceptor: RequestInterceptor {
    func intercept(request: URLRequest) async throws -> URLRequest {
        var modifiedRequest = request
        modifiedRequest.setValue("CustomValue", forHTTPHeaderField: "X-Custom-Header")
        return modifiedRequest
    }
}

let service = NetworkService(
    config: config,
    requestInterceptors: [CustomHeaderInterceptor()]
)
```

### Response Interceptors

```swift
final class AnalyticsInterceptor: ResponseInterceptor {
    func intercept(response: NetworkResponse, request: URLRequest) async throws -> NetworkResponse {
        // Log to analytics
        Analytics.log(endpoint: request.url?.path ?? "unknown", statusCode: response.statusCode)
        return response
    }
}

let service = NetworkService(
    config: config,
    responseInterceptors: [AnalyticsInterceptor()]
)
```

### Certificate Pinning

```swift
// Load certificate from bundle
guard let certPath = Bundle.main.path(forResource: "certificate", ofType: "cer"),
      let certData = try? Data(contentsOf: URL(fileURLWithPath: certPath)) else {
    fatalError("Certificate not found")
}

let config = NetworkConfig(
    baseURL: "https://api.example.com",
    certificatePinningEnabled: true,
    pinnedCertificates: [certData]
)

let service = NetworkService(config: config)
```

### Configuration

```swift
let config = NetworkConfig(
    baseURL: "https://api.example.com",
    timeout: 30,                              // Request timeout in seconds
    defaultHeaders: [                         // Headers added to all requests
        "X-App-Version": "1.0.0"
    ],
    logLevel: .verbose,                       // .none, .basic, .verbose
    maxRetries: 3,                           // Maximum retry attempts
    certificatePinningEnabled: false,         // Enable certificate pinning
    pinnedCertificates: [],                   // Pinned certificates (DER format)
    cacheConfig: CacheConfig(
        memoryCapacity: 50 * 1024 * 1024,    // 50 MB
        diskCapacity: 100 * 1024 * 1024,      // 100 MB
        expirationTime: 3600                  // 1 hour
    )
)
```

## Testing

Use `MockNetworkClient` for testing:

```swift
import XCTest
@testable import YourApp
@testable import NetworkServiceCore

final class UserServiceTests: XCTestCase {
    func testFetchUser() async throws {
        let mockClient = MockNetworkClient()
        
        // Register mock response
        let mockUser = User(id: 1, name: "Test User", email: "test@example.com")
        try mockClient.register(path: "/users/1", response: mockUser)
        
        // Perform test
        let user = try await mockClient.performRequest(
            for: UserEndpoint(userId: "1")
        )
        
        XCTAssertNotNil(user)
    }
    
    func testNetworkError() async {
        let mockClient = MockNetworkClient()
        
        // Register error response
        mockClient.register(path: "/users/1", error: .notFound)
        
        do {
            let _: User = try await mockClient.performRequest(
                for: UserEndpoint(userId: "1")
            )
            XCTFail("Should throw error")
        } catch NetworkError.notFound {
            // Expected
        } catch {
            XCTFail("Wrong error type")
        }
    }
}
```

## Error Handling

NetworkServiceCore provides a unified `NetworkError` enum:

```swift
do {
    let user: User = try await service.request(endpoint: UserEndpoint(userId: "123"))
} catch NetworkError.unauthorized {
    // Handle 401
} catch NetworkError.noConnection {
    // Handle no internet
} catch NetworkError.timeout {
    // Handle timeout
} catch NetworkError.serverError(let statusCode) {
    // Handle 5xx errors
} catch NetworkError.decodingError(let error) {
    // Handle JSON decode errors
} catch {
    // Handle other errors
}
```

## Architecture

```
NetworkService (Public API)
    ├── Config
    │   ├── NetworkConfig
    │   └── LogLevel
    ├── Request
    │   ├── Endpoint (protocol)
    │   ├── HTTPMethod
    │   └── RequestBuilder
    ├── Response
    │   ├── NetworkResponse
    │   └── ResponseHandler
    ├── Client
    │   ├── NetworkClient (protocol)
    │   └── URLSessionNetworkClient
    ├── Auth
    │   ├── AuthProvider (protocol)
    │   └── TokenRefreshCoordinator
    ├── Interceptor
    │   ├── RequestInterceptor (protocol)
    │   ├── ResponseInterceptor (protocol)
    │   ├── AuthInterceptor
    │   └── LoggingInterceptor
    ├── Cache
    │   ├── CachePolicy
    │   ├── MemoryCache
    │   ├── DiskCache
    │   └── NetworkCache
    ├── Upload
    │   ├── UploadTask
    │   └── MultipartFormData
    ├── Download
    │   ├── DownloadTask
    │   └── DownloadManager
    ├── Error
    │   └── NetworkError
    ├── Logging
    │   └── NetworkLogger
    ├── Reachability
    │   └── NetworkReachability
    ├── Security
    │   ├── CertificatePinner
    │   └── SecureStorage (protocol)
    └── Mock
        ├── MockNetworkClient
        └── MockURLProtocol
```

## Requirements

- iOS 17.0+
- macOS 14.0+
- Swift 5.9+
- Xcode 15.0+

## License

MIT License - Feel free to use in your projects!

## Contributing

Contributions are welcome! Please open an issue or submit a pull request.

## Support

For questions or issues, please open an issue on GitHub.

