import Foundation

/// Handles response validation and decoding
struct ResponseHandler {
    /// Validates the HTTP response status code
    func validate(_ response: NetworkResponse) throws {
        if let error = NetworkError.from(statusCode: response.statusCode) {
            throw error
        }
    }
    
    /// Decodes response data into the specified type
    func decode<T: Decodable>(_ response: NetworkResponse, as type: T.Type) throws -> T {
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(type, from: response.data)
        } catch {
            throw NetworkError.decodingError(error)
        }
    }
}

