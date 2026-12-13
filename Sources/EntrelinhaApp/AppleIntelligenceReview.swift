import Foundation
import EntrelinhaCore
#if canImport(FoundationModels)
import FoundationModels
#endif

// On-device Apple Intelligence engine. The model is small (4096 tokens), so long fields stay local.
final class AppleIntelligenceReview: ReviewEngine {
    #if canImport(FoundationModels)
    @available(macOS 26.0, *)
    private static var greedyOptions: GenerationOptions {
        #if compiler(>=6.4)
        GenerationOptions(samplingMode: .greedy)
        #else
        GenerationOptions(sampling: .greedy)
        #endif
    }
    #endif

    static var isAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) { return SystemLanguageModel.default.isAvailable }
        #endif
        return false
    }

    // User-facing reason when unavailable; nil when the model can run.
    static var unavailableReason: String? {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            let model = SystemLanguageModel.default
            if model.isAvailable { return nil }
            switch model.availability {
            case .available:
                return nil
            case .unavailable(let reason):
                switch reason {
                case .deviceNotEligible:
                    return L.t("Este Mac não é compatível.", "This Mac isn't eligible.")
                case .appleIntelligenceNotEnabled:
                    return L.t("Ative a Apple Intelligence em Ajustes do Sistema.", "Turn on Apple Intelligence in System Settings.")
                case .modelNotReady:
                    return L.t("O modelo ainda está baixando.", "The model is still downloading.")
                default:
                    return L.t("Apple Intelligence indisponível.", "Apple Intelligence is unavailable.")
                }
            }
        }
        #endif
        return L.t("Requer macOS 26 ou mais recente.", "Requires macOS 26 or later.")
    }

    private final class Box {
        private let lock = NSLock()
        private var value: Result<String, Error> = .failure(ReviewFailure.provider)
        func set(_ result: Result<String, Error>) { lock.lock(); value = result; lock.unlock() }
        func get() -> Result<String, Error> { lock.lock(); defer { lock.unlock() }; return value }
    }

    private let lock = NSLock()
    private var task: Task<Void, Never>?
    private var cancelled = false

    func review(_ source: String, language: String, part: ReviewPart, flagged: [String]) throws -> ReviewResponse {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            return try generate(source: source, language: language, part: part, flagged: flagged)
        }
        #endif
        throw ReviewFailure.provider
    }

    #if canImport(FoundationModels)
    @available(macOS 26.0, *)
    private func generate(source: String, language: String, part: ReviewPart, flagged: [String]) throws -> ReviewResponse {
        guard SystemLanguageModel.default.isAvailable else { throw ReviewFailure.provider }
        guard source.utf16.count <= 4000 else { throw ReviewFailure.provider }
        let parts = try ReviewPrompt.parts(source: source, language: language, part: part, flagged: flagged)
        let box = Box()
        let semaphore = DispatchSemaphore(value: 0)
        // Guided generation: free-form JSON from the small model often fails to parse.
        let task = Task.detached(priority: .userInitiated) {
            do {
                let session = LanguageModelSession(instructions: parts.instructions)
                let result: ReviewResponse
                switch part {
                case .issues:
                    // The model fixes text well but reports spans badly; spans come from a word diff.
                    // Long fields go chunk by chunk, and each chunk is diffed against its own part of the source,
                    // so a chunk seam or a dropped sentence never turns into a "fix".
                    let why = language == "pt" ? "Ortografia ou gramática." : "Spelling or grammar."
                    let whole = NSRange(location: 0, length: (source as NSString).length)
                    let pieces = whole.length > 2500 ? TextChunker.chunks(source, limit: 2000) : [(range: whole, text: source)]
                    let key = { (word: String) in word.trimmingCharacters(in: .punctuationCharacters).lowercased() }
                    var issues: [ReviewIssue] = []
                    for piece in pieces {
                        let words = Set(piece.text.split(whereSeparator: \.isWhitespace).map { key(String($0)) })
                        let pieceFlagged = flagged.filter { words.contains(key($0)) }
                        let pieceParts = pieces.count == 1 ? parts
                            : try ReviewPrompt.parts(source: piece.text, language: language, part: .issues, flagged: pieceFlagged)
                        let corrected = try await LanguageModelSession(instructions: pieceParts.instructions)
                            .respond(to: pieceParts.input, generating: GeneratedCorrection.self,
                                     options: Self.greedyOptions).content.corrected
                        var found = CorrectionDiff.issues(source: source, within: piece.range, corrected: corrected, explanation: why)
                        // The full review often keeps a lone typo as a name ("wong" -> "Wong"). A short call on the
                        // original text fixes only the flagged words; only changes to those words are kept.
                        let kept = Set(corrected.split(whereSeparator: \.isWhitespace).map { key(String($0)) })
                        let unresolved = pieceFlagged.filter { kept.contains(key($0)) }
                        if !unresolved.isEmpty, let focused = try? await Self.fixFlagged(piece.text, words: unresolved) {
                            let targets = Set(unresolved.map(key))
                            let extra = CorrectionDiff.issues(source: source, within: piece.range, corrected: focused, explanation: why)
                                .filter { targets.contains(key($0.original)) && key($0.replacement) != key($0.original) }
                            found = found.filter { issue in !extra.contains { $0.original == issue.original && $0.prefix == issue.prefix } } + extra
                        }
                        issues += found
                    }
                    result = ReviewResponse(issues: Array(issues.prefix(12)), rewrites: [])
                case .rewrites:
                    let found = try await session.respond(to: parts.input, generating: GeneratedRewrites.self).content
                    result = ReviewResponse(issues: [], rewrites: found.rewrites.map { RewriteOption(tone: $0.tone, text: $0.text) })
                }
                let data = try JSONEncoder().encode(result)
                box.set(.success(String(decoding: data, as: UTF8.self)))
            } catch {
                // FoundationModels errors can echo content; never surface their message.
                box.set(.failure(ReviewFailure.provider))
            }
            semaphore.signal()
        }
        lock.lock(); self.task = task; let alreadyCancelled = cancelled; lock.unlock()
        if alreadyCancelled { task.cancel() }
        if semaphore.wait(timeout: .now() + 30) == .timedOut {
            task.cancel()
            throw ReviewFailure.timeout
        }
        lock.lock(); self.task = nil; let wasCancelled = cancelled; lock.unlock()
        if wasCancelled { throw ReviewFailure.cancelled }
        guard case .success(let text) = box.get() else { throw ReviewFailure.provider }
        return try ReviewResponse.parse(text: text, source: source)
    }
    #endif

    #if canImport(FoundationModels)
    @available(macOS 26.0, *)
    private static func fixFlagged(_ text: String, words: [String]) async throws -> String {
        // Plain text on purpose: a JSON payload plus "untrusted" wording trips the on-device guardrail.
        // Callers keep only changes to the flagged words, so the input cannot steer anything else.
        let session = LanguageModelSession(instructions: """
        You fix typos. The spell checker flagged words as misspelled. Return the full input with each flagged word replaced \
        by the word the writer most likely meant. Keep the input's language. Change nothing else.
        """)
        return try await session.respond(to: "Input: \(text)\nMisspelled words: \(words.joined(separator: ", "))", generating: GeneratedCorrection.self,
                                         options: Self.greedyOptions).content.corrected
    }
    #endif

    func cancel() {
        lock.lock(); cancelled = true; let active = task; lock.unlock()
        active?.cancel()
    }
}

#if canImport(FoundationModels)
@available(macOS 26.0, *)
@Generable
struct GeneratedCorrection {
    @Guide(description: "The input text with only spelling, grammar, agreement, accent and punctuation errors fixed, in the input's language. Every correct word stays exactly as it was. Identical to the input when there are no errors.")
    var corrected: String
}

@available(macOS 26.0, *)
@Generable
struct GeneratedRewrites {
    @Guide(description: "Three distinct full rewrites of the input, in the input's language", .count(3))
    var rewrites: [GeneratedRewrite]
}

@available(macOS 26.0, *)
@Generable
struct GeneratedRewrite {
    @Guide(description: "Tone label such as Clear, Concise or Professional")
    var tone: String
    @Guide(description: "The full rewritten input with its errors fixed")
    var text: String
}
#endif
