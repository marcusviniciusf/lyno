import XCTest
@testable import EntrelinhaCore

final class TextChunkerTests: XCTestCase {
    func testShortTextIsOneChunk() {
        let text = "wrng messag tody"
        let chunks = TextChunker.chunks(text, limit: 100)

        XCTAssertEqual(chunks.count, 1)
        XCTAssertEqual(chunks[0].range, NSRange(location: 0, length: (text as NSString).length))
    }

    func testChunksCoverTheTextAndRespectTheLimit() {
        let text = String(repeating: "Frase curta. ", count: 30)
        let chunks = TextChunker.chunks(text, limit: 60)

        XCTAssertGreaterThan(chunks.count, 1)
        XCTAssertEqual(chunks.map(\.text).joined(), text)
        for chunk in chunks {
            XCTAssertLessThanOrEqual(chunk.text.utf16.count, 60)
            XCTAssertEqual((text as NSString).substring(with: chunk.range), chunk.text)
        }
    }

    func testAccentsAndEmojiStayWhole() {
        let text = String(repeating: "ação ☕️ wrng. ", count: 20)
        let chunks = TextChunker.chunks(text, limit: 40)

        XCTAssertEqual(chunks.map(\.text).joined(), text)
        for chunk in chunks {
            XCTAssertFalse(chunk.text.hasSuffix("\u{FE0F}"), "Split inside an emoji variation selector")
        }
    }

    func testParagraphBoundaryIsPreferred() {
        let text = "Primeiro parágrafo curto.\n\nSegundo parágrafo um pouco maior."
        let chunks = TextChunker.chunks(text, limit: 40)

        XCTAssertEqual(chunks.first?.text, "Primeiro parágrafo curto.\n\n")
    }
}

final class LanguageToolParserTests: XCTestCase {
    private func data(_ json: String) -> Data { Data(json.utf8) }

    func testAccentedTextBeforeTheMatch() throws {
        let source = "ação wrng hoje"
        let json = #"{"matches":[{"message":"Possible typo","offset":5,"length":4,"replacements":[{"value":"wrong"}]}]}"#

        let found = try LanguageToolParser.parse(data: data(json), source: source)

        XCTAssertEqual(found.count, 1)
        XCTAssertEqual((source as NSString).substring(with: found[0].range), "wrng")
    }

    func testEmojiBeforeTheMatchUsesUTF16Offsets() throws {
        // Offsets captured from api.languagetool.org for this exact text: emoji count as 2 UTF-16 units.
        let source = "😀😀 I has a wrng word"
        let json = #"{"matches":[{"message":"Possible typo","offset":13,"length":4,"replacements":[{"value":"wrong"}]}]}"#

        let found = try LanguageToolParser.parse(data: data(json), source: source)

        XCTAssertEqual(found.count, 1)
        XCTAssertEqual((source as NSString).substring(with: found[0].range), "wrng")
    }

    func testSkipsMatchesWithoutReplacementOrOutOfRange() throws {
        let json = #"{"matches":[{"message":"x","offset":0,"length":3,"replacements":[]},{"message":"y","offset":90,"length":3,"replacements":[{"value":"z"}]}]}"#

        XCTAssertTrue(try LanguageToolParser.parse(data: data(json), source: "abc").isEmpty)
    }

    func testMalformedJSONThrows() {
        XCTAssertThrowsError(try LanguageToolParser.parse(data: Data("nope".utf8), source: "abc")) { error in
            XCTAssertEqual(error as? ReviewFailure, .response)
        }
    }
}
