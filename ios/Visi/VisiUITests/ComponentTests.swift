import XCTest

/// What VoiceOver is told by the components, and that each can be reached and used. Uses the debug design gallery.
final class ComponentTests: XCTestCase {
    @MainActor
    private func open(_ page: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-designGallery", page]
        app.launch()
        return app
    }

    @MainActor
    func testADisabledButtonGivesItsReason() {
        let app = open("buttons")
        let button = app.buttons["Add photo"]
        XCTAssertTrue(button.waitForExistence(timeout: 30))
        XCTAssertFalse(button.isEnabled)
        XCTAssertEqual(button.value as? String, "9 of 9. That is the most a month can hold.")
        XCTAssertFalse(app.buttons["Saving…"].isEnabled)
    }

    @MainActor
    func testAChipSaysWhetherItIsSelected() {
        let app = open("chips")
        let health = app.buttons["Health"]
        let career = app.buttons["Career"]
        XCTAssertTrue(health.waitForExistence(timeout: 30))
        XCTAssertTrue(health.isSelected)
        XCTAssertGreaterThanOrEqual(health.frame.height, 48)
        XCTAssertFalse(career.isSelected)
        career.tap()
        XCTAssertTrue(career.isSelected)
        XCTAssertFalse(health.isSelected)
    }

    @MainActor
    func testASwitchRowIsOneSwitch() {
        let app = open("rows")
        let row = app.switches["Hide goal on widget"]
        XCTAssertTrue(row.waitForExistence(timeout: 30))
        XCTAssertEqual(row.value as? String, "0")
        row.tap()
        XCTAssertEqual(row.value as? String, "1")
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Note'")).firstMatch.isEnabled)
    }

    @MainActor
    func testADialogCloses() {
        let app = open("dialog")
        let title = app.staticTexts["Delete this goal?"]
        XCTAssertTrue(title.waitForExistence(timeout: 30))
        app.buttons["Cancel"].tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 10))
    }

    @MainActor
    func testASheetClosesFromItsRows() {
        let app = open("sheet")
        let photos = app.buttons["Photos"]
        XCTAssertTrue(photos.waitForExistence(timeout: 30))
        photos.tap()
        XCTAssertTrue(photos.waitForNonExistence(timeout: 10))
    }

    @MainActor
    func testASingleLineFieldHasNoReturn() {
        let app = open("fields")
        let field = app.textViews["Goal"].firstMatch.exists ? app.textViews["Goal"] : app.textFields["Goal"]
        let first = field.firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 30))
        first.tap()
        first.typeText("\n")
        XCTAssertEqual(first.value as? String, "Run 5 km without stopping")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 10))
    }

    /// GEN-4: at the largest text size the dialog scrolls and its way out can still be reached.
    @MainActor
    func testADialogCanBeClosedAtTheLargestTextSize() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(en)", "-designGallery", "dialog",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
        ]
        app.launch()
        let title = app.staticTexts["Delete this goal?"]
        XCTAssertTrue(title.waitForExistence(timeout: 30))
        let cancel = app.buttons["Cancel"]
        for _ in 0..<5 where !cancel.isHittable { app.swipeUp() }
        cancel.tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 10))
    }
}
