import Foundation

/// Retry policy for failed requests
struct RetryPolicy {
    let maxAttempts: Int
    let initialDelay: TimeInterval
    let multiplier: Double
    
    init(maxAttempts: Int = 3, initialDelay: TimeInterval = 1.0, multiplier: Double = 2.0) {
        self.maxAttempts = maxAttempts
        self.initialDelay = initialDelay
        self.multiplier = multiplier
    }
    
    /// Calculate delay for given attempt number
    func delay(for attempt: Int) -> TimeInterval {
        guard attempt > 0 else { return 0 }
        return initialDelay * pow(multiplier, Double(attempt - 1))
    }
    
    /// Check if request should be retried
    func shouldRetry(error: NetworkError, method: HTTPMethod, attempt: Int) -> Bool {
        guard attempt < maxAttempts else { return false }
        
        // Only retry idempotent methods
        guard method.isIdempotent else { return false }
        
        // Retry on network errors, timeouts, and certain server errors
        switch error {
        case .noConnection, .timeout, .serverError:
            return true
        default:
            return false
        }
    }
}

/// Executes a task with retry logic
func withRetry<T>(
    policy: RetryPolicy,
    method: HTTPMethod,
    operation: () async throws -> T
) async throws -> T {
    var lastError: Error?
    
    for attempt in 0..<policy.maxAttempts {
        do {
            return try await operation()
        } catch let error as NetworkError {
            lastError = error
            
            if policy.shouldRetry(error: error, method: method, attempt: attempt) {
                let delay = policy.delay(for: attempt + 1)
                try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                continue
            } else {
                throw error
            }
        } catch {
            throw error
        }
    }
    
    throw lastError ?? NetworkError.unknown(NSError(domain: "RetryPolicy", code: -1))
}

