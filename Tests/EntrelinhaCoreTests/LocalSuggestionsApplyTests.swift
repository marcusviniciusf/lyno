import XCTest
@testable import EntrelinhaCore

final class LocalSuggestionsApplyTests: XCTestCase {
    private func suggestions(_ text: String, _ pairs: [(String, String)]) -> [ResolvedSuggestion] {
        pairs.compactMap { pair in
            let range = (text as NSString).range(of: pair.0)
            guard range.location != NSNotFound else { return nil }
            return LocalSuggestions.make(range: range, replacement: pair.1, explanation: "Test.", in: text)
        }
    }

    func testAppliesEveryFixInsideTheSelection() {
        let text = "wrng messag tody"
        let list = suggestions(text, [("wrng", "wrong"), ("messag", "message"), ("tody", "today")])

        let result = LocalSuggestions.applying(list, to: text, within: NSRange(location: 0, length: (text as NSString).length))

        XCTAssertEqual(result.text, "wrong message today")
        XCTAssertEqual(result.applied, 3)
    }

    func testSkipsFixesOutsideTheSelection() {
        let text = "wrng messag tody"
        let list = suggestions(text, [("wrng", "wrong"), ("messag", "message"), ("tody", "today")])
        let selection = (text as NSString).range(of: "messag tody")

        let result = LocalSuggestions.applying(list, to: text, within: selection)

        XCTAssertEqual(result.text, "message today")
        XCTAssertEqual(result.applied, 2)
    }

    func testOverlappingFixesKeepTheFirst() {
        let text = "I has a dog"
        let first = LocalSuggestions.make(range: NSRange(location: 2, length: 3), replacement: "have", explanation: "Test.", in: text)!
        let second = LocalSuggestions.make(range: NSRange(location: 2, length: 5), replacement: "had a", explanation: "Test.", in: text)!

        let result = LocalSuggestions.applying([first, second], to: text, within: nil)

        XCTAssertEqual(result.text, "I have a dog")
        XCTAssertEqual(result.applied, 1)
    }

    func testEmptyListReturnsInputUnchanged() {
        let text = "wrng messag"
        let result = LocalSuggestions.applying([], to: text, within: nil)

        XCTAssertEqual(result.text, text)
        XCTAssertEqual(result.applied, 0)
    }

    func testAccentedTextBeforeTheFixKeepsUTF16Offsets() {
        let text = "ação wrng hoje"
        let range = (text as NSString).range(of: "wrng")
        let suggestion = LocalSuggestions.make(range: range, replacement: "wrong", explanation: "Test.", in: text)!

        let result = LocalSuggestions.applying([suggestion], to: text, within: NSRange(location: 0, length: (text as NSString).length))

        XCTAssertEqual(result.text, "ação wrong hoje")
        XCTAssertEqual(result.applied, 1)
    }

    func testWholeTextWhenRangeIsNil() {
        let text = "wrng messag"
        let list = suggestions(text, [("wrng", "wrong"), ("messag", "message")])

        let result = LocalSuggestions.applying(list, to: text, within: nil)

        XCTAssertEqual(result.text, "wrong message")
        XCTAssertEqual(result.applied, 2)
    }

    func testSuggestionShiftedWithEditedTextStillApplies() {
        let text = "wrng messag"
        let range = (text as NSString).range(of: "wrng")
        let stale = LocalSuggestions.make(range: range, replacement: "wrong", explanation: "Test.", in: text)!
        let edited = "fixed text " + text
        let shifted = ResolvedSuggestion(issue: stale.issue, range: NSRange(location: range.location + 11, length: range.length), sentence: "")

        let result = LocalSuggestions.applying([shifted], to: edited, within: nil)

        XCTAssertEqual(result.text, "fixed text wrong messag")
        XCTAssertEqual(result.applied, 1)
    }

    func testMismatchedSuggestionIsSkipped() {
        let text = "wrng messag"
        let range = (text as NSString).range(of: "wrng")
        let suggestion = LocalSuggestions.make(range: range, replacement: "wrong", explanation: "Test.", in: text)!

        let result = LocalSuggestions.applying([suggestion], to: "abcd messag", within: nil)

        XCTAssertEqual(result.text, "abcd messag")
        XCTAssertEqual(result.applied, 0)
    }
}
