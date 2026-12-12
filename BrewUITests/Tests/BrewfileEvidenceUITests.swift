import XCTest

final class BrewfileEvidenceUITests: BrewUITestCase {
    @MainActor
    func testFileMenuEvidence() {
        let app = launch(.installedBasic).app
        let file = app.menuBarItems["File"]
        XCTAssertTrue(file.waitForExistence(timeout: BrewUITestTimeout.default))
        file.click()
        XCTAssertTrue(file.menuItems["Save Brewfile…"].waitForExistence(timeout: BrewUITestTimeout.default))
        let install = file.menuItems["Install from Brewfile…"]
        let candidate = ProcessInfo.processInfo.environment["BREWUI_FILE_MENU_CANDIDATE"] == "1"
        let snapshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        snapshot.name = "File menu"
        snapshot.lifetime = .keepAlways
        add(snapshot)

        if candidate {
            XCTAssertTrue(install.exists && install.isEnabled)
            install.click()
            let cancel = app.buttons.matching(identifier: "Cancel").firstMatch
            XCTAssertTrue(cancel.waitForExistence(timeout: BrewUITestTimeout.default))
            let picker = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            picker.name = "Brewfile picker"
            picker.lifetime = .keepAlways
            add(picker)
            cancel.click()
            XCTAssertTrue(app.windows.firstMatch.exists)
        } else {
            XCTAssertFalse(install.exists)
        }
    }
}
