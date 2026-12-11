import XCTest
@testable import EntrelinhaCore

final class SuggestionStoreTests: XCTestCase {
    private func issue(
        _ original: String,
        _ replacement: String,
        prefix: String? = nil,
        suffix: String? = nil
    ) -> ReviewIssue {
        ReviewIssue(original: original, replacement: replacement, category: .correction,
                    explanation: "Test.", prefix: prefix, suffix: suffix)
    }

    private func store(_ text: String) -> SuggestionStore {
        let suggestions = ReviewResponse(issues: [
            issue("discuss about", "discuss", prefix: "We can ", suffix: " it"),
            issue("has", "have", prefix: "I ", suffix: " a dog")
        ], rewrites: []).resolve(in: text)
        XCTAssertEqual(suggestions.count, 2)
        return SuggestionStore(text: text, suggestions: suggestions)
    }

    func testAcceptRewritesTextRemovesSuggestionAndShiftsLaterRanges() {
        var store = store("We can discuss about it. I has a dog.")
        let before = store.suggestions[1].range

        XCTAssertTrue(store.accept(at: 0))

        XCTAssertEqual(store.text, "We can discuss it. I has a dog.")
        XCTAssertEqual(store.suggestions.count, 1)
        XCTAssertEqual(store.suggestions[0].range.location, before.location - 6)
        XCTAssertEqual((store.text as NSString).substring(with: store.suggestions[0].range), "has")
    }

    func testAcceptKeepsEarlierSuggestionUnchanged() {
        var store = store("We can discuss about it. I has a dog.")
        let before = store.suggestions[0].range

        XCTAssertTrue(store.accept(at: 1))

        XCTAssertEqual(store.text, "We can discuss about it. I have a dog.")
        XCTAssertEqual(store.suggestions.count, 1)
        XCTAssertEqual(store.suggestions[0].range, before)
    }

    func testLocalInsertionShiftsEverySuggestion() {
        var store = store("We can discuss about it. I has a dog.")

        store.apply(NSRange(location: 0, length: 0), replacement: "Hoje ")

        XCTAssertEqual(store.text, "Hoje We can discuss about it. I has a dog.")
        XCTAssertEqual(store.suggestions.count, 2)
        for suggestion in store.suggestions {
            XCTAssertEqual((store.text as NSString).substring(with: suggestion.range), suggestion.issue.original)
        }
    }

    func testEditInsideSuggestionDropsIt() {
        var store = store("We can discuss about it. I has a dog.")
        let range = (store.text as NSString).range(of: "discuss about")

        store.apply(NSRange(location: range.location, length: 7), replacement: "talk")

        XCTAssertEqual(store.text, "We can talk about it. I has a dog.")
        XCTAssertEqual(store.suggestions.count, 1)
        XCTAssertEqual(store.suggestions[0].issue.original, "has")
    }

    func testReplacementAfterSuggestionKeepsRange() {
        var store = store("We can discuss about it. I has a dog.")

        store.apply(NSRange(location: (store.text as NSString).length, length: 0), replacement: " Today.")

        XCTAssertEqual(store.suggestions.count, 2)
        XCTAssertEqual((store.text as NSString).substring(with: store.suggestions[0].range), "discuss about")
        XCTAssertEqual((store.text as NSString).substring(with: store.suggestions[1].range), "has")
    }

    func testEmojiBeforeSuggestion() {
        var body = store("☕️ We can discuss about it. I has a dog.")
        XCTAssertTrue(body.accept(at: 0))

        XCTAssertEqual(body.text, "☕️ We can discuss it. I has a dog.")
        XCTAssertEqual((body.text as NSString).substring(with: body.suggestions[0].range), "has")
    }

    func testAcceptRejectsUnrelatedSuggestion() {
        var store = store("We can discuss about it. I has a dog.")
        let foreign = ReviewResponse(
            issues: [issue("cat", "dog")], rewrites: []
        ).resolve(in: "The cat sat.")[0]

        XCTAssertFalse(store.accept(foreign))
        XCTAssertEqual(store.text, "We can discuss about it. I has a dog.")
    }
}
