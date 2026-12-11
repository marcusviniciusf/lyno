import Foundation
import EntrelinhaCore

// Any endpoint speaking OpenAI Chat Completions: OpenAI, OpenRouter, Groq, Ollama, LM Studio.
final class OpenAICompatibleReview: ReviewEngine {
    private final class Box {
        private let lock = NSLock()
        private var value: Result<(Int, Data), Error> = .failure(ReviewFailure.provider)
        func set(_ result: Result<(Int, Data), Error>) { lock.lock(); value = result; lock.unlock() }
        func get() -> Result<(Int, Data), Error> { lock.lock(); defer { lock.unlock() }; return value }
    }

    private let endpoint: URL
    private let model: String
    private let key: String?
    private let lock = NSLock()
    private var task: URLSessionDataTask?
    private var cancelled = false
    private var lastHTTPStatus: Int?
    private lazy var session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 45
        configuration.timeoutIntervalForResource = 45
        configuration.httpCookieStorage = nil
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        return URLSession(configuration: configuration, delegate: NoRedirect(), delegateQueue: nil)
    }()

    // A redirect could carry the Authorization header to another host; treat it as a failure instead.
    private final class NoRedirect: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
            completionHandler(nil)
        }
    }

    init(baseURL: URL, model: String, apiKey: String?) throws {
        guard EngineChoice.isAllowedBaseURL(baseURL) else { throw ReviewFailure.isolation }
        self.endpoint = baseURL.appendingPathComponent("chat/completions")
        self.model = model
        self.key = apiKey
    }

    func review(_ source: String, language: String, part: ReviewPart, flagged: [String]) throws -> ReviewResponse {
        let parts = try ReviewPrompt.parts(source: source, language: language, part: part, flagged: flagged, clarity: ReviewSettings.clarity)
        var jsonMode = true
        while true {
            let (status, data) = try request(parts: parts, jsonMode: jsonMode)
            Trace.log("openai status=\(status)")
            if status == 400, jsonMode, String(decoding: data, as: UTF8.self).contains("response_format") {
                jsonMode = false
                continue
            }
            guard status == 200 else { throw ReviewFailure.provider }
            guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let choices = object["choices"] as? [[String: Any]],
                  let message = choices.first?["message"] as? [String: Any],
                  let content = message["content"] as? String else { throw ReviewFailure.response }
            return try ReviewResponse.parse(text: content, source: source)
        }
    }

    private func request(parts: ReviewPrompt.Parts, jsonMode: Bool) throws -> (Int, Data) {
        if isCancelled { throw ReviewFailure.cancelled }
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let key, !key.isEmpty { request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization") }
        var payload: [String: Any] = [
            "model": model,
            "temperature": 0.2,
            "messages": [
                ["role": "system", "content": parts.instructions],
                ["role": "user", "content": parts.input]
            ]
        ]
        if jsonMode { payload["response_format"] = ["type": "json_object"] }
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let box = Box()
        let semaphore = DispatchSemaphore(value: 0)
        let task = session.dataTask(with: request) { data, response, error in
            defer { semaphore.signal() }
            if error != nil { box.set(.failure(ReviewFailure.provider)); return }
            guard let http = response as? HTTPURLResponse else { box.set(.failure(ReviewFailure.provider)); return }
            box.set(.success((http.statusCode, data ?? Data())))
        }
        lock.lock(); self.task = task; let alreadyCancelled = cancelled; lock.unlock()
        task.resume()
        if alreadyCancelled { task.cancel() }
        if semaphore.wait(timeout: .now() + 46) == .timedOut {
            task.cancel()
            throw ReviewFailure.timeout
        }
        lock.lock(); self.task = nil; let wasCancelled = cancelled; lock.unlock()
        if wasCancelled { throw ReviewFailure.cancelled }
        switch box.get() {
        case .success(let result):
            lock.lock(); lastHTTPStatus = result.0; lock.unlock()
            return result
        case .failure(let error):
            throw error
        }
    }

    // Last HTTP status, for the Settings check button. Never includes the body.
    func statusCode() -> Int? {
        lock.lock(); defer { lock.unlock() }
        return lastHTTPStatus
    }

    private var isCancelled: Bool {
        lock.lock(); defer { lock.unlock() }
        return cancelled
    }

    func cancel() {
        lock.lock(); cancelled = true; let active = task; lock.unlock()
        active?.cancel()
    }
}
