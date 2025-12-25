import Foundation

/// Handles certificate pinning for secure connections
final class CertificatePinner: NSObject {
    private let pinnedCertificates: [Data]
    private let enabled: Bool
    
    init(pinnedCertificates: [Data], enabled: Bool) {
        self.pinnedCertificates = pinnedCertificates
        self.enabled = enabled
        super.init()
    }
    
    /// Validate server trust against pinned certificates
    func validate(serverTrust: SecTrust, host: String) throws {
        guard enabled else { return }
        
        guard !pinnedCertificates.isEmpty else {
            throw NetworkError.certificatePinningFailed
        }
        
        // Get server certificates
        let serverCertificates = extractCertificates(from: serverTrust)
        
        guard !serverCertificates.isEmpty else {
            throw NetworkError.certificatePinningFailed
        }
        
        // Check if any server certificate matches pinned certificates
        for serverCert in serverCertificates {
            for pinnedCert in pinnedCertificates {
                if serverCert == pinnedCert {
                    return // Match found
                }
            }
        }
        
        throw NetworkError.certificatePinningFailed
    }
    
    private func extractCertificates(from serverTrust: SecTrust) -> [Data] {
        var certificates: [Data] = []
        
        let certificateCount = SecTrustGetCertificateCount(serverTrust)
        
        for index in 0..<certificateCount {
            if let certificate = SecTrustGetCertificateAtIndex(serverTrust, index) {
                let data = SecCertificateCopyData(certificate) as Data
                certificates.append(data)
            }
        }
        
        return certificates
    }
}

// MARK: - URLSessionDelegate

extension CertificatePinner: URLSessionDelegate {
    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              let serverTrust = challenge.protectionSpace.serverTrust else {
            completionHandler(.performDefaultHandling, nil)
            return
        }
        
        do {
            try validate(serverTrust: serverTrust, host: challenge.protectionSpace.host)
            let credential = URLCredential(trust: serverTrust)
            completionHandler(.useCredential, credential)
        } catch {
            completionHandler(.cancelAuthenticationChallenge, nil)
        }
    }
}

