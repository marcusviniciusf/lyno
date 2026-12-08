import Foundation

public enum ReviewCategory: String, Codable, CaseIterable, Equatable {
    case correction, improvement, unsupported

    public init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = ReviewCategory(rawValue: raw) ?? .unsupported
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

public struct ReviewIssue: Codable, Equatable {
    public let original: String
    public let replacement: String
    public let category: ReviewCategory
    public let explanation: String
    public let prefix: String?
    public let suffix: String?

    public init(
        original: String,
        replacement: String,
        category: ReviewCategory,
        explanation: String,
        prefix: String? = nil,
        suffix: String? = nil
    ) {
        self.original = original
        self.replacement = replacement
        self.category = category
        self.explanation = explanation
        self.prefix = prefix
        self.suffix = suffix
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

public struct ResolvedSuggestion: Equatable {
    public let issue: ReviewIssue
    public let range: NSRange
    public let sentence: String
    // A best guess with no confident correction behind it (e.g. the spell checker's first guess).
    // Any AI issue on the same text replaces it.
    public let tentative: Bool

    public init(issue: ReviewIssue, range: NSRange, sentence: String, tentative: Bool = false) {
        self.issue = issue
        self.range = range
        self.sentence = sentence
        self.tentative = tentative
    }

    public var original: String { issue.original }
    public var replacement: String { issue.replacement }
}

public struct ReviewResponse: Codable {
    public let issues: [ReviewIssue]
    public let rewrites: [RewriteOption]

    public init(issues: [ReviewIssue], rewrites: [RewriteOption]) {
        self.issues = issues
        self.rewrites = rewrites
    }

    // Issues and rewrites are requested separately, so either key may be missing.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        issues = try container.decodeIfPresent([ReviewIssue].self, forKey: .issues) ?? []
        rewrites = try container.decodeIfPresent([RewriteOption].self, forKey: .rewrites) ?? []
    }

    public func with(rewrites: [RewriteOption]) -> ReviewResponse {
        ReviewResponse(issues: issues, rewrites: rewrites)
    }

    // Resolves every issue to one concrete range. Anchors disambiguate repeated
    // originals; a repeated original without anchors is rejected instead of guessed.
    public func resolve(in text: String) -> [ResolvedSuggestion] {
        let ns = text as NSString
        var resolved: [ResolvedSuggestion] = []
        for issue in issues where resolved.count < 20 {
            guard isValid(issue), let range = resolveRange(issue, in: ns) else { continue }
            resolved.append(ResolvedSuggestion(issue: issue, range: range, sentence: Sentence.around(range, in: text)))
        }
        return resolved.sorted { $0.range.location < $1.range.location }
    }

    public func validated(for text: String) -> ReviewResponse {
        let options = rewrites.filter { !$0.text.isEmpty && $0.text != text && $0.text.utf16.count <= 8000 }
        return ReviewResponse(issues: resolve(in: text).map(\.issue), rewrites: Array(options.prefix(3)))
    }

    private func isValid(_ issue: ReviewIssue) -> Bool {
        !issue.original.isEmpty && issue.original != issue.replacement
            && issue.original.utf16.count <= 2000 && issue.replacement.utf16.count <= 4000
            && issue.category != .unsupported
    }

    private func resolveRange(_ issue: ReviewIssue, in text: NSString) -> NSRange? {
        let length = (issue.original as NSString).length
        let prefix = issue.prefix ?? ""
        let suffix = issue.suffix ?? ""
        if !prefix.isEmpty || !suffix.isEmpty {
            let anchor = prefix + issue.original + suffix
            let offset = (prefix as NSString).length
            let candidates = occurrences(of: anchor, in: text).map {
                NSRange(location: $0.location + offset, length: length)
            }
            if candidates.count == 1 { return candidates[0] }
        }
        let plain = occurrences(of: issue.original, in: text)
        return plain.count == 1 ? plain[0] : nil
    }

    private func occurrences(of needle: String, in text: NSString) -> [NSRange] {
        let length = (needle as NSString).length
        guard length > 0, text.length >= length else { return [] }
        var found: [NSRange] = []
        var search = NSRange(location: 0, length: text.length)
        while search.length >= length {
            let range = text.range(of: needle, options: [], range: search)
            if range.location == NSNotFound { break }
            found.append(range)
            let next = NSMaxRange(range)
            if next >= text.length { break }
            search = NSRange(location: next, length: text.length - next)
        }
        return found
    }

    public static func parse(events: Data, source: String) throws -> ReviewResponse {
        var text = ""
        for line in String(decoding: events, as: UTF8.self).split(whereSeparator: \.isNewline) {
            guard let data = String(line).data(using: .utf8),
                  let event = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { continue }
            if event["type"] as? String == "error" { throw ReviewFailure.provider }
            if event["type"] as? String == "text", let part = event["part"] as? [String: Any], let chunk = part["text"] as? String { text += chunk }
        }
        return try parse(text: text, source: source)
    }

    public static func parse(text: String, source: String) throws -> ReviewResponse {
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
