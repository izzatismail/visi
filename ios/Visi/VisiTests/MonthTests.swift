import Foundation
import Testing
import VisiDomain

@testable import Visi

struct MonthTests {
    private func name(_ month: Int, in language: String) throws -> String {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        let key = MonthNames.resource(for: month).key
        return bundle.localizedString(forKey: key, value: nil, table: nil)
    }

    @Test func englishNamesMatchTheGregorianMonths() throws {
        let expected = [
            "January", "February", "March", "April", "May", "June",
            "July", "August", "September", "October", "November", "December",
        ]
        #expect(try (1...12).map { try name($0, in: "en") } == expected)
    }

    @Test func malayNamesAreOurOwn() throws {
        let expected = [
            "Januari", "Februari", "Mac", "April", "Mei", "Jun",
            "Julai", "Ogos", "September", "Oktober", "November", "Disember",
        ]
        #expect(try (1...12).map { try name($0, in: "ms") } == expected)
    }

    /// GEN-2: a phone set to a language Visi does not have gets English.
    @Test func otherLanguagesFallBackToEnglish() {
        let chosen = Bundle.preferredLocalizations(from: Bundle.main.localizations, forPreferences: ["fr-FR"])
        #expect(chosen == ["en"])
    }

    @Test func viewModelShowsTheMonthFromTheUseCase() {
        let date = Date(timeIntervalSince1970: 1_773_100_800)  // 10 March 2026 UTC
        let useCase = GetCurrentMonthUseCase(clock: DeviceClock(currentDate: { date }, timeZone: { .gmt }))
        #expect(MonthViewModel(getCurrentMonth: useCase).month == CalendarMonth(year: 2026, month: 3))
    }
}
