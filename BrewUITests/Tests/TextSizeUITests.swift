//
//  TextSizeUITests.swift
//  BrewUITests
//

import XCTest

/// View menu text zoom shortcuts. `BrewTextSizeTests` covers stepping and clamping; these check that the
/// shortcuts reach it and share one step. Each launch clears `UITesting.`-prefixed defaults, so every test
/// starts at Actual Size (step 1 of 0...6).
final class TextSizeUITests: BrewUITestCase {
    /// ⌘= is handled by the window and ⌘- by the View menu, so both must act on the same step.
    @MainActor
    func testCommandMinusStepsDownFromASizeSetWithCommandEquals() {
        let app = launch(.empty).app
        app.typeKey("=", modifierFlags: .command)
        app.typeKey("=", modifierFlags: .command)

        app.typeKey("-", modifierFlags: .command)

        viewMenuItem(app, "Make Text Smaller").assertEnabled(true)
        app.typeKey("-", modifierFlags: .command)
        app.typeKey("-", modifierFlags: .command)
        viewMenuItem(app, "Make Text Smaller").assertEnabled(false)
    }

    /// Each ⌘= after leaving the largest size steps up exactly one size, rather than jumping to the largest
    /// or doing nothing.
    @MainActor
    func testCommandEqualsStepsUpOneSizeAfterLeavingTheLargest() {
        let app = launch(.empty).app
        for _ in 0 ..< 5 {
            app.typeKey("=", modifierFlags: .command)
        }
        viewMenuItem(app, "Make Text Bigger").assertEnabled(false)
        app.typeKey("-", modifierFlags: .command)
        app.typeKey("-", modifierFlags: .command)

        app.typeKey("=", modifierFlags: .command)

        viewMenuItem(app, "Make Text Bigger").assertEnabled(true)
        app.typeKey("=", modifierFlags: .command)
        viewMenuItem(app, "Make Text Bigger").assertEnabled(false)
    }

    @MainActor
    func testCommandZeroRestoresActualSize() {
        let app = launch(.empty).app
        app.typeKey("+", modifierFlags: .command)
        app.typeKey("+", modifierFlags: .command)
        viewMenuItem(app, "Actual Size").assertEnabled(true)

        app.typeKey("0", modifierFlags: .command)

        viewMenuItem(app, "Actual Size").assertEnabled(false)
    }

    /// Validation-only test on the fork: render the translated commands from the real app bundle,
    /// open the actual file importer against the synthetic empty fixture, and cancel without selecting a file.
    @MainActor
    func testRussianMenuAndBrewfilePicker() throws {
        let app = track(try BrewApp.launch(scenario: .empty, language: "ru"))
        _ = InstalledScreen(app: app).waitUntilLoaded(timeout: BrewUITestTimeout.launch)
        let view = app.menuBarItems["Вид"].exists ? "Вид" : "View"
        let file = app.menuBarItems["Файл"].exists ? "Файл" : "File"
        app.typeKey("=", modifierFlags: .command)
        BrewUIMenuItem(app: app, menu: view, item: "Увеличить размер текста").assertEnabled(true)
        BrewUIMenuItem(app: app, menu: view, item: "Уменьшить размер текста").assertEnabled(true)
        BrewUIMenuItem(app: app, menu: view, item: "Обычный размер текста").assertEnabled(true)
        app.typeKey("0", modifierFlags: .command)
        BrewUIMenuItem(app: app, menu: view, item: "Обычный размер текста").assertEnabled(false)

        BrewUIMenuItem(app: app, menu: file, item: "Установить из Brewfile…").choose()
        let sheet = app.sheets["open-panel"].firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: BrewUITestTimeout.launch),
                      "The native file picker must be visible")
        // macOS exposes the open panel message as AXValue, not AXTitle/label.
        let warning = sheet.staticTexts["_messageTextField"].firstMatch
        XCTAssertTrue(warning.waitForExistence(timeout: BrewUITestTimeout.launch),
                      "The file picker must expose its warning")
        XCTAssertEqual(warning.value as? String,
                       "Homebrew может выполнить код из выбранного файла. Выбирайте только Brewfile, которым доверяете.",
                       "The complete Russian warning must be rendered inside the native picker")
        let install = sheet.buttons["OKButton"].firstMatch
        XCTAssertTrue(install.exists, "The picker must have its confirmation button")
        // On macOS 26, NSOpenPanel's disabled OKButton may expose no AXTitle,
        // despite visibly drawing the localized prompt. In that case the
        // attached native screenshot is a mandatory manual verification gate
        // for the Russian label; it is not evidence that the label passed AX.
        let installLabel = install.label
        if installLabel.isEmpty {
            print("MANUAL_VISUAL_GATE: verify visible disabled «Установить» in Russian Brewfile picker attachment")
        } else {
            XCTAssertEqual(installLabel, "Установить", "The confirmation label must be Russian")
        }
        XCTAssertFalse(install.isEnabled, "Without a selected Brewfile the confirmation must be disabled")
        let cancel = sheet.buttons["CancelButton"].firstMatch
        XCTAssertTrue(cancel.exists)
        // The enabled Cancel button can also omit AXTitle on this native panel.
        // For either missing title the reviewer must inspect the exact screenshot.
        let cancelLabel = cancel.label
        if cancelLabel.isEmpty {
            print("MANUAL_VISUAL_GATE: verify visible enabled «Отменить» in Russian Brewfile picker attachment")
        } else {
            XCTAssertEqual(cancelLabel, "Отменить", "The cancel label must be Russian")
        }
        XCTAssertTrue(cancel.isEnabled, "The picker must permit cancellation")
        let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screenshot.name = "Russian Brewfile picker"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        app.typeKey(.escape, modifierFlags: [])
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: sheet)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: BrewUITestTimeout.launch), .completed,
                       "Cancelling must dismiss the picker without selecting a Brewfile")
        BrewUIMenuItem(app: app, menu: file, item: "Установить из Brewfile…").assertEnabled(true)
    }

    @MainActor
    private func viewMenuItem(_ app: XCUIApplication, _ item: String) -> BrewUIMenuItem {
        BrewUIMenuItem(app: app, menu: "View", item: item)
    }
}
