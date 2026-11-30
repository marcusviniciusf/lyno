import Foundation

public struct ReviewIssue: Codable, Equatable {
    public let original: String
    public let replacement: String
    public let category: String
    public let explanation: String
    public init(original: String, replacement: String, category: String, explanation: String) {
        self.original = original
        self.replacement = replacement
        self.category = category
        self.explanation = explanation
    }
}

public struct RewriteOption: Codable, Equatable {
    public let tone: String
    public let text: String
    public init(tone: String, text: String) {
        self.tone = tone
        self.text = text
    }
}

public struct ReviewResponse: Codable {
    public let issues: [ReviewIssue]
    public let rewrites: [RewriteOption]
    public init(issues: [ReviewIssue], rewrites: [RewriteOption]) {
        self.issues = issues
        self.rewrites = rewrites
    }

    public func validated(for text: String) -> ReviewResponse {
        let ns = text as NSString
        let valid = issues.filter { issue in
            guard !issue.original.isEmpty, issue.original != issue.replacement,
                  issue.original.utf16.count <= 2000, issue.replacement.utf16.count <= 4000,
                  ["correction", "improvement"].contains(issue.category) else { return false }
            let first = ns.range(of: issue.original)
            guard first.location != NSNotFound else { return false }
            let rest = NSRange(location: NSMaxRange(first), length: ns.length - NSMaxRange(first))
            return ns.range(of: issue.original, range: rest).location == NSNotFound
        }
        let options = rewrites.filter { !$0.text.isEmpty && $0.text != text && $0.text.utf16.count <= 8000 }
        return ReviewResponse(issues: Array(valid.prefix(20)), rewrites: Array(options.prefix(3)))
    }

    public static func parse(events: Data, source: String) throws -> ReviewResponse {
        var text = ""
        for line in String(decoding: events, as: UTF8.self).split(whereSeparator: \.isNewline) {
            guard let data = String(line).data(using: .utf8),
                  let event = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { continue }
            if event["type"] as? String == "error" { throw ReviewFailure.provider }
            if event["type"] as? String == "text", let part = event["part"] as? [String: Any], let chunk = part["text"] as? String { text += chunk }
        }
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let raw: String
        if cleaned.hasPrefix("```"), let newline = cleaned.firstIndex(of: "\n"), let end = cleaned.range(of: "```", options: .backwards), end.lowerBound > newline {
            raw = String(cleaned[cleaned.index(after: newline)..<end.lowerBound])
        } else { raw = cleaned }
        guard let data = raw.data(using: .utf8) else { throw ReviewFailure.response }
        do {
            return try JSONDecoder().decode(ReviewResponse.self, from: data).validated(for: source)
        } catch {
            throw ReviewFailure.response
        }
    }
}

public enum ReviewFailure: Error, Equatable { case cancelled, executable, provider, response, timeout, isolation }
