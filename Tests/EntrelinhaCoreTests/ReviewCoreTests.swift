import XCTest
@testable import EntrelinhaCore

final class ReviewCoreTests: XCTestCase {
    // MARK: - Helpers

    private func textEvents(_ chunks: [String], extraLines: [String] = []) -> Data {
        let lines = extraLines + chunks.map { chunk -> String in
            let event: [String: Any] = ["type": "text", "part": ["text": chunk]]
            let data = try! JSONSerialization.data(withJSONObject: event)
            return String(decoding: data, as: UTF8.self)
        }
        return lines.joined(separator: "\n").data(using: .utf8)!
    }

    private func issue(
        _ original: String,
        _ replacement: String,
        category: ReviewCategory = .correction
    ) -> ReviewIssue {
        ReviewIssue(original: original, replacement: replacement, category: category, explanation: "Test.")
    }

    private func payload(_ json: String) -> Data {
        textEvents([json])
    }

    // MARK: - Transport

    func testParseConcatenatesTextEvents() throws {
        let json = #"{"issues":[{"original":"teh","replacement":"the","category":"correction","explanation":"Spelling."}],"rewrites":[]}"#
        let split = json.index(json.startIndex, offsetBy: 20)
        let events = textEvents([String(json[..<split]), String(json[split...])])

        let response = try ReviewResponse.parse(events: events, source: "teh cat")

        XCTAssertEqual(response.issues.count, 1)
        XCTAssertEqual(response.issues.first?.replacement, "the")
    }

