import Foundation

/// Manages background downloads with resume support
final class DownloadManager: NSObject {
    private let session: URLSession
    private var activeTasks: [Int: DownloadTaskInfo] = [:]
    private let lock = NSLock()
    
    struct DownloadTaskInfo {
        let url: String
        let continuation: CheckedContinuation<URL, Error>
    }
    
    override init() {
        let config = URLSessionConfiguration.background(
            withIdentifier: "com.networkservicecore.downloads"
        )
        self.session = URLSession(configuration: config)
        super.init()
        self.session.delegateQueue.maxConcurrentOperationCount = 1
    }
    
    func download(from urlString: String) async throws -> URL {
        guard let url = URL(string: urlString) else {
            throw NetworkError.invalidURL(urlString)
        }
        
        return try await withCheckedThrowingContinuation { continuation in
            let task = session.downloadTask(with: url)
            
            lock.lock()
            activeTasks[task.taskIdentifier] = DownloadTaskInfo(
                url: urlString,
                continuation: continuation
            )
            lock.unlock()
            
            task.resume()
        }
    }
}

// MARK: - URLSessionDownloadDelegate

extension DownloadManager: URLSessionDownloadDelegate {
    func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didFinishDownloadingTo location: URL
    ) {
        lock.lock()
        defer { lock.unlock() }
        
        guard let taskInfo = activeTasks[downloadTask.taskIdentifier] else {
            return
        }
        
        activeTasks.removeValue(forKey: downloadTask.taskIdentifier)
        
        // Move file to permanent location
        do {
            let documentsDirectory = FileManager.default.urls(
                for: .documentDirectory,
                in: .userDomainMask
            ).first!
            
            let fileName = downloadTask.originalRequest?.url?.lastPathComponent ?? UUID().uuidString
            let destinationURL = documentsDirectory
                .appendingPathComponent("NetworkServiceCore", isDirectory: true)
                .appendingPathComponent(fileName)
            
            try FileManager.default.createDirectory(
                at: destinationURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            
            if FileManager.default.fileExists(atPath: destinationURL.path) {
                try FileManager.default.removeItem(at: destinationURL)
            }
            
            try FileManager.default.moveItem(at: location, to: destinationURL)
            
            taskInfo.continuation.resume(returning: destinationURL)
        } catch {
            taskInfo.continuation.resume(throwing: error)
        }
    }
    
    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didCompleteWithError error: Error?
    ) {
        lock.lock()
        defer { lock.unlock() }
        
        guard let taskInfo = activeTasks[task.taskIdentifier],
              let error = error else {
            return
        }
        
        activeTasks.removeValue(forKey: task.taskIdentifier)
        
        let networkError: NetworkError
        if let urlError = error as? URLError {
            networkError = NetworkError.from(urlError)
        } else {
            networkError = .unknown(error)
        }
        
        taskInfo.continuation.resume(throwing: networkError)
    }
}

