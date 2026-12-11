import XCTest
@testable import EntrelinhaCore

final class LocalSuggestionsTests: XCTestCase {
    private let text = "I has finished teh draft and we can discuss about it tomorow."

    func testLocalSuggestionKeepsItsExactRange() {
        let range = (text as NSString).range(of: "teh")
        let suggestion = LocalSuggestions.make(range: range, replacement: "the", explanation: "Spelling", in: text)
        XCTAssertEqual(suggestion?.range, range)
        XCTAssertEqual(suggestion?.original, "teh")
        XCTAssertEqual(suggestion?.issue.category, .correction)
    }

    func testLocalSuggestionResolvesAgainWhenTheWordRepeats() {
        let repeated = "teh cat and teh dog"
        let second = NSRange(location: 12, length: 3)
        let suggestion = LocalSuggestions.make(range: second, replacement: "the", explanation: "Spelling", in: repeated)
        let again = ReviewResponse(issues: [suggestion!.issue], rewrites: []).resolve(in: repeated)
        XCTAssertEqual(again.map(\.range), [second])
    }

    func testRejectsRangesOutsideTheText() {
        XCTAssertNil(LocalSuggestions.make(range: NSRange(location: 90, length: 3), replacement: "x", explanation: "", in: text))
        XCTAssertNil(LocalSuggestions.make(range: NSRange(location: 0, length: 0), replacement: "x", explanation: "", in: text))
    }

    func testRuleMatchesBecomeSuggestions() {
        let suggestions = LocalSuggestions.fromRules(RuleEngine().check(text), in: text)
        XCTAssertTrue(suggestions.contains { $0.original.contains("discuss about") })
    }

    func testRemoteIssueOverlappingALocalOneIsDropped() {
        let ns = text as NSString
        let local = [LocalSuggestions.make(range: ns.range(of: "teh"), replacement: "the", explanation: "Spelling", in: text)!]
        let remote = ReviewResponse(issues: [
            ReviewIssue(original: "teh draft", replacement: "the draft", category: .correction, explanation: "Spelling"),
            ReviewIssue(original: "I has", replacement: "I have", category: .correction, explanation: "Agreement")
        ], rewrites: []).resolve(in: text)
        let merged = LocalSuggestions.merge(local: local, remote: remote)
        XCTAssertEqual(merged.map(\.original), ["I has", "teh"])
    }

    func testMergeKeepsOneCopyOfDuplicateLocalRanges() {
        let range = (text as NSString).range(of: "tomorow")
        let one = LocalSuggestions.make(range: range, replacement: "tomorrow", explanation: "Spelling", in: text)!
        XCTAssertEqual(LocalSuggestions.merge(local: [one, one], remote: []).count, 1)
    }
}

final class PartialResponseTests: XCTestCase {
    private func events(_ json: String) -> Data {
        let event: [String: Any] = ["type": "text", "part": ["text": json]]
        return try! JSONSerialization.data(withJSONObject: event)
    }

    func testIssuesOnlyResponseParses() throws {
        let response = try ReviewResponse.parse(events: events(#"{"issues":[{"original":"teh","replacement":"the","category":"correction","explanation":"Spelling"}]}"#), source: "teh cat")
        XCTAssertEqual(response.issues.count, 1)
        XCTAssertEqual(response.rewrites, [])
    }

    func testRewritesOnlyResponseParses() throws {
        let response = try ReviewResponse.parse(events: events(#"{"rewrites":[{"tone":"Clear","text":"The cat."}]}"#), source: "teh cat")
        XCTAssertEqual(response.issues, [])
        XCTAssertEqual(response.rewrites.map(\.tone), ["Clear"])
    }

    func testAddingRewritesKeepsIssues() {
        let issue = ReviewIssue(original: "teh", replacement: "the", category: .correction, explanation: "Spelling")
        let response = ReviewResponse(issues: [issue], rewrites: []).with(rewrites: [RewriteOption(tone: "Clear", text: "The cat.")])
        XCTAssertEqual(response.issues, [issue])
        XCTAssertEqual(response.rewrites.count, 1)
    }

    func testRemoteIssueReplacesOverlappingTentativeGuess() {
        let sample = "wong text by default"
        let guess = LocalSuggestions.make(range: NSRange(location: 0, length: 4), replacement: "song",
                                          explanation: "Spelling", in: sample, tentative: true)!
        let remote = ReviewResponse(issues: [
            ReviewIssue(original: "wong", replacement: "wrong", category: .correction, explanation: "Spelling", suffix: " text")
        ], rewrites: []).resolve(in: sample)
        XCTAssertEqual(LocalSuggestions.merge(local: [guess], remote: remote).map(\.replacement), ["wrong"])
    }

    func testTentativeGuessStaysWhenNoRemoteIssueOverlaps() {
        let sample = "wong text by default"
        let guess = LocalSuggestions.make(range: NSRange(location: 0, length: 4), replacement: "song",
                                          explanation: "Spelling", in: sample, tentative: true)!
        XCTAssertEqual(LocalSuggestions.merge(local: [guess], remote: []).map(\.replacement), ["song"])
    }
}
