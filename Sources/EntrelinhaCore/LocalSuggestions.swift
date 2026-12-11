import Foundation

// Suggestions found on this Mac (spelling, rules). They show up before the AI answers and win over
// any AI issue that touches the same text, except tentative guesses, which the AI replaces.
public enum LocalSuggestions {
    private static let anchorLength = 40

    public static func make(range: NSRange, replacement: String, explanation: String, in text: String,
                            tentative: Bool = false) -> ResolvedSuggestion? {
        let ns = text as NSString
        guard range.length > 0, range.location >= 0, NSMaxRange(range) <= ns.length else { return nil }
        let original = ns.substring(with: range)
        guard original != replacement else { return nil }
        let prefixStart = composedStart(max(0, range.location - anchorLength), in: ns)
        let suffixEnd = composedEnd(min(ns.length, NSMaxRange(range) + anchorLength), in: ns)
        let issue = ReviewIssue(
            original: original, replacement: replacement, category: .correction, explanation: explanation,
            prefix: ns.substring(with: NSRange(location: prefixStart, length: range.location - prefixStart)),
            suffix: ns.substring(with: NSRange(location: NSMaxRange(range), length: suffixEnd - NSMaxRange(range))))
        return ResolvedSuggestion(issue: issue, range: range, sentence: Sentence.around(range, in: text), tentative: tentative)
    }

    public static func fromRules(_ matches: [RuleMatch], in text: String) -> [ResolvedSuggestion] {
        matches.compactMap { make(range: $0.range, replacement: $0.replacement, explanation: $0.explanation, in: text) }
    }

    public static func merge(local: [ResolvedSuggestion], remote: [ResolvedSuggestion]) -> [ResolvedSuggestion] {
        var kept: [ResolvedSuggestion] = []
        let local = local.filter { guess in !guess.tentative || !remote.contains(where: { overlaps($0.range, guess.range) }) }
        for suggestion in local where !kept.contains(where: { overlaps($0.range, suggestion.range) }) {
            kept.append(suggestion)
        }
        let localRanges = kept.map(\.range)
        for suggestion in remote where !localRanges.contains(where: { overlaps($0, suggestion.range) })
            && !kept.contains(where: { overlaps($0.range, suggestion.range) }) {
            kept.append(suggestion)
        }
        return kept.sorted { $0.range.location < $1.range.location }
    }

    // Applies non-overlapping suggestions inside `range` (whole text when nil), last to first so earlier
    // ranges stay valid. Overlapping suggestions keep the first by location.
    public static func applying(_ suggestions: [ResolvedSuggestion], to text: String, within range: NSRange?)
        -> (text: String, applied: Int) {
        let ns = text as NSString
        let scope = range ?? NSRange(location: 0, length: ns.length)
        guard scope.location >= 0, scope.length >= 0, NSMaxRange(scope) <= ns.length else { return (text, 0) }
        let inside = suggestions
            .filter { $0.range.location >= scope.location && NSMaxRange($0.range) <= NSMaxRange(scope) }
            .sorted { $0.range.location < $1.range.location }
        var chosen: [ResolvedSuggestion] = []
        for suggestion in inside {
            guard ns.substring(with: suggestion.range) == suggestion.issue.original else { continue }
            guard !chosen.contains(where: { overlaps($0.range, suggestion.range) }) else { continue }
            chosen.append(suggestion)
        }
        var result = ns.substring(with: scope)
        for suggestion in chosen.reversed() {
            let local = NSRange(location: suggestion.range.location - scope.location, length: suggestion.range.length)
            result = (result as NSString).replacingCharacters(in: local, with: suggestion.issue.replacement)
        }
        return (result, chosen.count)
    }

    private static func overlaps(_ a: NSRange, _ b: NSRange) -> Bool {
        NSIntersectionRange(a, b).length > 0
    }

    private static func composedStart(_ index: Int, in text: NSString) -> Int {
        index >= text.length ? index : text.rangeOfComposedCharacterSequence(at: index).location
    }

    private static func composedEnd(_ index: Int, in text: NSString) -> Int {
        index <= 0 || index >= text.length ? index : text.rangeOfComposedCharacterSequence(at: index).location
    }
}
