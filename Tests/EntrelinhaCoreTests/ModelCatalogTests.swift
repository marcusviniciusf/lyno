import XCTest
@testable import EntrelinhaCore

final class ModelCatalogTests: XCTestCase {
    private let available = [
        "anthropic/claude-haiku-5-5",
        "fireworks-ai/accounts/fireworks/models/glm-5p3",
        "fireworks-ai/accounts/fireworks/models/glm-5p3-flash",
        "fireworks-ai/accounts/fireworks/models/glm-5p3-flash-priority",
        "fireworks-ai/accounts/fireworks/routers/glm-5p3-flash-flex",
        "opencode/deepseek-v4.1-flash-free"
    ]

    func testParseKeepsProviderModelLinesOnly() {
        let output = "opencode/big-pickle\n\nWarning: something happened\nanthropic/claude-haiku-5-5\n  \nnot-a-model\n"
        XCTAssertEqual(ModelCatalog.parse(output), ["opencode/big-pickle", "anthropic/claude-haiku-5-5"])
    }

    func testParseDropsDuplicates() {
        XCTAssertEqual(ModelCatalog.parse("a/b\na/b\nc/d"), ["a/b", "c/d"])
    }

    func testAvailableModelIsNotMissing() {
        XCTAssertFalse(ModelCatalog.isMissing("opencode/deepseek-v4.1-flash-free", in: available))
    }

    func testUnknownModelIsMissing() {
        XCTAssertTrue(ModelCatalog.isMissing("opencode-go/glm-5.3-flash", in: available))
    }

    func testEmptyCatalogNeverReportsMissing() {
        XCTAssertFalse(ModelCatalog.isMissing("opencode-go/glm-5.3-flash", in: []))
    }

    func testClosestMatchesVersionWrittenWithP() {
        XCTAssertEqual(ModelCatalog.closest(to: "opencode-go/glm-5.3-flash", in: available),
                       "fireworks-ai/accounts/fireworks/models/glm-5p3-flash")
    }

    func testClosestPrefersSameProviderOnTie() {
        let list = ["other/glm-5.3-flash", "opencode/glm-5.3-flash"]
        XCTAssertEqual(ModelCatalog.closest(to: "opencode/glm-5-3-flash", in: list), "opencode/glm-5.3-flash")
    }

    func testClosestReturnsNilWhenNothingIsSimilar() {
        XCTAssertNil(ModelCatalog.closest(to: "opencode-go/glm-5.3-flash", in: ["anthropic/claude-haiku-5-5", "opencode/big-pickle"]))
    }

    func testClosestIgnoresTheSameModel() {
        XCTAssertNil(ModelCatalog.closest(to: "opencode/big-pickle", in: ["opencode/big-pickle"]))
    }
}

final class OpenCodeLocatorTests: XCTestCase {
    func testPrefersTheInstallerPathWhenPresent() {
        let path = OpenCodeLocator.defaultPath(home: "/Users/a") { $0 == "/Users/a/.opencode/bin/opencode" || $0 == "/opt/homebrew/bin/opencode" }
        XCTAssertEqual(path, "/Users/a/.opencode/bin/opencode")
    }

    func testFallsBackToHomebrew() {
        let path = OpenCodeLocator.defaultPath(home: "/Users/a") { $0 == "/opt/homebrew/bin/opencode" }
        XCTAssertEqual(path, "/opt/homebrew/bin/opencode")
    }

    func testFallsBackToUsrLocal() {
        let path = OpenCodeLocator.defaultPath(home: "/Users/a") { $0 == "/usr/local/bin/opencode" }
        XCTAssertEqual(path, "/usr/local/bin/opencode")
    }

    func testReturnsInstallerPathWhenNothingExists() {
        XCTAssertEqual(OpenCodeLocator.defaultPath(home: "/Users/a") { _ in false }, "/Users/a/.opencode/bin/opencode")
    }
}
