import XCTest
@testable import EntrelinhaCore

final class SemanticVersionTests: XCTestCase {
    func testParsesTagAndBareVersions() {
        XCTAssertEqual(SemanticVersion("v1.2.3"), SemanticVersion("1.2.3"))
        XCTAssertEqual(SemanticVersion("1.2")?.patch, 0)
        XCTAssertEqual(SemanticVersion("1")?.minor, 0)
        XCTAssertNil(SemanticVersion("dev"))
    }

    func testPreReleaseSuffixIsIgnored() {
        XCTAssertEqual(SemanticVersion("v1.2.3-beta.1"), SemanticVersion("1.2.3"))
    }

    func testOrdering() {
        XCTAssertLessThan(SemanticVersion("1.2.2")!, SemanticVersion("1.2.3")!)
        XCTAssertLessThan(SemanticVersion("1.9.9")!, SemanticVersion("2.0.0")!)
        XCTAssertFalse(SemanticVersion("2.0.0")! < SemanticVersion("1.9.9")!)
    }

    func testInvalids() {
        XCTAssertNil(SemanticVersion(""))
        XCTAssertNil(SemanticVersion("v"))
        XCTAssertNil(SemanticVersion("x.y.z"))
    }
}
