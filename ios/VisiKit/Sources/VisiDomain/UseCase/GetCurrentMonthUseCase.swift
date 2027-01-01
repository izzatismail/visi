/// The month the phone is in now.
public struct GetCurrentMonthUseCase: Sendable {
    private let clock: any Clock

    public init(clock: any Clock) {
        self.clock = clock
    }

    public func callAsFunction() -> CalendarMonth {
        let today = clock.today()
        return CalendarMonth(year: today.year, month: today.month)
    }
}
