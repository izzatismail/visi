/// Today, for a note of the current month. Nil for another month: the user then picks the date (NOTE-4).
public struct DefaultNoteDateUseCase: Sendable {
    private let clock: any Clock

    public init(clock: any Clock) {
        self.clock = clock
    }

    public func callAsFunction(_ month: CalendarMonth) -> LocalDate? {
        let today = clock.today()
        return today.year == month.year && today.month == month.month ? today : nil
    }
}
