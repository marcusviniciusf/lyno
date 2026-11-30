import Foundation

public enum Sentence {
    // Sentence around a UTF-16 range, bounded by ., !, ?, or a newline.
    public static func around(_ range: NSRange, in text: String) -> String {
        let ns = text as NSString
        guard ns.length > 0 else { return "" }
        let location = max(0, min(range.location, ns.length))
        var start = location
        while start > 0, !boundary(ns.character(at: start - 1)) { start -= 1 }
        var end = min(NSMaxRange(range), ns.length)
        while end < ns.length, !boundary(ns.character(at: end)) { end += 1 }
        if end < ns.length { end += 1 }
        return ns.substring(with: NSRange(location: start, length: end - start))
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func boundary(_ unit: unichar) -> Bool {
        unit == 46 || unit == 33 || unit == 63 || unit == 10 || unit == 13
    }
}

public struct SuggestionStore {
    public private(set) var text: String
    public private(set) var suggestions: [ResolvedSuggestion]

    public init(text: String, suggestions: [ResolvedSuggestion]) {
        self.text = text
        self.suggestions = suggestions
    }

    @discardableResult
    public mutating func accept(at index: Int) -> Bool {
        guard suggestions.indices.contains(index) else { return false }
        return accept(suggestions[index])
    }

    // Applies one suggestion and rebases the rest instead of asking for a new review.
    @discardableResult
    public mutating func accept(_ suggestion: ResolvedSuggestion) -> Bool {
        guard let index = suggestions.firstIndex(where: { $0.range == suggestion.range && $0.issue == suggestion.issue }),
              (text as NSString).substring(with: suggestion.range) == suggestion.issue.original else { return false }
        suggestions.remove(at: index)
        applyEdit(suggestion.range, replacement: suggestion.issue.replacement)
        return true
    }

    public mutating func apply(_ range: NSRange, replacement: String) {
        applyEdit(range, replacement: replacement)
    }

    private mutating func applyEdit(_ range: NSRange, replacement: String) {
        let ns = text as NSString
        guard range.location >= 0, NSMaxRange(range) <= ns.length else { return }
        let delta = (replacement as NSString).length - range.length
        let editEnd = NSMaxRange(range)
        text = ns.replacingCharacters(in: range, with: replacement)
        suggestions = suggestions.compactMap { suggestion -> ResolvedSuggestion? in
            if range.length == 0 {
                if suggestion.range.location < range.location { return suggestion }
                return shifted(suggestion, by: delta)
            }
            if suggestion.range.location >= editEnd { return shifted(suggestion, by: delta) }
            if NSMaxRange(suggestion.range) <= range.location { return suggestion }
            return nil
        }
    }

    private func shifted(_ suggestion: ResolvedSuggestion, by delta: Int) -> ResolvedSuggestion? {
        var range = suggestion.range
        range.location += delta
        let ns = text as NSString
        guard range.location >= 0, NSMaxRange(range) <= ns.length,
              ns.substring(with: range) == suggestion.issue.original else { return nil }
        return ResolvedSuggestion(issue: suggestion.issue, range: range, sentence: Sentence.around(range, in: text))
    }
}
