import XCTest
@testable import EntrelinhaCore

final class AppListTests: XCTestCase {
    private let validated = ["at.studio.AsideBrowser", "net.whatsapp.WhatsApp", "me.paolino.fastsapp"]
    private let detected = ["com.tinyspeck.slackmacgap", "com.apple.Notes"]

    func testShowsOnlyInstalledApps() {
        let list = AppList(validated: validated, detected: detected)
        let installed: Set = ["me.paolino.fastsapp", "com.apple.Notes"]
        XCTAssertEqual(list.visible { installed.contains($0) }, ["me.paolino.fastsapp", "com.apple.Notes"])
    }

    func testValidatedAppsAreOnByDefault() {
        let list = AppList(validated: validated, detected: detected)
        XCTAssertTrue(list.allows("me.paolino.fastsapp"))
    }

    func testDetectedAppsAreOffUntilTurnedOn() {
        var list = AppList(validated: validated, detected: detected)
        XCTAssertFalse(list.allows("com.tinyspeck.slackmacgap"))
        list.setEnabled("com.tinyspeck.slackmacgap", true)
        XCTAssertTrue(list.allows("com.tinyspeck.slackmacgap"))
        list.setEnabled("com.tinyspeck.slackmacgap", false)
        XCTAssertFalse(list.allows("com.tinyspeck.slackmacgap"))
    }

    func testValidatedAppsCanBeTurnedOff() {
        var list = AppList(validated: validated)
        list.setEnabled("me.paolino.fastsapp", false)
        XCTAssertFalse(list.allows("me.paolino.fastsapp"))
    }

    func testUnknownAppsAreNeverAllowed() {
        var list = AppList(validated: validated, detected: detected)
        list.setEnabled("com.apple.Safari", true)
        XCTAssertFalse(list.allows("com.apple.Safari"))
    }

    func testDetectedListSkipsValidatedApps() {
        let list = AppList(validated: validated, detected: ["me.paolino.fastsapp", "com.apple.Notes"])
        XCTAssertEqual(list.all, validated + ["com.apple.Notes"])
    }

    func testAddingADetectedAppTurnsItOn() {
        var list = AppList(validated: validated, detected: detected)
        list.add("com.apple.Notes")
        XCTAssertTrue(list.allows("com.apple.Notes"))
        XCTAssertTrue(list.canRemove("com.apple.Notes"))
        XCTAssertEqual(list.all.filter { $0 == "com.apple.Notes" }.count, 1)
        list.remove("com.apple.Notes")
        XCTAssertFalse(list.allows("com.apple.Notes"))
        XCTAssertTrue(list.all.contains("com.apple.Notes"))
    }

    func testAddedAppsAreOnAndRemovable() {
        var list = AppList(validated: validated)
        list.add("com.apple.TextEdit")
        list.add("com.apple.TextEdit")
        list.add("me.paolino.fastsapp")
        XCTAssertEqual(list.added, ["com.apple.TextEdit"])
        XCTAssertTrue(list.allows("com.apple.TextEdit"))
        XCTAssertTrue(list.canRemove("com.apple.TextEdit"))
        XCTAssertFalse(list.canRemove("me.paolino.fastsapp"))
    }

    func testRemoveClearsAddedAppAndItsFlag() {
        var list = AppList(validated: [], added: ["com.apple.TextEdit"], disabled: ["com.apple.TextEdit"])
        list.remove("com.apple.TextEdit")
        XCTAssertFalse(list.allows("com.apple.TextEdit"))
        XCTAssertEqual(list.disabled, [])
    }

    func testRemoveIgnoresValidatedApps() {
        var list = AppList(validated: validated)
        list.remove("me.paolino.fastsapp")
        XCTAssertTrue(list.allows("me.paolino.fastsapp"))
    }

    func testUninstalledAddedAppIsHidden() {
        let list = AppList(validated: [], added: ["com.example.Gone"])
        XCTAssertEqual(list.visible { _ in false }, [])
    }

    func testRejectsInvalidBundleIDs() {
        var list = AppList(validated: [])
        list.add("")
        list.add("has space")
        XCTAssertEqual(list.added, [])
    }
}
