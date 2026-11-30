import XCTest
@testable import EntrelinhaCore

final class IgnoreListTests: XCTestCase {
    private func suggestions(_ text: String) -> [ResolvedSuggestion] {
        ReviewResponse(issues: [
            ReviewIssue(original: "has", replacement: "have", category: .correction, explanation: "x",
                        prefix: "I ", suffix: " a dog"),
            ReviewIssue(original: "has", replacement: "have", category: .correction, explanation: "x",
                        prefix: "She ", suffix: " a cat")
        ], rewrites: []).resolve(in: text)
    }

    func testIgnoreSurvivesLocalEdits() {
        let text = "I has a dog. She has a cat."
        var store = SuggestionStore(text: text, suggestions: suggestions(text))
        var list = IgnoreList()

        list.add(store.suggestions[0], in: store.text)
        store.apply(NSRange(location: (store.text as NSString).length, length: 0), replacement: " New sentence.")

        XCTAssertTrue(list.contains(store.suggestions[0], in: store.text))
    }

    func testIgnoreIsScopedToItsSentence() {
        let text = "I has a dog. She has a cat."
        let store = SuggestionStore(text: text, suggestions: suggestions(text))
        var list = IgnoreList()

        list.add(store.suggestions[0], in: store.text)

        XCTAssertTrue(list.contains(store.suggestions[0], in: store.text))
        XCTAssertFalse(list.contains(store.suggestions[1], in: store.text))
    }

    func testStorageKeepsOnlyHashes() {
        let text = "I has a dog."
        let store = SuggestionStore(text: text, suggestions: suggestions(text))
        var list = IgnoreList()

        list.add(store.suggestions[0], in: store.text)

        XCTAssertEqual(list.storage.count, 1)
        let stored = list.storage[0]
        XCTAssertFalse(stored.contains("has"))
        XCTAssertFalse(stored.lowercased().contains("dog"))
        XCTAssertEqual(stored.count, 64)
    }

    func testRoundTripFromStorage() {
        let text = "I has a dog."
        let store = SuggestionStore(text: text, suggestions: suggestions(text))
        var list = IgnoreList()
        list.add(store.suggestions[0], in: store.text)

        let decoded = IgnoreList(keys: list.storage)

        XCTAssertTrue(decoded.contains(store.suggestions[0], in: store.text))
    }
}

final class PersonalDictionaryTests: XCTestCase {
    func testMatchingIsCaseInsensitive() {
        let dictionary = PersonalDictionary(words: ["Veho"])

        XCTAssertTrue(dictionary.contains("veho"))
        XCTAssertTrue(dictionary.contains("VEHO"))
        XCTAssertTrue(dictionary.contains("Veho"))
        XCTAssertFalse(dictionary.contains("Vero"))
    }

    func testFiltersIssueWithDictionaryWord() {
        let dictionary = PersonalDictionary(words: ["Entrelinha"])
        let known = ReviewIssue(original: "Entrelinha", replacement: "Entrelinha's", category: .correction, explanation: "x")
        let unknown = ReviewIssue(original: "teh", replacement: "the", category: .correction, explanation: "x")

        XCTAssertTrue(dictionary.filters(known))
        XCTAssertFalse(dictionary.filters(unknown))
    }

    func testStorageNormalizesAndSorts() {
        var dictionary = PersonalDictionary()
        dictionary.add("  Veho ")
        dictionary.add("expo")

        XCTAssertEqual(dictionary.storage, ["expo", "veho"])
    }

    func testRemove() {
        var dictionary = PersonalDictionary(words: ["Veho"])
        dictionary.remove("VEHO")

        XCTAssertFalse(dictionary.contains("Veho"))
        XCTAssertTrue(dictionary.storage.isEmpty)
    }
}
