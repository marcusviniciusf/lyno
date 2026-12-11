import XCTest
@testable import EntrelinhaCore

final class ContractTests: XCTestCase {
    private func issue(
        _ original: String,
        _ replacement: String,
        prefix: String? = nil,
        suffix: String? = nil,
        category: ReviewCategory = .correction
    ) -> ReviewIssue {
        ReviewIssue(original: original, replacement: replacement, category: category,
                    explanation: "Test.", prefix: prefix, suffix: suffix)
    }

    func testResolvesUniqueOriginal() {
        let text = "I has a dog."
        let resolved = ReviewResponse(issues: [issue("I has", "I have")], rewrites: []).resolve(in: text)

        XCTAssertEqual(resolved.count, 1)
        XCTAssertEqual((text as NSString).substring(with: resolved[0].range), "I has")
    }

    func testRejectsAmbiguousRepeatedOriginalWithoutAnchors() {
        let text = "I has a dog and I has a cat."
        let resolved = ReviewResponse(issues: [issue("has", "have")], rewrites: []).resolve(in: text)

        XCTAssertTrue(resolved.isEmpty)
    }

    func testAnchorsResolveFirstOccurrence() {
        let text = "I has a dog and I has a cat."
        let resolved = ReviewResponse(
            issues: [issue("has", "have", prefix: "I ", suffix: " a dog")], rewrites: []
        ).resolve(in: text)

        XCTAssertEqual(resolved.count, 1)
        XCTAssertEqual(resolved[0].range.location, 2)
        XCTAssertEqual((text as NSString).substring(with: resolved[0].range), "has")
    }

    func testAnchorsResolveSecondOccurrence() {
        let text = "I has a dog and I has a cat."
        let resolved = ReviewResponse(
            issues: [issue("has", "have", prefix: "I ", suffix: " a cat")], rewrites: []
        ).resolve(in: text)

        XCTAssertEqual(resolved.count, 1)
        XCTAssertEqual(resolved[0].range.location, 18)
    }

    func testPrefixOnlyAnchor() {
        let text = "Ontem eu fui. Hoje eu fui de novo."
        let resolved = ReviewResponse(
            issues: [issue("fui", "fiquei", prefix: "Hoje eu ")], rewrites: []
        ).resolve(in: text)

        XCTAssertEqual(resolved.count, 1)
        XCTAssertEqual((text as NSString).substring(with: resolved[0].range), "fui")
        XCTAssertGreaterThan(resolved[0].range.location, 10)
    }

    func testAnchorMismatchFallsBackToUniqueOriginal() {
        let text = "I finished teh draft."
        let resolved = ReviewResponse(
            issues: [issue("teh", "the", prefix: "missing ", suffix: " nope")], rewrites: []
        ).resolve(in: text)

        XCTAssertEqual(resolved.count, 1)
        XCTAssertEqual((text as NSString).substring(with: resolved[0].range), "teh")
    }

    func testAnchorOffsetsAreUTF16() {
        let text = "Ontem eu comprei pão ☕️ e hoje eu comprei pães 🥐."
        let original = "comprei pão ☕️"
        let resolved = ReviewResponse(
            issues: [issue(original, "comprei pães ☕️", prefix: "Ontem eu ", suffix: " e hoje")], rewrites: []
        ).resolve(in: text)

        XCTAssertEqual(resolved.count, 1)
        XCTAssertEqual((text as NSString).substring(with: resolved[0].range), original)
        XCTAssertEqual(resolved[0].range.length, (original as NSString).length)
    }

    func testDropsUnsupportedCategoryFromJSON() throws {
        let json = #"{"issues":[{"original":"cat","replacement":"dog","category":"style","explanation":"x"}],"rewrites":[]}"#
        let event = try JSONSerialization.data(withJSONObject: ["type": "text", "part": ["text": json]])
        let response = try ReviewResponse.parse(events: event, source: "The cat sat.")

        XCTAssertTrue(response.issues.isEmpty)
        XCTAssertTrue(response.resolve(in: "The cat sat.").isEmpty)
    }

    func testResolveSortsByLocation() {
        let text = "Further down we has it, and early we has it."
        let response = ReviewResponse(issues: [
            issue("has", "have", prefix: "and early we ", suffix: " it"),
            issue("has", "have", prefix: "Further down we ", suffix: " it")
        ], rewrites: [])

        let resolved = response.resolve(in: text)
        XCTAssertEqual(resolved.count, 2)
        XCTAssertLessThan(resolved[0].range.location, resolved[1].range.location)
    }

    func testValidatedKeepsAnchoredRepeat() {
        let text = "I has a dog and I has a cat."
        let response = ReviewResponse(
            issues: [issue("has", "have", prefix: "I ", suffix: " a cat")], rewrites: []
        ).validated(for: text)

        XCTAssertEqual(response.issues.count, 1)
        XCTAssertEqual(response.issues.first?.original, "has")
    }

    func testSentenceAroundRange() {
        let text = "First sentence. Second has an error! Third."
        let range = (text as NSString).range(of: "has")

        XCTAssertEqual(Sentence.around(range, in: text), "Second has an error!")
    }
}
