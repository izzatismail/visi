/// Sets the result, or clears it with nil, once the month has started (MON-6) and only beside a goal (MON-7).
public struct SetResultUseCase: Sendable {
    private let repository: any LibraryRepository
    private let emptyMonthLayouts: EmptyMonthLayouts
    private let clock: any Clock

    public init(repository: any LibraryRepository, emptyMonthLayouts: EmptyMonthLayouts, clock: any Clock) {
        self.repository = repository
        self.emptyMonthLayouts = emptyMonthLayouts
        self.clock = clock
    }

    public func callAsFunction(_ month: CalendarMonth, result: GoalResult?) async -> EditResult {
        guard month.hasStarted(by: clock.today()) else { return .refused(.notStarted) }
        return await repository.editMonth(month, emptyMonthLayouts) { entry in
            var entry = entry
            if entry.goal != nil {
                entry.goal?.result = result
            } else if result != nil {
                return .refuse(.noGoal)
            }
            return .to(entry)
        }
    }
}
