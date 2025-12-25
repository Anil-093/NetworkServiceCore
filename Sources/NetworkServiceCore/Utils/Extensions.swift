import Foundation
import CryptoKit

// MARK: - String Extensions

extension String {
    /// Generate SHA256 hash of string
    func sha256() -> String {
        let data = Data(self.utf8)
        let hash = SHA256.hash(data: data)
        return hash.compactMap { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - Data Extensions

extension Data {
    /// Generate SHA256 hash of data
    func sha256() -> String {
        let hash = SHA256.hash(data: self)
        return hash.compactMap { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - Encodable Extensions

extension Encodable {
    /// Convert to JSON Data
    func toJSONData() throws -> Data {
        try JSONEncoder().encode(self)
    }
    
    /// Convert to JSON string
    func toJSONString() throws -> String {
        let data = try toJSONData()
        guard let string = String(data: data, encoding: .utf8) else {
            throw NetworkError.encodingError(NSError(domain: "Encodable", code: -1))
        }
        return string
    }
}

// MARK: - URLResponse Extensions

extension URLResponse {
    var httpStatusCode: Int? {
        (self as? HTTPURLResponse)?.statusCode
    }
}

