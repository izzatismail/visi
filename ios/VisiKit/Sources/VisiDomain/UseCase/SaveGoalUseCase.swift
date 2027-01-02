/// Sets or edits the month's goal and category, together (MON-14). A result already set stays. Any month may have a
/// goal, also one not started (MON-6).
public struct SaveGoalUseCase: Sendable {
    private let repository: any LibraryRepository
    private let emptyMonthLayouts: EmptyMonthLayouts

    public init(repository: any LibraryRepository, emptyMonthLayouts: EmptyMonthLayouts) {
        self.repository = repository
        self.emptyMonthLayouts = emptyMonthLayouts
    }

    public func callAsFunction(_ month: CalendarMonth, text: String, category: Category?) async -> EditResult {
        let stored = TextRules.storedLine(text)
        if TextRules.isBlank(stored) { return .refused(.blank) }
        if !TextRules.fits(stored, limit: TextRules.goalLimit) { return .refused(.tooLong) }
        return await repository.editMonth(month, emptyMonthLayouts) { entry in
            var entry = entry
            entry.goal = Goal(text: stored, category: category, result: entry.goal?.result)
            return .to(entry)
        }
    }
}
