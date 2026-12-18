import Foundation
import XCTest

final class BrewfilePickerSmokeUITests: BrewUITestCase {
    @MainActor
    func testCancelsThenInstallsExtensionlessBrewfile() throws {
        let folder = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Brewfile Picker \(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("Brewfile")
        try Data("# Picker fixture; no real packages\n".utf8).write(to: file)
        let invocations = folder.appendingPathComponent("Brewfile.invocations")

        let app = launch(.installedBasic).app
        let menu = app.menuBarItems["File"]
        let install = menu.menuItems["Install from Brewfile…"]
        let cancel = app.buttons.matching(identifier: "Cancel").firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: BrewUITestTimeout.default))
        menu.click()
        XCTAssertTrue(install.waitForExistence(timeout: BrewUITestTimeout.default))
        install.click()
        XCTAssertTrue(cancel.waitForExistence(timeout: BrewUITestTimeout.default))
        app.typeKey(XCUIKeyboardKey.escape, modifierFlags: [])
        let closed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: cancel)
        XCTAssertEqual(XCTWaiter.wait(for: [closed], timeout: 8), .completed)
        XCTAssertFalse(FileManager.default.fileExists(atPath: invocations.path))

        menu.click()
        install.click()
        XCTAssertTrue(cancel.waitForExistence(timeout: BrewUITestTimeout.default))
        app.typeKey("g", modifierFlags: [.command, .shift])
        app.typeText(folder.path)
        app.typeKey(XCUIKeyboardKey.return, modifierFlags: [])
        let brewfile = app.descendants(matching: .any).matching(
            NSPredicate(format: "label == %@ OR identifier == %@", "Brewfile", "Brewfile"),
        ).firstMatch
        guard brewfile.waitForExistence(timeout: 10) else {
            XCTFail("Brewfile was not exposed after opening the fixture folder. Accessibility tree: \(app.debugDescription)")
            return
        }
        brewfile.click()
        let confirm = app.buttons.matching(identifier: "Install").firstMatch
        XCTAssertTrue(confirm.exists && confirm.isEnabled)
        confirm.click()

        let markerWritten = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            FileManager.default.fileExists(atPath: invocations.path)
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [markerWritten], timeout: 12), .completed)
        XCTAssertEqual(
            try String(contentsOf: invocations, encoding: .utf8).split(separator: "\n").map {
                String($0).replacingOccurrences(of: "--file=/private/var/", with: "--file=/var/")
            },
            ["bundle", "install", "--no-upgrade", "--file=\(file.resolvingSymlinksInPath().path)"].map {
                $0.replacingOccurrences(of: "--file=/private/var/", with: "--file=/var/")
            },
        )
    }
}
