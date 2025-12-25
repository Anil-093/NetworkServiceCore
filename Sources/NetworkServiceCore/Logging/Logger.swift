import Foundation

/// Network request/response logger
final class NetworkLogger {
    private let logLevel: LogLevel
    private let sensitiveFields = ["Authorization", "X-API-Key", "password", "token", "secret"]
    
    init(logLevel: LogLevel) {
        self.logLevel = logLevel
    }
    
    func logRequest(_ request: URLRequest) {
        guard logLevel >= .basic else { return }
        
        var log = "→ \(request.httpMethod ?? "UNKNOWN") \(request.url?.absoluteString ?? "unknown")"
        
        if logLevel >= .verbose {
            log += "\n"
            
            // Headers
            if let headers = request.allHTTPHeaderFields, !headers.isEmpty {
                log += "Headers:\n"
                for (key, value) in headers {
                    let maskedValue = shouldMask(field: key) ? "***MASKED***" : value
                    log += "  \(key): \(maskedValue)\n"
                }
            }
            
            // Body
            if let body = request.httpBody,
               let bodyString = String(data: body, encoding: .utf8) {
                log += "Body:\n\(maskSensitiveData(bodyString))"
            }
            
            // cURL
            log += "\n\ncURL:\n\(request.cURLDescription())"
        }
        
        print(log)
    }
    
    func logResponse(_ response: NetworkResponse, for request: URLRequest) {
        guard logLevel >= .basic else { return }
        
        var log = "← \(response.statusCode) \(request.url?.absoluteString ?? "unknown")"
        
        if logLevel >= .verbose {
            log += "\n"
            
            // Headers
            if !response.headers.isEmpty {
                log += "Headers:\n"
                for (key, value) in response.headers {
                    let keyString = String(describing: key)
                    let valueString = String(describing: value)
                    let maskedValue = shouldMask(field: keyString) ? "***MASKED***" : valueString
                    log += "  \(keyString): \(maskedValue)\n"
                }
            }
            
            // Body
            if let bodyString = String(data: response.data, encoding: .utf8) {
                let preview = bodyString.prefix(1000) // Limit to 1000 chars
                log += "Body:\n\(maskSensitiveData(String(preview)))"
                if bodyString.count > 1000 {
                    log += "\n... (truncated)"
                }
            }
        }
        
        print(log)
    }
    
    func logError(_ error: Error, for request: URLRequest) {
        guard logLevel >= .basic else { return }
        print("✗ Error: \(error.localizedDescription) for \(request.url?.absoluteString ?? "unknown")")
    }
    
    // MARK: - Private Helpers
    
    private func shouldMask(field: String) -> Bool {
        sensitiveFields.contains { field.localizedCaseInsensitiveContains($0) }
    }
    
    private func maskSensitiveData(_ string: String) -> String {
        var masked = string
        for field in sensitiveFields {
            // Simple regex replacement for JSON fields
            let pattern = "(\"\(field)\"\\s*:\\s*\")[^\"]*(\"))"
            if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) {
                masked = regex.stringByReplacingMatches(
                    in: masked,
                    range: NSRange(masked.startIndex..., in: masked),
                    withTemplate: "$1***MASKED***$2"
                )
            }
        }
        return masked
    }
}

// MARK: - URLRequest cURL Extension

extension URLRequest {
    func cURLDescription() -> String {
        var components = ["curl -v"]
        
        if let method = httpMethod, method != "GET" {
            components.append("-X \(method)")
        }
        
        if let headers = allHTTPHeaderFields {
            for (key, value) in headers {
                let escapedValue = value.replacingOccurrences(of: "\"", with: "\\\"")
                components.append("-H \"\(key): \(escapedValue)\"")
            }
        }
        
        if let body = httpBody,
           let bodyString = String(data: body, encoding: .utf8) {
            let escapedBody = bodyString.replacingOccurrences(of: "\"", with: "\\\"")
            components.append("-d \"\(escapedBody)\"")
        }
        
        if let url = url {
            components.append("\"\(url.absoluteString)\"")
        }
        
        return components.joined(separator: " \\\n  ")
    }
}

