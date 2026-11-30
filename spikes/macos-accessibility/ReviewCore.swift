import Foundation
struct ReviewIssue: Codable {
    let original: String
    let replacement: String
    let category: String
    let explanation: String
}
struct RewriteOption: Codable { let tone: String; let text: String }
struct ReviewResponse: Codable {
    let issues: [ReviewIssue]
    let rewrites: [RewriteOption]
    func validated(for text: String) -> ReviewResponse {
        let ns = text as NSString
        let valid = issues.prefix(20).filter { issue in
            guard !issue.original.isEmpty, issue.original != issue.replacement,
                  issue.original.utf16.count <= 2000, issue.replacement.utf16.count <= 4000,
                  ["correction", "improvement"].contains(issue.category) else { return false }
            let first = ns.range(of: issue.original)
            guard first.location != NSNotFound else { return false }
            let rest = NSRange(location: NSMaxRange(first), length: ns.length - NSMaxRange(first))
            return ns.range(of: issue.original, range: rest).location == NSNotFound
        }
        let options = rewrites.prefix(3).filter { !$0.text.isEmpty && $0.text != text && $0.text.utf16.count <= 8000 }
        return ReviewResponse(issues: Array(valid), rewrites: Array(options))
    }
    static func parse(events: Data, source: String) throws -> ReviewResponse {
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
        return try JSONDecoder().decode(ReviewResponse.self, from: data).validated(for: source)
    }
}
enum ReviewFailure: Error { case cancelled, executable, provider, response, timeout, isolation }