    func testParseIgnoresMalformedLines() throws {
        let json = #"{"issues":[],"rewrites":[]}"#
        let events = textEvents([json], extraLines: ["", "not json", #"{"type":"unknown"}"#])

        let response = try ReviewResponse.parse(events: events, source: "Any text.")

        XCTAssertTrue(response.issues.isEmpty)
        XCTAssertTrue(response.rewrites.isEmpty)
    }

    func testParseStripsMarkdownFence() throws {
        let json = "```json\n{\"issues\":[],\"rewrites\":[]}\n```"

        let response = try ReviewResponse.parse(events: payload(json), source: "Any text.")

        XCTAssertTrue(response.issues.isEmpty)
    }

    func testParseThrowsProviderOnErrorEvent() {
        let events = textEvents([], extraLines: [#"{"type":"error","error":{"name":"ProviderAuthError"}}"#])

        XCTAssertThrowsError(try ReviewResponse.parse(events: events, source: "Any text.")) { error in
            XCTAssertEqual(error as? ReviewFailure, .provider)
        }
    }

    func testParseThrowsResponseOnInvalidJSON() {
        let events = payload("I could not review this text.")

        XCTAssertThrowsError(try ReviewResponse.parse(events: events, source: "Any text.")) { error in
            XCTAssertEqual(error as? ReviewFailure, .response)
        }
    }

    // MARK: - Issue validation

    func testDropsOriginalMissingFromSource() {
        let response = ReviewResponse(issues: [issue("absent", "present")], rewrites: []).validated(for: "Some other text.")

        XCTAssertTrue(response.issues.isEmpty)
    }

    // Ambiguous repeats without anchors stay dropped; anchors resolve them (ContractTests).
    func testDropsAmbiguousRepeatedOriginalWithoutAnchors() {
        let text = "I has a dog and I has a cat."
        let response = ReviewResponse(issues: [issue("has", "have")], rewrites: []).validated(for: text)

        XCTAssertTrue(response.issues.isEmpty)
    }

    func testKeepsUniqueOriginal() {
        let text = "I has a dog."
        let response = ReviewResponse(issues: [issue("I has", "I have")], rewrites: []).validated(for: text)

        XCTAssertEqual(response.issues.map(\.original), ["I has"])
        XCTAssertEqual(response.issues.map(\.replacement), ["I have"])
    }

    func testDropsUnchangedAndEmptyIssues() {
        let response = ReviewResponse(issues: [issue("cat", "cat"), issue("", "dog")], rewrites: [])
            .validated(for: "The cat sat.")

        XCTAssertTrue(response.issues.isEmpty)
    }

    func testDropsUnknownCategory() {
        let response = ReviewResponse(issues: [ReviewIssue(original: "cat", replacement: "dog", category: .unsupported, explanation: "Test.")], rewrites: [])
            .validated(for: "The cat sat.")

        XCTAssertTrue(response.issues.isEmpty)
    }

    func testDecodesLegacyImprovementCategory() {
        let response = ReviewResponse(issues: [issue("discuss about", "discuss", category: .improvement)], rewrites: [])
            .validated(for: "We can discuss about it.")

        XCTAssertEqual(response.issues.count, 1)
    }

    func testCapsIssuesAtTwenty() {
        let tokens = (0..<25).map { String(format: "tok%02d", $0) }
        let text = tokens.joined(separator: " ")
        let response = ReviewResponse(issues: tokens.map { issue($0, "fix") }, rewrites: []).validated(for: text)

        XCTAssertEqual(response.issues.count, 20)
        XCTAssertEqual(response.issues.first?.original, "tok00")
        XCTAssertEqual(response.issues.last?.original, "tok19")
    }

    func testIssueCapCountsOnlyValidIssues() {
        let tokens = (0..<21).map { String(format: "tok%02d", $0) }
        let text = tokens.joined(separator: " ")
        let issues = [issue("absent", "fix")] + tokens.map { issue($0, "fix") }
        let response = ReviewResponse(issues: issues, rewrites: []).validated(for: text)

        XCTAssertEqual(response.issues.count, 20)
        XCTAssertEqual(response.issues.last?.original, "tok19")
    }

    func testLengthLimitsUseUTF16Units() {
        let accepted = String(repeating: "a", count: 2000)
        let rejected = String(repeating: "b", count: 2001)
        let text = accepted + " " + rejected
        let response = ReviewResponse(issues: [issue(accepted, "x"), issue(rejected, "y")], rewrites: [])
            .validated(for: text)

        XCTAssertEqual(response.issues.map(\.original), [accepted])
    }

    func testUnicodeOffsetsSurviveValidation() {
        let text = "Ontem eu comprei pão ☕️ na padaria do João."
        let response = ReviewResponse(issues: [issue("pão ☕️", "pães ☕️")], rewrites: [])
            .validated(for: text)

        XCTAssertEqual(response.issues.count, 1)
        XCTAssertEqual(response.issues.first?.original, "pão ☕️")

        let range = (text as NSString).range(of: response.issues[0].original)
        XCTAssertNotEqual(range.location, NSNotFound)
        XCTAssertEqual((text as NSString).substring(with: range), "pão ☕️")
    }

    // MARK: - Rewrites

    func testRewritesCapAtThreeAndDropEmptyOrIdenticalText() {
        let text = "Original text."
        let rewrites = [
            RewriteOption(tone: "Empty", text: ""),
            RewriteOption(tone: "Identity", text: text),
            RewriteOption(tone: "One", text: "First rewrite."),
            RewriteOption(tone: "Two", text: "Second rewrite."),
            RewriteOption(tone: "Three", text: "Third rewrite."),
            RewriteOption(tone: "Four", text: "Fourth rewrite."),
        ]
        let response = ReviewResponse(issues: [], rewrites: rewrites).validated(for: text)

        XCTAssertEqual(response.rewrites.map(\.tone), ["One", "Two", "Three"])
    }

    func testRewritableTextLimitUsesUTF16Units() {
        let oversized = String(repeating: "a", count: 8001)
        let response = ReviewResponse(issues: [], rewrites: [RewriteOption(tone: "Long", text: oversized)])
            .validated(for: "Short.")

        XCTAssertTrue(response.rewrites.isEmpty)
    }
}
