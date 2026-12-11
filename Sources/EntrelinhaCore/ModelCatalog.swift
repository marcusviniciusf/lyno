import Foundation

// Reads `opencode models` output and finds a stand-in when the saved model is not listed.
// Suggestions are only offered; the caller decides whether to switch.
public enum ModelCatalog {
    public static func parse(_ output: String) -> [String] {
        var seen = Set<String>()
        return output.split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { isModelID($0) && seen.insert($0).inserted }
    }

    public static func isMissing(_ model: String, in available: [String]) -> Bool {
        !available.isEmpty && !available.contains(model)
    }

    public static func closest(to model: String, in available: [String]) -> String? {
        let target = tokens(model)
        let provider = providerOf(model)
        let scored = available.filter { $0 != model }.map { candidate -> (id: String, score: Double) in
            let other = tokens(candidate)
            let union = target.union(other).count
            return (candidate, union == 0 ? 0 : Double(target.intersection(other).count) / Double(union))
        }
        let best = scored.filter { $0.score >= 0.5 }.min { lhs, rhs in
            if lhs.score != rhs.score { return lhs.score > rhs.score }
            let lhsSame = providerOf(lhs.id) == provider, rhsSame = providerOf(rhs.id) == provider
            if lhsSame != rhsSame { return lhsSame }
            if lhs.id.count != rhs.id.count { return lhs.id.count < rhs.id.count }
            return lhs.id < rhs.id
        }
        return best?.id
    }

    private static func isModelID(_ value: String) -> Bool {
        let parts = value.split(separator: "/", maxSplits: 1, omittingEmptySubsequences: false)
        return parts.count == 2 && parts.allSatisfy { !$0.isEmpty } && !value.contains(where: \.isWhitespace)
    }

    private static func providerOf(_ model: String) -> Substring {
        model.split(separator: "/").first ?? ""
    }

    // "glm-5p3-flash" and "glm-5.3-flash" both become {glm, 5, 3, flash}.
    private static func tokens(_ model: String) -> Set<String> {
        let name = String(model.split(separator: "/").last ?? "").lowercased()
        let versioned = name.replacingOccurrences(of: #"(\d)p(\d)"#, with: "$1.$2", options: .regularExpression)
        return Set(versioned.split(whereSeparator: { "-_.:".contains($0) }).map(String.init))
    }
}

// First OpenCode binary found in the usual install locations (installer script, Homebrew arm64, Homebrew x86).
public enum OpenCodeLocator {
    public static func defaultPath(home: String = NSHomeDirectory(),
                                   isExecutable: (String) -> Bool = { FileManager.default.isExecutableFile(atPath: $0) }) -> String {
        let candidates = [home + "/.opencode/bin/opencode", "/opt/homebrew/bin/opencode", "/usr/local/bin/opencode"]
        return candidates.first(where: isExecutable) ?? candidates[0]
    }
}
