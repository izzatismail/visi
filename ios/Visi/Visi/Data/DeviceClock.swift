import Foundation
import VisiDomain

/// The phone's own clock, read in the Gregorian calendar whatever calendar the phone is set to. The time zone is
/// read on every call, so a change of zone is followed. `currentDate` and `timeZone` are passed in by tests.
nonisolated struct DeviceClock: VisiDomain.Clock {
    private let currentDate: @Sendable () -> Date
    private let timeZone: @Sendable () -> TimeZone

    init(
        currentDate: @escaping @Sendable () -> Date = { Date() },
        timeZone: @escaping @Sendable () -> TimeZone = { .current }
    ) {
        self.currentDate = currentDate
        self.timeZone = timeZone
    }

    func now() -> Date {
        currentDate()
    }

    func today() -> LocalDate {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone()
        let parts = calendar.dateComponents([.year, .month, .day], from: currentDate())
        guard let year = parts.year, let month = parts.month, let day = parts.day,
            let today = LocalDate(year: year, month: month, day: day)
        else { preconditionFailure("The Gregorian calendar gave no date") }
        return today
    }
}
