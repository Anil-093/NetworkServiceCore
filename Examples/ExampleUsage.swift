import Foundation
import NetworkServiceCore

// MARK: - Step 1: Create Your App Network Class (ONE TIME SETUP)

final class AppNetwork {
    static let shared = AppNetwork()
    
    let service: NetworkService
    
    private init() {
        // Configure your network service
        let config = NetworkConfig(
            baseURL: "https://jsonplaceholder.typicode.com",
            timeout: 30,
            defaultHeaders: [
                "X-App-Version": "1.0.0",
                "X-Platform": "iOS"
            ],
            logLevel: .basic,
            maxRetries: 3
        )
        
        // Initialize with optional auth provider
        self.service = NetworkService(
            config: config,
            authProvider: MyAuthProvider()
        )
    }
}

// MARK: - Step 2: Define Your Models

struct User: Codable {
    let id: Int
    let name: String
    let email: String
    let username: String
}

struct Post: Codable {
    let id: Int?
    let userId: Int
    let title: String
    let body: String
}

struct CreatePostRequest: Encodable {
    let userId: Int
    let title: String
    let body: String
}

// MARK: - Step 3: Define Your Endpoints

struct GetUsersEndpoint: Endpoint {
    var path: String { "/users" }
    var method: HTTPMethod { .get }
    var cachePolicy: CachePolicy { .cacheFirst }
}

struct GetUserEndpoint: Endpoint {
    let userId: Int
    
    var path: String { "/users/\(userId)" }
    var method: HTTPMethod { .get }
}

struct CreatePostEndpoint: Endpoint {
    let requestBody: CreatePostRequest
    
    var path: String { "/posts" }
    var method: HTTPMethod { .post }
    
    var body: Data? {
        try? JSONEncoder().encode(requestBody)
    }
}

struct UpdatePostEndpoint: Endpoint {
    let postId: Int
    let requestBody: Post
    
    var path: String { "/posts/\(postId)" }
    var method: HTTPMethod { .put }
    
    var body: Data? {
        try? JSONEncoder().encode(requestBody)
    }
}

struct DeletePostEndpoint: Endpoint {
    let postId: Int
    
    var path: String { "/posts/\(postId)" }
    var method: HTTPMethod { .delete }
}

// MARK: - Step 4: Use the Framework in Your App

class ExampleViewController {
    
    // GET request - Fetch all users
    func fetchUsers() async {
        do {
            let users: [User] = try await AppNetwork.shared.service.request(
                endpoint: GetUsersEndpoint()
            )
            
            print("✅ Fetched \(users.count) users")
            for user in users.prefix(3) {
                print("  - \(user.name) (\(user.email))")
            }
        } catch NetworkError.noConnection {
            print("❌ No internet connection")
        } catch NetworkError.timeout {
            print("❌ Request timed out")
        } catch NetworkError.decodingError(let error) {
            print("❌ Failed to decode: \(error)")
        } catch {
            print("❌ Error: \(error)")
        }
    }
    
    // GET request - Fetch single user
    func fetchUser(id: Int) async {
        do {
            let user: User = try await AppNetwork.shared.service.request(
                endpoint: GetUserEndpoint(userId: id)
            )
            
            print("✅ Fetched user: \(user.name)")
        } catch {
            print("❌ Error: \(error)")
        }
    }
    
    // POST request - Create new post
    func createPost() async {
        do {
            let request = CreatePostRequest(
                userId: 1,
                title: "My First Post",
                body: "This is the content of my post"
            )
            
            let post: Post = try await AppNetwork.shared.service.request(
                endpoint: CreatePostEndpoint(requestBody: request)
            )
            
            print("✅ Created post with ID: \(post.id ?? 0)")
        } catch {
            print("❌ Error: \(error)")
        }
    }
    
    // PUT request - Update post
    func updatePost(id: Int) async {
        do {
            let updatedPost = Post(
                id: id,
                userId: 1,
                title: "Updated Title",
                body: "Updated content"
            )
            
            let result: Post = try await AppNetwork.shared.service.request(
                endpoint: UpdatePostEndpoint(postId: id, requestBody: updatedPost)
            )
            
            print("✅ Updated post: \(result.title)")
        } catch {
            print("❌ Error: \(error)")
        }
    }
    
    // DELETE request
    func deletePost(id: Int) async {
        do {
            try await AppNetwork.shared.service.request(
                endpoint: DeletePostEndpoint(postId: id)
            )
            
            print("✅ Deleted post with ID: \(id)")
        } catch {
            print("❌ Error: \(error)")
        }
    }
    
    // Using convenience methods
    func convenientRequests() async {
        do {
            // GET with convenience method
            let users: [User] = try await AppNetwork.shared.service.get(path: "/users")
            print("✅ Got \(users.count) users")
            
            // POST with convenience method
            let newPost: Post = try await AppNetwork.shared.service.post(
                path: "/posts",
                body: CreatePostRequest(userId: 1, title: "Test", body: "Content")
            )
            print("✅ Created post: \(newPost.id ?? 0)")
            
        } catch {
            print("❌ Error: \(error)")
        }
    }
    
    // File upload example
    func uploadImage(imageURL: URL) async {
        struct UploadEndpoint: Endpoint {
            var path: String { "/upload" }
            var method: HTTPMethod { .post }
        }
        
        do {
            try await AppNetwork.shared.service.upload(
                endpoint: UploadEndpoint(),
                fileURL: imageURL,
                mimeType: "image/jpeg"
            )
            
            print("✅ Image uploaded successfully")
        } catch {
            print("❌ Upload failed: \(error)")
        }
    }
    
    // File download example
    func downloadImage() async {
        do {
            let localURL = try await AppNetwork.shared.service.download(
                from: "https://via.placeholder.com/600/92c952",
                cache: true
            )
            
            print("✅ Image downloaded to: \(localURL)")
        } catch {
            print("❌ Download failed: \(error)")
        }
    }
}

// MARK: - Step 5: Implement Authentication (Optional)

final class MyAuthProvider: AuthProvider {
    private let storage = KeychainStorage()
    
    func getToken() async -> String? {
        try? storage.retrieve(key: "auth_token")
    }
    
    func refreshToken() async throws -> String {
        // In a real app, call your refresh endpoint
        // For now, return a dummy token
        let newToken = "refreshed_token_\(UUID().uuidString)"
        try storage.save(key: "auth_token", value: newToken)
        return newToken
    }
    
    func needsRefresh() async -> Bool {
        // Check if token is expired
        // For demo, always return false
        return false
    }
}

// MARK: - Usage Example

/*
 To use this framework in your app:
 
 1. Add the package to your Xcode project
 
 2. Create AppNetwork.swift (as shown above)
 
 3. Use it anywhere in your app:
 
    Task {
        await ExampleViewController().fetchUsers()
        await ExampleViewController().createPost()
    }
 
 That's it! The framework handles:
 - Network requests
 - JSON encoding/decoding
 - Error handling
 - Caching
 - Authentication
 - Retry logic
 - Logging
 - And more!
 */

