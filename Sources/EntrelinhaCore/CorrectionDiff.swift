import Foundation

// Turns "input" + "corrected input" into word-level issues. Small on-device models fix text
// well but report spans badly, so the spans come from a deterministic diff instead.
public enum CorrectionDiff {
    struct Token { let text: String; let range: NSRange }

    static func tokens(_ text: String) -> [Token] {
        let ns = text as NSString
        var found: [Token] = []
        var start: Int?
        for index in 0...ns.length {
            let isSpace = index == ns.length || CharacterSet.whitespacesAndNewlines.contains(UnicodeScalar(ns.character(at: index)) ?? " ")
            if isSpace, let begin = start {
                let range = NSRange(location: begin, length: index - begin)
                found.append(Token(text: ns.substring(with: range), range: range)); start = nil
            } else if !isSpace, start == nil {
                start = index
            }
        }
        return found
    }

    public static func issues(original: String, corrected: String, explanation: String, limit: Int = 12) -> [ReviewIssue] {
        issues(source: original, within: NSRange(location: 0, length: (original as NSString).length),
               corrected: corrected, explanation: explanation, limit: limit)
    }

    // Diffs only `range` of `source` against `corrected` (that part, fixed), so long text can be reviewed in
    // chunks. Anchors come from the full source so they resolve in the whole field.
    public static func issues(source: String, within range: NSRange, corrected: String, explanation: String,
                              limit: Int = 12) -> [ReviewIssue] {
        let ns = source as NSString
        guard range.location >= 0, NSMaxRange(range) <= ns.length,
              let found = spans(original: ns.substring(with: range), corrected: corrected) else { return [] }
        return found.prefix(limit).map { local, replacement in
            let span = NSRange(location: range.location + local.location, length: local.length)
            let before = max(0, span.location - 40), after = min(ns.length, NSMaxRange(span) + 40)
            return ReviewIssue(original: ns.substring(with: span), replacement: replacement, category: .correction,
                               explanation: explanation,
                               prefix: ns.substring(with: NSRange(location: before, length: span.location - before)),
                               suffix: ns.substring(with: NSRange(location: NSMaxRange(span), length: after - NSMaxRange(span))))
        }
    }

    // Word-level changes as (range in original, replacement); nil when the output reads as a rewrite.
    static func spans(original: String, corrected: String) -> [(NSRange, String)]? {
        let source = tokens(original), target = tokens(corrected).map(\.text)
        guard !source.isEmpty, source.count <= 600, target.count <= 900 else { return nil }
        let n = source.count, m = target.count
        var table = Array(repeating: Array(repeating: 0, count: m + 1), count: n + 1)
        for i in stride(from: n - 1, through: 0, by: -1) {
            for j in stride(from: m - 1, through: 0, by: -1) {
                table[i][j] = source[i].text == target[j] ? table[i + 1][j + 1] + 1 : max(table[i + 1][j], table[i][j + 1])
            }
        }
        var matches: [(Int, Int)] = []
        var i = 0, j = 0
        while i < n, j < m {
            if source[i].text == target[j] { matches.append((i, j)); i += 1; j += 1 }
            else if table[i + 1][j] >= table[i][j + 1] { i += 1 } else { j += 1 }
        }
        matches.append((n, m))
        var spans: [(NSRange, String)] = []
        var changed = 0
        var previous = (-1, -1)
        for match in matches {
            let removed = (previous.0 + 1)..<match.0, inserted = (previous.1 + 1)..<match.1
            defer { previous = match }
            guard !removed.isEmpty || !inserted.isEmpty else { continue }
            changed += removed.count
            // A fix touches a few words. Bigger blocks mean the model dropped or invented a sentence; applying
            // them would delete the user's text, so they are skipped.
            guard removed.count <= maxBlock, inserted.count <= maxBlock else { continue }
            let words = inserted.map { target[$0] }
            if removed.count == inserted.count {
                // Same word count: one fix per word reads better than one block.
                for (r, t) in zip(removed, inserted) where source[r].text != target[t] { spans.append((source[r].range, target[t])) }
            } else if let first = removed.first, let last = removed.last, !words.isEmpty {
                spans.append((NSUnionRange(source[first].range, source[last].range), words.joined(separator: " ")))
            } else if let first = removed.first, let last = removed.last {
                // Pure deletion: fold a neighbour in so no double space is left behind.
                if previous.0 >= 0 { spans.append((NSUnionRange(source[previous.0].range, source[last].range), source[previous.0].text)) }
                else if match.0 < n { spans.append((NSUnionRange(source[first].range, source[match.0].range), source[match.0].text)) }
            } else if previous.0 >= 0 {
                spans.append((source[previous.0].range, ([source[previous.0].text] + words).joined(separator: " ")))
            } else if match.0 < n {
                spans.append((source[match.0].range, (words + [source[match.0].text]).joined(separator: " ")))
            }
        }
        // Mostly-changed output is a rewrite, not a set of fixes.
        guard changed <= max(3, n / 2) else { return nil }
        return spans
    }

    static let maxBlock = 4
}
