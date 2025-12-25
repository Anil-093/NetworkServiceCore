import Foundation

/// Builds multipart form data for file uploads
final class MultipartFormData {
    private var bodyParts: [BodyPart] = []
    private let boundary: String
    
    init(boundary: String) {
        self.boundary = boundary
    }
    
    /// Add a file to the multipart form
    func append(fileURL: URL, fieldName: String, fileName: String? = nil, mimeType: String? = nil) {
        let actualFileName = fileName ?? fileURL.lastPathComponent
        let actualMimeType = mimeType ?? self.mimeType(for: fileURL)
        
        let part = BodyPart(
            fileURL: fileURL,
            fieldName: fieldName,
            fileName: actualFileName,
            mimeType: actualMimeType
        )
        bodyParts.append(part)
    }
    
    /// Add a text field to the multipart form
    func append(value: String, fieldName: String) {
        if let data = value.data(using: .utf8) {
            let part = BodyPart(
                data: data,
                fieldName: fieldName,
                fileName: nil,
                mimeType: "text/plain"
            )
            bodyParts.append(part)
        }
    }
    
    /// Build the complete multipart body as Data
    func build() throws -> Data {
        var data = Data()
        
        for part in bodyParts {
            data.append("--\(boundary)\r\n".data(using: .utf8)!)
            
            var disposition = "Content-Disposition: form-data; name=\"\(part.fieldName)\""
            if let fileName = part.fileName {
                disposition += "; filename=\"\(fileName)\""
            }
            data.append("\(disposition)\r\n".data(using: .utf8)!)
            data.append("Content-Type: \(part.mimeType)\r\n\r\n".data(using: .utf8)!)
            
            if let fileURL = part.fileURL {
                let fileData = try Data(contentsOf: fileURL)
                data.append(fileData)
            } else if let partData = part.data {
                data.append(partData)
            }
            
            data.append("\r\n".data(using: .utf8)!)
        }
        
        data.append("--\(boundary)--\r\n".data(using: .utf8)!)
        
        return data
    }
    
    /// Stream multipart data to a file (for large uploads)
    func writeToFile(_ fileURL: URL) throws {
        let fileManager = FileManager.default
        fileManager.createFile(atPath: fileURL.path, contents: nil)
        
        guard let fileHandle = try? FileHandle(forWritingTo: fileURL) else {
            throw NetworkError.fileNotFound
        }
        
        defer { try? fileHandle.close() }
        
        for part in bodyParts {
            fileHandle.write("--\(boundary)\r\n".data(using: .utf8)!)
            
            var disposition = "Content-Disposition: form-data; name=\"\(part.fieldName)\""
            if let fileName = part.fileName {
                disposition += "; filename=\"\(fileName)\""
            }
            fileHandle.write("\(disposition)\r\n".data(using: .utf8)!)
            fileHandle.write("Content-Type: \(part.mimeType)\r\n\r\n".data(using: .utf8)!)
            
            if let partFileURL = part.fileURL {
                // Stream file contents
                guard let inputHandle = try? FileHandle(forReadingFrom: partFileURL) else {
                    throw NetworkError.fileNotFound
                }
                defer { try? inputHandle.close() }
                
                let chunkSize = 1024 * 1024 // 1MB chunks
                while autoreleasepool(invoking: {
                    let chunk = inputHandle.readData(ofLength: chunkSize)
                    if !chunk.isEmpty {
                        fileHandle.write(chunk)
                        return true
                    }
                    return false
                }) {}
            } else if let partData = part.data {
                fileHandle.write(partData)
            }
            
            fileHandle.write("\r\n".data(using: .utf8)!)
        }
        
        fileHandle.write("--\(boundary)--\r\n".data(using: .utf8)!)
    }
    
    // MARK: - Private Helpers
    
    private func mimeType(for url: URL) -> String {
        let pathExtension = url.pathExtension.lowercased()
        
        switch pathExtension {
        case "jpg", "jpeg":
            return "image/jpeg"
        case "png":
            return "image/png"
        case "gif":
            return "image/gif"
        case "mp4":
            return "video/mp4"
        case "mov":
            return "video/quicktime"
        case "pdf":
            return "application/pdf"
        case "txt":
            return "text/plain"
        case "json":
            return "application/json"
        default:
            return "application/octet-stream"
        }
    }
    
    private struct BodyPart {
        let fileURL: URL?
        let data: Data?
        let fieldName: String
        let fileName: String?
        let mimeType: String
        
        init(fileURL: URL, fieldName: String, fileName: String, mimeType: String) {
            self.fileURL = fileURL
            self.data = nil
            self.fieldName = fieldName
            self.fileName = fileName
            self.mimeType = mimeType
        }
        
        init(data: Data, fieldName: String, fileName: String?, mimeType: String) {
            self.fileURL = nil
            self.data = data
            self.fieldName = fieldName
            self.fileName = fileName
            self.mimeType = mimeType
        }
    }
}

