import XCTest
@testable import EntrelinhaCore

final class RuleEngineTests: XCTestCase {
    private func match(_ text: String, _ rule: String) -> RuleMatch? {
        RuleEngine().check(text).first { $0.rule == rule }
    }

    private func assertMatch(
        _ text: String,
        _ rule: String,
        _ original: String,
        _ replacement: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        guard let match = match(text, rule) else {
            XCTFail("Expected \(rule) to match: \(text)", file: file, line: line)
            return
        }
        XCTAssertEqual(match.original, original, file: file, line: line)
        XCTAssertEqual(match.replacement, replacement, file: file, line: line)
        XCTAssertEqual((text as NSString).substring(with: match.range), original, file: file, line: line)
    }

    private func assertNoMatch(_ text: String, _ rule: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertNil(match(text, rule), "Expected \(rule) to ignore: \(text)", file: file, line: line)
    }

    // MARK: - Portuguese: a gente + verb

    func testAgenteTakesThirdPersonSingular() {
        assertMatch("A gente terminamos a versão.", "pt.a-gente.verb", "terminamos", "terminou")
        assertMatch("A gente falamos amanhã.", "pt.a-gente.verb", "falamos", "falou")
    }

    func testAgenteCorrectThirdPersonIsIgnored() {
        assertNoMatch("A gente terminou a versão.", "pt.a-gente.verb")
        assertNoMatch("A gente conversa amanhã.", "pt.a-gente.verb")
    }

    func testAgenteRuleDoesNotTouchTheNoun() {
        assertNoMatch("O agente terminou a versão.", "pt.a-gente.verb")
    }

    // MARK: - Portuguese: agente vs a gente

    func testAgenteAfterTimeAdverbBecomesTwoWords() {
        assertMatch("Amanhã agente conversa sobre isso.", "pt.agente.two-words", "agente", "a gente")
        assertMatch("Depois agente vê isso.", "pt.agente.two-words", "agente", "a gente")
    }

    func testNounAgenteIsIgnored() {
        assertNoMatch("O agente conversa sobre isso.", "pt.agente.two-words")
        assertNoMatch("Amanhã o agente conversa.", "pt.agente.two-words")
    }

    // MARK: - English subject-verb agreement

    func testFirstPersonHasBecomesHave() {
        assertMatch("I has finished the draft.", "en.subject-verb", "has", "have")
        assertMatch("i has finished", "en.subject-verb", "has", "have")
    }

    func testThirdPersonHaveBecomesHas() {
        assertMatch("He have finished the draft.", "en.subject-verb", "have", "has")
        assertMatch("She have a plan.", "en.subject-verb", "have", "has")
        assertMatch("It have changed.", "en.subject-verb", "have", "has")
    }

    func testPluralSubjectsKeepHave() {
        assertMatch("They has a plan.", "en.subject-verb", "has", "have")
        assertMatch("We has a plan.", "en.subject-verb", "has", "have")
    }

    func testCorrectAgreementIsIgnored() {
        assertNoMatch("I have finished the draft.", "en.subject-verb")
        assertNoMatch("He has finished the draft.", "en.subject-verb")
    }

    // MARK: - English its / it's

    func testItsBeforeVerbBecomesContraction() {
        assertMatch("its raining today", "en.its", "its", "it's")
        assertMatch("Its a good idea.", "en.its", "Its", "It's")
        assertMatch("its not ready", "en.its", "its", "it's")
    }

    func testPossessiveItsIsIgnored() {
        assertNoMatch("The dog wagged its tail.", "en.its")
        assertNoMatch("The company changed its name.", "en.its")
    }

    // MARK: - English discuss about

    func testDiscussAboutDropsPreposition() {
        assertMatch("We can discuss about it.", "en.discuss-about", "discuss about", "discuss")
        assertMatch("Let us discusses about the plan.", "en.discuss-about", "discusses about", "discusses")
    }

    func testDiscussAboutIsIgnoredWhenCorrect() {
        assertNoMatch("We can discuss it.", "en.discuss-about")
        assertNoMatch("We discussed the plan.", "en.discuss-about")
    }

    // MARK: - Portuguese crase

    func testCraseBeforeMasculineBecomesA() {
        assertMatch("Fui à pé até o mercado.", "pt.crase", "à pé", "a pé")
        assertMatch("Voltei à trabalho.", "pt.crase", "à trabalho", "a trabalho")
    }

    func testCraseBeforeFeminineIsIgnored() {
        assertNoMatch("Fui à praia.", "pt.crase")
        assertNoMatch("Voltei à escola.", "pt.crase")
    }

    // MARK: - Engine behavior

    func testDisabledRuleDoesNotRun() {
        let engine = RuleEngine(disabled: ["en.its"])
        let text = "its raining"

        XCTAssertTrue(engine.check(text).isEmpty)
        XCTAssertEqual(RuleEngine().check(text).count, 1)
    }

    func testAllRulesAreListed() {
        XCTAssertEqual(Set(RuleEngine.allRuleIDs), Set([
            "pt.a-gente.verb", "pt.agente.two-words", "en.subject-verb",
            "en.its", "en.discuss-about", "pt.crase"
        ]))
    }

    func testMatchesAreSortedByLocation() {
        let text = "I has a dog. its raining. We can discuss about it."
        let matches = RuleEngine().check(text)

        XCTAssertEqual(matches.count, 3)
        XCTAssertEqual(matches.map(\.range.location), matches.map(\.range.location).sorted())
    }
}
