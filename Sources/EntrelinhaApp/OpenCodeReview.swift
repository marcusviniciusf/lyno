import Foundation
import EntrelinhaCore

enum OpenCodeDefaults {
    static let model = "opencode-go/glm-5.3-flash"
}

// One ephemeral deny-all session per review. No user session is reused.
final class OpenCodeReview: ReviewEngine {
    private static let variantLock = NSLock()
    nonisolated(unsafe) private static var withoutLow = Set<String>()
    private static func supportsLow(_ model: String) -> Bool { variantLock.withLock { !withoutLow.contains(model) } }
    private static func markWithoutLow(_ model: String) { variantLock.withLock { _ = withoutLow.insert(model) } }
    private let lock = NSLock()
    private var process: Process?
    private var cancelled = false
    private let executable: String
    private let model: String
    init(executable: String, model: String) { self.executable = executable; self.model = model }
    func cancel() {
        lock.lock(); cancelled = true; let active = process; lock.unlock()
        if let active, active.isRunning { active.terminate() }
    }
    private func run(_ arguments: [String], timeout: Double = 45, cleanup: Bool = false) throws -> Data {
        guard executable.hasPrefix("/"), FileManager.default.isExecutableFile(atPath: executable) else { throw ReviewFailure.executable }
        let task = Process(), pipe = Pipe()
        task.executableURL = URL(fileURLWithPath: executable); task.arguments = arguments
        task.standardOutput = pipe; task.standardError = pipe
        lock.lock()
        if cancelled && !cleanup { lock.unlock(); throw ReviewFailure.cancelled }
        if !cleanup { process = task }
        do { try task.run() } catch { lock.unlock(); throw error }
        lock.unlock()
        let stop = DispatchWorkItem { if task.isRunning { task.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: stop)
        var data = Data()
        while true {
            let chunk = pipe.fileHandleForReading.readData(ofLength: 16384)
            if chunk.isEmpty { break }
            data.append(chunk)
            if data.count > 1_000_000 { task.terminate(); break }
        }
        task.waitUntilExit(); stop.cancel()
        lock.lock(); let wasCancelled = cancelled; if !cleanup { process = nil }; lock.unlock()
        if wasCancelled && !cleanup { throw ReviewFailure.cancelled }
        guard task.terminationStatus == 0 else { throw ReviewFailure.provider }
        return data
    }
    // Issues come back fast; rewrites are slower and only fetched when the user opens that tab.
    func review(_ source: String, language: String, part: ReviewPart, flagged: [String]) throws -> ReviewResponse {
        let workspace = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Entrelinha/ReviewWorkspace", isDirectory: true)
        try FileManager.default.createDirectory(at: workspace, withIntermediateDirectories: true)
        let body: [String: Any] = ["title": "Entrelinha temporary review", "location": ["directory": workspace.path],
                                  "permissions": [["action": "*", "resource": "*", "effect": "deny"]]]
        let bodyText = String(decoding: try JSONSerialization.data(withJSONObject: body), as: UTF8.self)
        let creation = try run(["api", "POST", "/api/session", "--data", bodyText], timeout: 12)
        guard let envelope = try JSONSerialization.jsonObject(with: creation) as? [String: Any],
              let session = envelope["data"] as? [String: Any], let id = session["id"] as? String,
              id.hasPrefix("ses_"), !id.contains("/"), !id.contains("?") else { throw ReviewFailure.isolation }
        defer {
            _ = try? run(["api", "POST", "/api/session/" + id + "/interrupt", "--data", "{\"resume\":false}"], timeout: 5, cleanup: true)
            _ = try? run(["api", "DELETE", "/api/session/" + id], timeout: 5, cleanup: true)
        }
        guard let rules = session["permissions"] as? [[String: String]],
              rules.contains(where: { $0["action"] == "*" && $0["resource"] == "*" && $0["effect"] == "deny" }),
              (session["location"] as? [String: String])?["directory"] == workspace.path else { throw ReviewFailure.isolation }
        let prompt = try ReviewPrompt.build(source: source, language: language, part: part, flagged: flagged, clarity: ReviewSettings.clarity)
        // Reviews need little thinking: "#low" cut answers from ~6-8 s to ~3 s on glm-5p3-flash.
        // Models without that variant fail fast (~0.15 s) and are remembered, then run as-is.
        let fast = model + "#low"
        if !model.contains("#"), Self.supportsLow(model) {
            do {
                let data = try run(["run", "--session", id, "--model", fast, "--format", "json", prompt])
                return try ReviewResponse.parse(events: data, source: source)
            } catch ReviewFailure.provider {
                Self.markWithoutLow(model)
            }
        }
        let data = try run(["run", "--session", id, "--model", model, "--format", "json", prompt])
        return try ReviewResponse.parse(events: data, source: source)
    }
}
