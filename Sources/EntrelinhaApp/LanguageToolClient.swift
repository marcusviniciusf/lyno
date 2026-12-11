import Foundation
import EntrelinhaCore

// Optional LanguageTool layer. No API key; text leaves the Mac only if the server is remote.
final class LanguageToolClient {
    private let endpoint: URL
    private let lock = NSLock()
    private var task: URLSessionDataTask?
    private var cancelled = false
    private lazy var session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 20
        configuration.timeoutIntervalForResource = 20
        configuration.httpCookieStorage = nil
        configuration.urlCache = nil
        return URLSession(configuration: configuration, delegate: BlockRedirects(), delegateQueue: nil)
    }()

    // A redirect could send the text to a host the user never configured.
    private final class BlockRedirects: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
            completionHandler(nil)
        }
    }

    // Same rule as the AI engines: HTTPS, or plain HTTP only on this Mac, so text never crosses a network in clear.
    init?(baseURL: URL) {
        guard EngineChoice.isAllowedBaseURL(baseURL) else { return nil }
        endpoint = baseURL.appendingPathComponent("v2/check")
    }

    func check(_ text: String) throws -> [ResolvedSuggestion] {
        var components = URLComponents()
        components.queryItems = [
            URLQueryItem(name: "text", value: text),
            URLQueryItem(name: "language", value: "auto"),
            URLQueryItem(name: "preferredVariants", value: "pt-BR,en-US")
        ]
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpBody = components.percentEncodedQuery?.data(using: .utf8)

        let box = Box()
        let semaphore = DispatchSemaphore(value: 0)
        let task = session.dataTask(with: request) { data, response, error in
            defer { semaphore.signal() }
            if error != nil { box.set(.failure(ReviewFailure.provider)); return }
            guard let http = response as? HTTPURLResponse, http.statusCode == 200, let data else {
                box.set(.failure(ReviewFailure.provider)); return
            }
            box.set(.success(data))
        }
        lock.lock(); self.task = task; let alreadyCancelled = cancelled; lock.unlock()
        task.resume()
        if alreadyCancelled { task.cancel() }
        if semaphore.wait(timeout: .now() + 21) == .timedOut {
            task.cancel()
            throw ReviewFailure.timeout
        }
        lock.lock(); self.task = nil; let wasCancelled = cancelled; lock.unlock()
        if wasCancelled { throw ReviewFailure.cancelled }
        switch box.get() {
        case .success(let data): return try LanguageToolParser.parse(data: data, source: text)
        case .failure(let error): throw error
        }
    }

    func cancel() {
        lock.lock(); cancelled = true; let active = task; lock.unlock()
        active?.cancel()
    }

    private final class Box {
        private let lock = NSLock()
        private var value: Result<Data, Error> = .failure(ReviewFailure.provider)
        func set(_ result: Result<Data, Error>) { lock.lock(); value = result; lock.unlock() }
        func get() -> Result<Data, Error> { lock.lock(); defer { lock.unlock() }; return value }
    }
}
