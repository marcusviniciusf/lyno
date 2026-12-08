import XCTest
@testable import EntrelinhaCore

final class ReviewPromptTests: XCTestCase {
    func testIssuesPromptCarriesTheIssuesShape() throws {
        let prompt = try ReviewPrompt.build(source: "wrng messag", language: "en", part: .issues)

        XCTAssertTrue(prompt.contains("\"issues\""))
        XCTAssertTrue(prompt.contains("\"prefix\""))
        XCTAssertTrue(prompt.contains("\"suffix\""))
        XCTAssertFalse(prompt.contains("\"rewrites\""))
    }

    func testRewritesPromptCarriesTheRewritesShape() throws {
        let prompt = try ReviewPrompt.build(source: "wrng messag", language: "en", part: .rewrites)

        XCTAssertTrue(prompt.contains("\"rewrites\""))
        XCTAssertTrue(prompt.contains("\"tone\""))
        XCTAssertFalse(prompt.contains("\"issues\""))
    }

    func testLanguageLineSwitchesBetweenPortugueseAndEnglish() throws {
        let pt = try ReviewPrompt.build(source: "texto", language: "pt", part: .issues)
        let en = try ReviewPrompt.build(source: "text", language: "en", part: .issues)

        XCTAssertTrue(pt.contains("Brazilian Portuguese"))
        XCTAssertTrue(en.contains("in English"))
    }

    func testSourceIsJSONEscaped() throws {
        let prompt = try ReviewPrompt.build(source: "say \"hi\"\nbye", language: "en", part: .issues)

        XCTAssertTrue(prompt.contains(#"say \"hi\"\nbye"#))
    }

    func testPartsComposeIntoThePrompt() throws {
        let parts = try ReviewPrompt.parts(source: "wrng", language: "en", part: .issues)

        XCTAssertTrue(parts.instructions.contains("\"issues\""))
        XCTAssertTrue(parts.input.contains("wrng"))
        XCTAssertEqual(parts.text, try ReviewPrompt.build(source: "wrng", language: "en", part: .issues))
    }

    func testParsePlainText() throws {
        let json = #"{"issues":[{"original":"teh","replacement":"the","category":"correction","explanation":"Spelling"}],"rewrites":[]}"#

        let response = try ReviewResponse.parse(text: json, source: "teh cat")

        XCTAssertEqual(response.issues.count, 1)
    }

    func testParseFencedText() throws {
        let json = "```json\n{\"issues\":[],\"rewrites\":[]}\n```"

        let response = try ReviewResponse.parse(text: json, source: "Any text.")

        XCTAssertTrue(response.issues.isEmpty)
    }

    func testParseGarbageThrowsResponse() {
        XCTAssertThrowsError(try ReviewResponse.parse(text: "not json", source: "Any text.")) { error in
            XCTAssertEqual(error as? ReviewFailure, .response)
        }
    }
}

final class EngineChoiceTests: XCTestCase {
    func testSavedChoiceWins() {
        XCTAssertEqual(EngineChoice.resolve(saved: "apple", openCodeInstalled: true, appleAvailable: true), .apple)
        XCTAssertEqual(EngineChoice.resolve(saved: "opencode", openCodeInstalled: false, appleAvailable: true), .opencode)
        XCTAssertEqual(EngineChoice.resolve(saved: "openai", openCodeInstalled: true, appleAvailable: true), .openai)
        XCTAssertEqual(EngineChoice.resolve(saved: "none", openCodeInstalled: true, appleAvailable: true), .none)
    }

    func testFallsBackToOpenCodeWhenInstalled() {
        XCTAssertEqual(EngineChoice.resolve(saved: nil, openCodeInstalled: true, appleAvailable: true), .opencode)
    }

    func testFallsBackToAppleWhenOpenCodeIsMissing() {
        XCTAssertEqual(EngineChoice.resolve(saved: nil, openCodeInstalled: false, appleAvailable: true), .apple)
    }

    func testNoEngineWhenNothingIsAvailable() {
        XCTAssertEqual(EngineChoice.resolve(saved: nil, openCodeInstalled: false, appleAvailable: false), .none)
    }

    func testUnknownSavedValueFallsThrough() {
        XCTAssertEqual(EngineChoice.resolve(saved: "bogus", openCodeInstalled: true, appleAvailable: false), .opencode)
    }

    func testHTTPSIsAllowed() {
        XCTAssertTrue(EngineChoice.isAllowedBaseURL(URL(string: "https://api.openai.com/v1")!))
        XCTAssertTrue(EngineChoice.isAllowedBaseURL(URL(string: "https://openrouter.ai/api/v1")!))
    }

    func testHTTPIsAllowedOnlyOnLoopback() {
        XCTAssertTrue(EngineChoice.isAllowedBaseURL(URL(string: "http://localhost:11434/v1")!))
        XCTAssertTrue(EngineChoice.isAllowedBaseURL(URL(string: "http://127.0.0.1:1234/v1")!))
        XCTAssertTrue(EngineChoice.isAllowedBaseURL(URL(string: "http://[::1]:11434/v1")!))
    }

    func testRemoteHTTPAndOtherSchemesAreRejected() {
        XCTAssertFalse(EngineChoice.isAllowedBaseURL(URL(string: "http://api.example.com/v1")!))
        XCTAssertFalse(EngineChoice.isAllowedBaseURL(URL(string: "file:///tmp/model")!))
        XCTAssertFalse(EngineChoice.isAllowedBaseURL(URL(string: "ftp://example.com")!))
    }

    func testNamesPortugueseInputLanguage() throws {
        let prompt = try ReviewPrompt.build(source: "Ele vai na casa dela amanhã para ver o negócio", language: "en", part: .rewrites)
        XCTAssertTrue(prompt.contains("The input is written in Brazilian Portuguese."))
    }

    func testNamesEnglishInputLanguage() {
        XCTAssertEqual(ReviewPrompt.inputLanguage("I has went to the store yesterday"), "English")
    }

    func testFlaggedWordsTravelAsDataWithAHint() throws {
        let parts = try ReviewPrompt.parts(source: "wong text", language: "en", part: .issues, flagged: ["wong"])
        let input = try JSONSerialization.jsonObject(with: Data(parts.input.utf8)) as? [String: Any]
        XCTAssertEqual(input?["flagged"] as? [String], ["wong"])
        XCTAssertTrue(parts.instructions.contains("flagged lists words"))
        XCTAssertFalse(parts.instructions.contains("wong"))
    }

    func testNoFlaggedWordsKeepsThePromptUnchanged() throws {
        let parts = try ReviewPrompt.parts(source: "wong text", language: "en", part: .issues)
        XCTAssertFalse(parts.instructions.contains("flagged"))
        XCTAssertFalse(parts.input.contains("flagged"))
        let rewrites = try ReviewPrompt.parts(source: "wong text", language: "en", part: .rewrites, flagged: ["wong"])
        XCTAssertFalse(rewrites.instructions.contains("flagged lists words"))
    }
}
