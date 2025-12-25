import Foundation

/// Defines the logging verbosity level for the networking framework
public enum LogLevel: Int, Comparable {
    /// No logging
    case none = 0
    /// Basic logging (request URL, method, status code)
    case basic = 1
    /// Verbose logging (includes headers, body, timing)
    case verbose = 2
    
    public static func < (lhs: LogLevel, rhs: LogLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

