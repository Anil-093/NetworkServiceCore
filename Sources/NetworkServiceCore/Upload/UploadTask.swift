import Foundation

/// Handles file upload operations
final class UploadTask {
    private let session: URLSession
    
    init(session: URLSession) {
        self.session = session
    }
    
    /// Upload a file using multipart form data
    func upload(
        request: URLRequest,
        fileURL: URL,
        mimeType: String?,
        fieldName: String = "file"
    ) async throws -> NetworkResponse {
        // Verify file exists
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            throw NetworkError.fileNotFound
        }
        
        // Create multipart form data
        let boundary = "Boundary-\(UUID().uuidString)"
        let multipart = MultipartFormData(boundary: boundary)
        multipart.append(fileURL: fileURL, fieldName: fieldName, mimeType: mimeType)
        
        // For large files, write to temp file and upload from there
        let tempFileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
        
        try multipart.writeToFile(tempFileURL)
        
        defer {
            try? FileManager.default.removeItem(at: tempFileURL)
        }
        
        // Update request with multipart content type
        var uploadRequest = request
        uploadRequest.setValue(
            "multipart/form-data; boundary=\(boundary)",
            forHTTPHeaderField: "Content-Type"
        )
        
        // Perform upload
        let (data, response) = try await session.upload(for: uploadRequest, fromFile: tempFileURL)
        
        return try NetworkResponse(data: data, response: response)
    }
}

