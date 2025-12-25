import Foundation
import Network

/// Monitors network reachability status
final class NetworkReachability {
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "com.networkservicecore.reachability")
    private var isMonitoring = false
    
    private(set) var isConnected = true
    
    init() {
        startMonitoring()
    }
    
    deinit {
        stopMonitoring()
    }
    
    private func startMonitoring() {
        guard !isMonitoring else { return }
        
        monitor.pathUpdateHandler = { [weak self] path in
            self?.isConnected = path.status == .satisfied
        }
        
        monitor.start(queue: queue)
        isMonitoring = true
    }
    
    private func stopMonitoring() {
        guard isMonitoring else { return }
        
        monitor.cancel()
        isMonitoring = false
    }
    
    /// Check if network is currently available
    func checkConnection() -> Bool {
        return isConnected
    }
}

