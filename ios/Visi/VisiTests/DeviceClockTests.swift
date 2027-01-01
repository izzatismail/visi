import Foundation
import Testing
import VisiDomain

@testable import Visi

struct DeviceClockTests {
    /// 2026-12-31 20:00 UTC, which is already January 2027 in Kuala Lumpur.
    private let newYearsEve = Date(timeIntervalSince1970: 1_798_747_200)

    private func clock(in zone: String) throws -> DeviceClock {
        let timeZone = try #require(TimeZone(identifier: zone))
        let now = newYearsEve
        return DeviceClock(currentDate: { now }, timeZone: { timeZone })
    }

    @Test func givesTheMomentAndDateOfNow() throws {
        let clock = try clock(in: "UTC")
        #expect(clock.now() == newYearsEve)
        #expect(clock.today() == LocalDate(year: 2026, month: 12, day: 31))
    }

    @Test func followsThePhonesTimeZone() throws {
        #expect(try clock(in: "Asia/Kuala_Lumpur").today() == LocalDate(year: 2027, month: 1, day: 1))
    }
}
