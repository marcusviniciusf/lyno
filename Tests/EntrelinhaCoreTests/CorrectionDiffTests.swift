import XCTest
@testable import EntrelinhaCore

final class CorrectionDiffTests: XCTestCase {
    private func fixes(_ original: String, _ corrected: String) -> [String] {
        CorrectionDiff.issues(original: original, corrected: corrected, explanation: "x").map { "\($0.original)->\($0.replacement)" }
    }

    func testOneIssuePerWrongWord() {
        XCTAssertEqual(fixes("wrng messag tody", "wrong message today"), ["wrng->wrong", "messag->message", "tody->today"])
        XCTAssertEqual(fixes("a wrng b messag c", "a wrong b message c"), ["wrng->wrong", "messag->message"])
    }

    func testDeletionFoldsPreviousWord() {
        XCTAssertEqual(fixes("I has went to the store yesterday", "I went to the store yesterday"), ["I has->I"])
        XCTAssertEqual(fixes("the the cat", "the cat"), ["the the->the"])
    }

    func testMixedReplacementKeepsBlock() {
        XCTAssertEqual(fixes("I has went home", "I went home"), ["I has->I"])
        XCTAssertEqual(fixes("he go to store", "he goes to the store"), ["go->goes", "to->to the"])
    }

    func testPortugueseAccentsAndPunctuation() {
        XCTAssertEqual(fixes("Ele vai na casa dela amanha.", "Ele vai à casa dela amanhã."), ["na->à", "amanha.->amanhã."])
    }

    func testInsertionAttachesToPreviousWord() {
        XCTAssertEqual(fixes("I going home", "I am going home"), ["I->I am"])
    }

    func testIdenticalTextHasNoIssues() {
        XCTAssertEqual(fixes("This is fine.", "This is fine."), [])
    }

    func testMostlyRewrittenTextIsRejected() {
        XCTAssertEqual(fixes("one two three four five six", "alpha beta gamma delta epsilon zeta"), [])
    }

    func testPrefixAndSuffixAnchorTheRange() throws {
        let issue = try XCTUnwrap(CorrectionDiff.issues(original: "the cat the dgo", corrected: "the cat the dog", explanation: "x").first)
        XCTAssertEqual(issue.original, "dgo")
        XCTAssertEqual(issue.prefix, "the cat the ")
        XCTAssertEqual(issue.suffix, "")
        let resolved = ReviewResponse(issues: [issue], rewrites: []).resolve(in: "the cat the dgo")
        XCTAssertEqual(resolved.first?.range, NSRange(location: 12, length: 3))
    }

    func testDroppedSentenceIsNotAFix() {
        let original = "We met today. The plan is ready and the team agreed on every step. See you soon."
        let corrected = "We met today. See you soon."
        XCTAssertEqual(fixes(original, corrected), [])
    }

    func testChunkIssuesAnchorInTheWholeSource() throws {
        let source = "First part is fine.\n\nSecond part has a wrng word."
        let chunk = (source as NSString).range(of: "Second part has a wrng word.")
        let issue = try XCTUnwrap(CorrectionDiff.issues(source: source, within: chunk, corrected: "Second part has a wrong word.",
                                                        explanation: "x").first)
        XCTAssertEqual(issue.original, "wrng")
        XCTAssertEqual(issue.prefix, "First part is fine.\n\nSecond part has a ".suffix(40).description)
        let resolved = ReviewResponse(issues: [issue], rewrites: []).resolve(in: source)
        XCTAssertEqual(resolved.first?.range, (source as NSString).range(of: "wrng"))
    }

    func testChunkWithoutSurroundingWhitespaceStillDiffsCleanly() {
        let source = "One sentence here. Two sentence wrng."
        let chunk = (source as NSString).range(of: " Two sentence wrng.")
        let found = CorrectionDiff.issues(source: source, within: chunk, corrected: "Two sentence wrong.", explanation: "x")
        XCTAssertEqual(found.map { "\($0.original)->\($0.replacement)" }, ["wrng.->wrong."])
    }
}
