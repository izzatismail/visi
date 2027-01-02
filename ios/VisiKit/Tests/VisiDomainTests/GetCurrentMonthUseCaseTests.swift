import Foundation
import Testing
import VisiDomain

struct GetCurrentMonthUseCaseTests {
    private struct FixedClock: VisiDomain.Clock {
        let year: Int
        let month: Int
        let day: Int

        func now() -> Date { Date(timeIntervalSince1970: 0) }
        func today() -> LocalDate { LocalDate(year: year, month: month, day: day)! }
        func untilTomorrow() -> Duration { .seconds(24 * 60 * 60) }
    }

    @Test func givesTheMonthOfToday() {
        let useCase = GetCurrentMonthUseCase(clock: FixedClock(year: 2026, month: 3, day: 31))
        #expect(useCase() == CalendarMonth(year: 2026, month: 3))
    }

    @Test func aDayThatDoesNotExistIsRefused() {
        #expect(LocalDate(year: 2026, month: 2, day: 29) == nil)
        #expect(LocalDate(year: 2100, month: 2, day: 29) == nil)
        #expect(LocalDate(year: 2000, month: 2, day: 29) != nil)
        #expect(LocalDate(year: 2026, month: 4, day: 31) == nil)
        #expect(LocalDate(year: 2026, month: 13, day: 1) == nil)
        #expect(LocalTime(hour: 24, minute: 0) == nil)
        #expect(LocalTime(hour: 23, minute: 60) == nil)
    }
}

#if os(macOS)  // Exit tests do not run on iOS; `swift test` runs this one.
    struct CalendarMonthTests {
        @Test func rejectsAMonthOutsideTheYear() async {
            await #expect(processExitsWith: .failure) { _ = CalendarMonth(year: 2026, month: 0) }
            await #expect(processExitsWith: .failure) { _ = CalendarMonth(year: 2026, month: 13) }
        }
    }
#endif
