import XCTest

final class StartUpTests: XCTestCase {
    @MainActor
    func testOpensOnTheCurrentMonth() {
        assertShowsTheCurrentMonth(language: "en")
    }

    /// GEN-2: a phone set to French gets English.
    @MainActor
    func testFrenchFallsBackToEnglish() {
        assertShowsTheCurrentMonth(language: "fr")
    }

    @MainActor
    private func assertShowsTheCurrentMonth(language: String) {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(\(language))"]
        app.launch()

        let today = Calendar(identifier: .gregorian).dateComponents([.year, .month], from: Date())
        let english = DateFormatter()
        english.locale = Locale(identifier: "en_US_POSIX")
        XCTAssertTrue(app.staticTexts[String(today.year!)].waitForExistence(timeout: 30))
        XCTAssertTrue(app.staticTexts[english.monthSymbols[today.month! - 1]].exists)
    }
}
