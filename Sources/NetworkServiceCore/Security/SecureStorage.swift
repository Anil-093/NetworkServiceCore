import Foundation
import Security

/// Protocol for secure storage of sensitive data (tokens, keys, etc.)
public protocol SecureStorage {
    func save(key: String, value: String) throws
    func retrieve(key: String) throws -> String?
    func delete(key: String) throws
}

/// Keychain-based secure storage implementation
public final class KeychainStorage: SecureStorage {
    private let service: String
    
    public init(service: String = "com.networkservicecore") {
        self.service = service
    }
    
    public func save(key: String, value: String) throws {
        guard let data = value.data(using: .utf8) else {
            throw NetworkError.encodingError(NSError(domain: "KeychainStorage", code: -1))
        }
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecValueData as String: data
        ]
        
        // Delete existing item
        SecItemDelete(query as CFDictionary)
        
        // Add new item
        let status = SecItemAdd(query as CFDictionary, nil)
        
        guard status == errSecSuccess else {
            throw NetworkError.unknown(NSError(domain: NSOSStatusErrorDomain, code: Int(status)))
        }
    }
    
    public func retrieve(key: String) throws -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        
        guard status == errSecSuccess else {
            if status == errSecItemNotFound {
                return nil
            }
            throw NetworkError.unknown(NSError(domain: NSOSStatusErrorDomain, code: Int(status)))
        }
        
        guard let data = result as? Data,
              let string = String(data: data, encoding: .utf8) else {
            throw NetworkError.decodingError(NSError(domain: "KeychainStorage", code: -1))
        }
        
        return string
    }
    
    public func delete(key: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
        
        let status = SecItemDelete(query as CFDictionary)
        
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw NetworkError.unknown(NSError(domain: NSOSStatusErrorDomain, code: Int(status)))
        }
    }
}

