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

    // MARK: The Done key (ADR-004 rule 1)

    @MainActor
    private func field(_ label: String, in app: XCUIApplication) -> XCUIElement {
        let view = app.textViews[label].firstMatch
        return view.waitForExistence(timeout: 10) ? view : app.textFields[label].firstMatch
    }

    @MainActor
    private func assertKeyboardClosed(_ app: XCUIApplication) {
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 10))
    }

    @MainActor
    func testDoneKeepsSelectedText() {
        let app = open("fields")
        let goal = field("Goal", in: app)
        XCTAssertTrue(goal.waitForExistence(timeout: 30))
        // On the first word, which a double tap selects.
        goal.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5))
            .withOffset(CGVector(dx: 30, dy: 0)).doubleTap()
        XCTAssertTrue(app.menuItems["Cut"].waitForExistence(timeout: 10), "Nothing is selected")
        goal.typeText("\n")
        XCTAssertEqual(goal.value as? String, "Run 5 km without stopping")
        assertKeyboardClosed(app)
    }

    @MainActor
    func testDoneAtTheLimitWithTheCursorAtTheEnd() {
        let app = open("limit")
        let goal = field("Goal", in: app)
        XCTAssertTrue(goal.waitForExistence(timeout: 30))
        goal.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        goal.typeText("Z")
        XCTAssertEqual(goal.value as? String, "Run 5 km ok", "The caller's limit holds")
        goal.typeText("\n")
        XCTAssertEqual(goal.value as? String, "Run 5 km ok")
        assertKeyboardClosed(app)
    }

    @MainActor
    func testDoneAtTheLimitWithTheCursorInTheMiddle() {
        let app = open("limit")
        let goal = field("Goal", in: app)
        XCTAssertTrue(goal.waitForExistence(timeout: 30))
        goal.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        for _ in 0..<3 { goal.typeKey(.leftArrow, modifierFlags: []) }
        // Replacing the letter before the cursor shows where the cursor is.
        goal.typeText(XCUIKeyboardKey.delete.rawValue + "X")
        XCTAssertEqual(goal.value as? String, "Run 5 kX ok")
        goal.typeText("\n")
        XCTAssertEqual(goal.value as? String, "Run 5 kX ok")
        assertKeyboardClosed(app)
    }

    // MARK: The message block and the sheet

    /// A finger dragged from the element to further down the screen.
    @MainActor
    private func pullDown(from element: XCUIElement, by distance: CGFloat = 400) {
        let start = element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(
            forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance)), withVelocity: .fast,
            thenHoldForDuration: 0)
    }

    @MainActor
    func testAMessageButtonIsAtLeastItsDrawnWidth() {
        let app = open("blocks")
        let button = app.buttons["Try again"]
        XCTAssertTrue(button.waitForExistence(timeout: 30))
        XCTAssertGreaterThanOrEqual(button.frame.width, 200)
    }

    @MainActor
    func testASheetIsFlushWithTheSidesAndASwipeDownClosesIt() {
        let app = open("sheet")
        let photos = app.buttons["Photos"]
        XCTAssertTrue(photos.waitForExistence(timeout: 30))
        let title = app.staticTexts["Add"].firstMatch
        XCTAssertEqual(title.frame.minX, 16, accuracy: 1, "The sheet's content starts 16 from the screen's edge")
        // A short, slow pull from a row neither closes the sheet nor presses the row.
        let row = photos.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        row.press(
            forDuration: 0.05, thenDragTo: row.withOffset(CGVector(dx: 0, dy: 40)), withVelocity: .slow,
            thenHoldForDuration: 0.2)
        XCTAssertFalse(photos.waitForNonExistence(timeout: 2))
        pullDown(from: title)
        XCTAssertTrue(photos.waitForNonExistence(timeout: 10))
        // And it opens again.
        app.buttons["Add"].tap()
        XCTAssertTrue(photos.waitForExistence(timeout: 10))
    }

    @MainActor
    func testATapOutsideClosesASheet() {
        let app = open("sheet")
        let photos = app.buttons["Photos"]
        XCTAssertTrue(photos.waitForExistence(timeout: 30))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).tap()
        XCTAssertTrue(photos.waitForNonExistence(timeout: 10))
    }

    @MainActor
    func testASheetStaysAboveTheKeyboard() {
        let app = open("sheetfield")
        let note = field("Note", in: app)
        XCTAssertTrue(note.waitForExistence(timeout: 30))
        note.tap()
        let keyboard = app.keyboards.firstMatch
        XCTAssertTrue(keyboard.waitForExistence(timeout: 10))
        note.typeText("Ran twice")
        XCTAssertEqual(note.value as? String, "Ran twice")
        let save = app.buttons["Save"]
        XCTAssertLessThanOrEqual(save.frame.maxY, keyboard.frame.minY)
        save.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 10))
    }

    /// GEN-4: a sheet taller than the screen scrolls, and a pull down from its top still closes it.
    @MainActor
    func testATallSheetScrollsBeforeItCloses() {
        let app = XCUIApplication()
        app.launchArguments = [
            "-AppleLanguages", "(en)", "-designGallery", "longsheet",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
        ]
        app.launch()
        let title = app.staticTexts["Add"].firstMatch
        let first = app.buttons["Goal 1"]
        XCTAssertTrue(first.waitForExistence(timeout: 30))
        let start = title.frame.minY
        app.swipeUp()
        XCTAssertLessThan(title.frame.minY, start, "The content scrolls")
        // Pulls scroll back to the top first, and the sheet stays.
        for _ in 0..<6 where title.frame.minY < start - 1 {
            app.swipeDown(velocity: .slow)
        }
        XCTAssertTrue(first.exists)
        XCTAssertEqual(title.frame.minY, start, accuracy: 1)
        pullDown(from: title)
        XCTAssertTrue(first.waitForNonExistence(timeout: 10))
    }

    // MARK: One sheet or dialog after another

    /// A row of the first sheet closes it and opens the next cover. The next one must appear and close, the page
    /// must work afterwards, and the first sheet must open again.
    @MainActor
    private func handOver(from start: String, row: String, to title: String) {
        let app = open("handover")
        XCTAssertTrue(app.buttons[start].waitForExistence(timeout: 30))
        for turn in 0..<2 {
            app.buttons[start].tap()
            XCTAssertTrue(app.buttons[row].waitForExistence(timeout: 10), "The first sheet opens")
            // It may still be sliding in, and a tap aimed at a moving row can miss it.
            sleep(1)
            app.buttons[row].tap()
            XCTAssertTrue(app.staticTexts[title].waitForExistence(timeout: 10), "The next cover appears")
            app.buttons["Close"].firstMatch.tap()
            XCTAssertTrue(app.staticTexts[title].waitForNonExistence(timeout: 10))
            app.buttons["Tapped \(turn)"].tap()
            XCTAssertTrue(app.buttons["Tapped \(turn + 1)"].waitForExistence(timeout: 10), "The page is tappable")
        }
        app.buttons[start].tap()
        XCTAssertTrue(app.buttons[row].waitForExistence(timeout: 10), "The first sheet reopens")
    }

    /// Each pair is tried with the two opening in the same tap and with the second a moment later.
    @MainActor
    func testASheetHandsOverToASheetOnTheSameView() {
        handOver(from: "Same view", row: "Open sheet", to: "Second")
    }

    @MainActor
    func testASheetHandsOverToASheetOnTheSameViewLater() {
        handOver(from: "Same view", row: "Open sheet later", to: "Second")
    }

    @MainActor
    func testASheetHandsOverToADialogOnTheSameView() {
        handOver(from: "Same view", row: "Open dialog", to: "Third")
    }

    @MainActor
    func testASheetHandsOverToADialogOnTheSameViewLater() {
        handOver(from: "Same view", row: "Open dialog later", to: "Third")
    }

    @MainActor
    func testASheetHandsOverToASheetOnTheSameViewInReverseOrder() {
        handOver(from: "Reversed", row: "Open sheet", to: "Second")
    }

    @MainActor
    func testASheetHandsOverToASheetOnTheSameViewInReverseOrderLater() {
        handOver(from: "Reversed", row: "Open sheet later", to: "Second")
    }

    @MainActor
    func testASheetHandsOverToADialogOnTheSameViewInReverseOrder() {
        handOver(from: "Reversed", row: "Open dialog", to: "Third")
    }

    @MainActor
    func testASheetHandsOverToADialogOnTheSameViewInReverseOrderLater() {
        handOver(from: "Reversed", row: "Open dialog later", to: "Third")
    }

    @MainActor
    func testASheetHandsOverToASheetOnAnotherView() {
        handOver(from: "Separate views", row: "Open sheet", to: "Second")
    }

    @MainActor
    func testASheetHandsOverToASheetOnAnotherViewLater() {
        handOver(from: "Separate views", row: "Open sheet later", to: "Second")
    }

    @MainActor
    func testASheetHandsOverToADialogOnAnotherView() {
        handOver(from: "Separate views", row: "Open dialog", to: "Third")
    }

    @MainActor
    func testASheetHandsOverToADialogOnAnotherViewLater() {
        handOver(from: "Separate views", row: "Open dialog later", to: "Third")
    }

    @MainActor
    func testASheetHandsOverToASheetOnAViewBehind() {
        handOver(from: "Behind", row: "Open sheet", to: "Second")
    }

    @MainActor
    func testASheetHandsOverToASheetOnAViewBehindLater() {
        handOver(from: "Behind", row: "Open sheet later", to: "Second")
    }

    @MainActor
    func testASheetHandsOverToADialogOnAViewBehind() {
        handOver(from: "Behind", row: "Open dialog", to: "Third")
    }

    @MainActor
    func testASheetHandsOverToADialogOnAViewBehindLater() {
        handOver(from: "Behind", row: "Open dialog later", to: "Third")
    }

    @MainActor
    func testADialogOpensOverASheet() {
        let app = open("handover")
        XCTAssertTrue(app.buttons["Same view"].waitForExistence(timeout: 30))
        app.buttons["Same view"].tap()
        XCTAssertTrue(app.buttons["Ask"].waitForExistence(timeout: 10))
        sleep(1)
        app.buttons["Ask"].tap()
        XCTAssertTrue(app.staticTexts["Over the sheet"].waitForExistence(timeout: 10))
        app.buttons["Back"].tap()
        XCTAssertTrue(app.staticTexts["Over the sheet"].waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Ask"].exists, "The sheet stays")
    }

    /// A sheet's row puts another page in this one's place, and that page opens a dialog at once.
    @MainActor
    func testADialogOfANewPageOpensFromASheetRow() {
        let app = open("handover")
        XCTAssertTrue(app.buttons["Same view"].waitForExistence(timeout: 30))
        app.buttons["Same view"].tap()
        XCTAssertTrue(app.buttons["Change page"].waitForExistence(timeout: 10))
        sleep(1)
        app.buttons["Change page"].tap()
        XCTAssertTrue(app.staticTexts["On the new page"].waitForExistence(timeout: 10))
        app.buttons["Back"].tap()
        XCTAssertTrue(app.staticTexts["On the new page"].waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["New page"].isHittable)
    }

    @MainActor
    func testASheetClosedByDismissOpensAgain() {
        let app = open("handover")
        XCTAssertTrue(app.buttons["Same view"].waitForExistence(timeout: 30))
        for _ in 0..<2 {
            app.buttons["Same view"].tap()
            XCTAssertTrue(app.buttons["Dismiss"].waitForExistence(timeout: 10))
            app.buttons["Dismiss"].tap()
            XCTAssertTrue(app.buttons["Dismiss"].waitForNonExistence(timeout: 10))
        }
    }
}
