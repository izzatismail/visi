import Foundation

/// The month the phone is in now, in the Gregorian calendar whatever calendar the phone is set to.
/// `now` and `timeZone` are passed in so tests can fix them.
public struct GetCurrentMonthUseCase: Sendable {
    private let now: @Sendable () -> Date
    private let timeZone: @Sendable () -> TimeZone

    public init(
        now: @escaping @Sendable () -> Date = { Date() },
        timeZone: @escaping @Sendable () -> TimeZone = { .current }
    ) {
        self.now = now
        self.timeZone = timeZone
    }

    public func callAsFunction() -> CalendarMonth {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone()
        let date = now()
        return CalendarMonth(
            year: calendar.component(.year, from: date),
            month: calendar.component(.month, from: date)
        )
    }
}
