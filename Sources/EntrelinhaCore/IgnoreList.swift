import CryptoKit
import Foundation

// Ignored suggestions are stored as hashes of sentence + original, never as text.
public struct IgnoreList: Equatable {
    private var keys: Set<String>

    public init(keys: [String] = []) {
        self.keys = Set(keys)
    }

    public var storage: [String] { keys.sorted() }

    public mutating func add(_ suggestion: ResolvedSuggestion, in text: String) {
        keys.insert(key(for: suggestion, in: text))
    }

    public func contains(_ suggestion: ResolvedSuggestion, in text: String) -> Bool {
        keys.contains(key(for: suggestion, in: text))
    }

    private func key(for suggestion: ResolvedSuggestion, in text: String) -> String {
        Self.key(sentence: Sentence.around(suggestion.range, in: text), original: suggestion.issue.original)
    }

    public static func key(sentence: String, original: String) -> String {
        let data = Data((sentence + "\u{1F}" + original).utf8)
        return SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}

public struct PersonalDictionary: Equatable {
    private var words: Set<String>

    public init(words: [String] = []) {
        self.words = Set(words.map(Self.normalize).filter { !$0.isEmpty })
    }

    public var storage: [String] { words.sorted() }

    public mutating func add(_ word: String) {
        let normalized = Self.normalize(word)
        guard !normalized.isEmpty else { return }
        words.insert(normalized)
    }

    public mutating func remove(_ word: String) {
        words.remove(Self.normalize(word))
    }

    public func contains(_ word: String) -> Bool {
        words.contains(Self.normalize(word))
    }

    public func filters(_ issue: ReviewIssue) -> Bool {
        contains(issue.original)
    }

    private static func normalize(_ word: String) -> String {
        word.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
