import Foundation

public struct RuleMatch: Equatable {
    public let rule: String
    public let language: String
    public let original: String
    public let replacement: String
    public let explanation: String
    public let range: NSRange

    public init(rule: String, language: String, original: String, replacement: String, explanation: String, range: NSRange) {
        self.rule = rule
        self.language = language
        self.original = original
        self.replacement = replacement
        self.explanation = explanation
        self.range = range
    }

    public var category: ReviewCategory { .correction }
}

// Small, tested PT/EN rules that run instantly and offline. Every rule ships
// with positive and negative sentences in the test suite.
public struct RuleEngine {
    public static let allRuleIDs = [
        "pt.a-gente.verb", "pt.agente.two-words", "en.subject-verb",
        "en.its", "en.discuss-about", "pt.crase"
    ]

    private let disabled: Set<String>

    public init(disabled: Set<String> = []) {
        self.disabled = disabled
    }

    public func check(_ text: String) -> [RuleMatch] {
        var matches: [RuleMatch] = []
        if !disabled.contains("pt.a-gente.verb") { matches += Self.aGenteVerb(text) }
        if !disabled.contains("pt.agente.two-words") { matches += Self.agenteTwoWords(text) }
        if !disabled.contains("en.subject-verb") { matches += Self.subjectVerb(text) }
        if !disabled.contains("en.its") { matches += Self.its(text) }
        if !disabled.contains("en.discuss-about") { matches += Self.discussAbout(text) }
        if !disabled.contains("pt.crase") { matches += Self.crase(text) }
        return matches.sorted { $0.range.location < $1.range.location }
    }

    // MARK: - Portuguese

    private static let thirdPerson: [String: String] = [
        "falamos": "falou", "terminamos": "terminou", "vamos": "vai", "fizemos": "fez",
        "podemos": "pode", "precisamos": "precisa", "temos": "tem", "estamos": "está",
        "somos": "é", "queremos": "quer", "conversamos": "conversou", "chegamos": "chegou",
        "compramos": "comprou", "escrevemos": "escreveu", "dissemos": "disse", "vimos": "viu",
        "começamos": "começou", "voltamos": "voltou", "ficamos": "ficou", "mandamos": "mandou",
        "enviamos": "enviou", "recebemos": "recebeu", "entregamos": "entregou"
    ]

    private static func aGenteVerb(_ text: String) -> [RuleMatch] {
        let ns = text as NSString
        return matches(#"\ba gente\s+([\p{L}]+)\b"#, in: text).compactMap { result in
            let range = result.range(at: 1)
            guard range.location != NSNotFound else { return nil }
            let verb = ns.substring(with: range)
            guard let replacement = thirdPerson[verb.lowercased()] else { return nil }
            return RuleMatch(
                rule: "pt.a-gente.verb", language: "pt", original: verb,
                replacement: matchCase(replacement, like: verb),
                explanation: "Com “a gente”, o verbo fica na 3ª pessoa do singular.",
                range: range
            )
        }
    }

    private static func agenteTwoWords(_ text: String) -> [RuleMatch] {
        let ns = text as NSString
        return matches(#"\b(amanhã|hoje|depois|então|agora|ontem)\s+(agente)\b"#, in: text).compactMap { result in
            let range = result.range(at: 2)
            guard range.location != NSNotFound else { return nil }
            let original = ns.substring(with: range)
            return RuleMatch(
                rule: "pt.agente.two-words", language: "pt", original: original,
                replacement: matchCase("a gente", like: original),
                explanation: "“Agente” é substantivo; aqui o sentido é “nós”.",
                range: range
            )
        }
    }

    private static func crase(_ text: String) -> [RuleMatch] {
        let ns = text as NSString
        let pattern = #"\bà\s+(pé|pés|cavalo|cavalos|mercado|bancos?|trabalho|carros?|lado|tempo|caso|jogos?|filmes?|livros?|ponto|fim|início)\b"#
        return matches(pattern, in: text).compactMap { result in
            let range = result.range
            guard range.location != NSNotFound else { return nil }
            let original = ns.substring(with: range)
            return RuleMatch(
                rule: "pt.crase", language: "pt", original: original,
                replacement: matchCase("a " + ns.substring(with: result.range(at: 1)), like: original),
                explanation: "Não há crase antes de substantivo masculino.",
                range: range
            )
        }
    }

    // MARK: - English

    private static func subjectVerb(_ text: String) -> [RuleMatch] {
        let ns = text as NSString
        return matches(#"\b(i|he|she|it|we|they|you)\s+(has|have)\b"#, in: text).compactMap { result in
            let subjectRange = result.range(at: 1), verbRange = result.range(at: 2)
            guard subjectRange.location != NSNotFound, verbRange.location != NSNotFound else { return nil }
            let subject = ns.substring(with: subjectRange)
            let verb = ns.substring(with: verbRange)
            let expected = ["i", "we", "they", "you"].contains(subject.lowercased()) ? "have" : "has"
            guard verb.lowercased() != expected else { return nil }
            return RuleMatch(
                rule: "en.subject-verb", language: "en", original: verb,
                replacement: matchCase(expected, like: verb),
                explanation: "“\(subject)” takes “\(expected)”.",
                range: verbRange
            )
        }
    }

    private static func its(_ text: String) -> [RuleMatch] {
        let ns = text as NSString
        let pattern = #"\bits\s+(raining|snowing|going|not|a|an|the|been|time|late|ok|fine|true|me|my|your|just|still|already)\b"#
        return matches(pattern, in: text).compactMap { result in
            guard result.range.location != NSNotFound else { return nil }
            let range = NSRange(location: result.range.location, length: 3)
            let original = ns.substring(with: range)
            return RuleMatch(
                rule: "en.its", language: "en", original: original,
                replacement: matchCase("it's", like: original),
                explanation: "“Its” is possessive; use “it's” for “it is”.",
                range: range
            )
        }
    }

    private static func discussAbout(_ text: String) -> [RuleMatch] {
        let ns = text as NSString
        return matches(#"\b(discuss(?:es|ed|ing)?)\s+about\b"#, in: text).compactMap { result in
            let range = result.range
            guard range.location != NSNotFound else { return nil }
            return RuleMatch(
                rule: "en.discuss-about", language: "en", original: ns.substring(with: range),
                replacement: ns.substring(with: result.range(at: 1)),
                explanation: "“Discuss” already includes “about”.",
                range: range
            )
        }
    }

    // MARK: - Helpers

    private static func matches(_ pattern: String, in text: String) -> [NSTextCheckingResult] {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return [] }
        return regex.matches(in: text, range: NSRange(location: 0, length: (text as NSString).length))
    }

    private static func matchCase(_ value: String, like original: String) -> String {
        guard original.first?.isUppercase == true, let first = value.first else { return value }
        return String(first).uppercased() + value.dropFirst()
    }
}
