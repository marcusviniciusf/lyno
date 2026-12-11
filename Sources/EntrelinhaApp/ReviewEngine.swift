import Foundation
import EntrelinhaCore

// Blocking review client; always called off the main thread.
protocol ReviewEngine: AnyObject {
    // `flagged`: words the spell checker could only guess at, so the engine can confirm or replace them.
    func review(_ source: String, language: String, part: ReviewPart, flagged: [String]) throws -> ReviewResponse
    func cancel()
}

extension ReviewEngine {
    func review(_ source: String, language: String, part: ReviewPart) throws -> ReviewResponse {
        try review(source, language: language, part: part, flagged: [])
    }
}

enum ReviewSettings {
    static var clarity: Bool { UserDefaults.standard.bool(forKey: "clarity.enabled") }
}

// `--engine <kind>` overrides the saved choice for one launch (test hook).
enum EngineSelection {
    nonisolated(unsafe) static var override: String?
    static var saved: String? { override ?? UserDefaults.standard.string(forKey: "engine.kind") }
    static func store(_ kind: EngineKind) { UserDefaults.standard.set(kind.rawValue, forKey: "engine.kind") }
}
