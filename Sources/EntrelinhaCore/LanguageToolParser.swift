import Foundation

// LanguageTool (Java) reports offsets in UTF-16 code units, the same unit as NSString. Checked against
// api.languagetool.org with emoji before a match.
public enum LanguageToolParser {
    public static func parse(data: Data, source: String) throws -> [ResolvedSuggestion] {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let matches = object["matches"] as? [[String: Any]] else { throw ReviewFailure.response }
        let length16 = (source as NSString).length
        var found: [ResolvedSuggestion] = []
        for match in matches {
            guard let offset = match["offset"] as? Int, let length = match["length"] as? Int,
                  offset >= 0, length > 0, offset + length <= length16,
                  let replacements = match["replacements"] as? [[String: Any]],
                  let value = replacements.first?["value"] as? String, !value.isEmpty,
                  let message = match["message"] as? String else { continue }
            if let suggestion = LocalSuggestions.make(range: NSRange(location: offset, length: length),
                                                      replacement: value, explanation: message, in: source) {
                found.append(suggestion)
            }
        }
        return found.sorted { $0.range.location < $1.range.location }
    }
}
