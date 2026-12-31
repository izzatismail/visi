import Foundation
import Testing
import VisiDomain

struct GetCurrentMonthUseCaseTests {
    /// 2026-12-31 20:00 UTC, which is already January 2027 in Kuala Lumpur.
    private let newYearsEve = Date(timeIntervalSince1970: 1_798_747_200)

    private func month(in zone: String) throws -> CalendarMonth {
        let timeZone = try #require(TimeZone(identifier: zone))
        let now = newYearsEve
        return GetCurrentMonthUseCase(now: { now }, timeZone: { timeZone })()
    }

    @Test func givesTheYearAndMonthOfNow() throws {
        #expect(try month(in: "UTC") == CalendarMonth(year: 2026, month: 12))
    }

    @Test func followsThePhonesTimeZone() throws {
        #expect(try month(in: "Asia/Kuala_Lumpur") == CalendarMonth(year: 2027, month: 1))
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
