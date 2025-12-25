import Foundation

/// Handles file download operations
final class DownloadTask {
    private let session: URLSession
    private let cache: NetworkCache?
    
    init(session: URLSession, cache: NetworkCache?) {
        self.session = session
        self.cache = cache
    }
    
    /// Download a file from the given URL
    func download(from urlString: String, useCache: Bool) async throws -> URL {
        guard let url = URL(string: urlString) else {
            throw NetworkError.invalidURL(urlString)
        }
        
        // Check cache first if enabled
        if useCache, let cache = cache {
            let cacheKey = urlString.sha256()
            if let cachedData = cache.get(for: cacheKey, policy: .cacheFirst) {
                // Return cached file
                let tempURL = FileManager.default.temporaryDirectory
                    .appendingPathComponent(cacheKey)
                try cachedData.write(to: tempURL)
                return tempURL
            }
        }
        
        // Download from network
        let request = URLRequest(url: url)
        let (tempURL, response) = try await session.download(for: request)
        
        // Validate response
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        
        if let error = NetworkError.from(statusCode: httpResponse.statusCode) {
            throw error
        }
        
        // Cache if enabled
        if useCache, let cache = cache {
            let cacheKey = urlString.sha256()
            if let data = try? Data(contentsOf: tempURL) {
                cache.set(for: cacheKey, data: data, policy: .default)
            }
        }
        
        // Move to permanent location
        let documentsDirectory = FileManager.default.urls(
            for: .documentDirectory,
            in: .userDomainMask
        ).first!
        
        let fileName = url.lastPathComponent.isEmpty ? UUID().uuidString : url.lastPathComponent
        let destinationURL = documentsDirectory
            .appendingPathComponent("NetworkServiceCore", isDirectory: true)
            .appendingPathComponent(fileName)
        
        try FileManager.default.createDirectory(
            at: destinationURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        
        // Remove existing file if present
        if FileManager.default.fileExists(atPath: destinationURL.path) {
            try FileManager.default.removeItem(at: destinationURL)
        }
        
        try FileManager.default.moveItem(at: tempURL, to: destinationURL)
        
        return destinationURL
    }
}

