/// Removes the goal with its category and result, and keeps notes and photos (MON-9). The screen asks first.
public struct DeleteGoalUseCase: Sendable {
    private let repository: any LibraryRepository
    private let emptyMonthLayouts: EmptyMonthLayouts

    public init(repository: any LibraryRepository, emptyMonthLayouts: EmptyMonthLayouts) {
        self.repository = repository
        self.emptyMonthLayouts = emptyMonthLayouts
    }

    public func callAsFunction(_ month: CalendarMonth) async -> EditResult {
        await repository.editMonth(month, emptyMonthLayouts) { entry in
            var entry = entry
            entry.goal = nil
            return .to(entry)
        }
    }
}
