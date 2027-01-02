import Foundation
import VisiDomain

/// The phone's own clock, read in the Gregorian calendar whatever calendar the phone is set to. The time zone is
/// read on every call, past Foundation's cache, so a change of zone is followed. `currentDate` and `timeZone` are
/// passed in by tests.
nonisolated struct DeviceClock: VisiDomain.Clock {
    private let currentDate: @Sendable () -> Date
    private let timeZone: @Sendable () -> TimeZone

    init(
        currentDate: @escaping @Sendable () -> Date = { Date() },
        timeZone: @escaping @Sendable () -> TimeZone = {
            // Foundation keeps the zone it read first until it is told to look again.
            NSTimeZone.resetSystemTimeZone()
            return .current
        }
    ) {
        self.currentDate = currentDate
        self.timeZone = timeZone
    }

    func now() -> Date {
        currentDate()
    }

    // The start of the next day is not always midnight: a clock change can skip it.
    func untilTomorrow() -> Duration {
        let now = currentDate()
        guard let day = calendar().dateInterval(of: .day, for: now) else {
            preconditionFailure("The Gregorian calendar gave no day")
        }
        return .seconds(day.end.timeIntervalSince(now))
    }

    private func calendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone()
        return calendar
    }

    func today() -> LocalDate {
        let calendar = calendar()
        let parts = calendar.dateComponents([.year, .month, .day], from: currentDate())
        guard let year = parts.year, let month = parts.month, let day = parts.day,
            let today = LocalDate(year: year, month: month, day: day)
        else { preconditionFailure("The Gregorian calendar gave no date") }
        return today
    }
}
