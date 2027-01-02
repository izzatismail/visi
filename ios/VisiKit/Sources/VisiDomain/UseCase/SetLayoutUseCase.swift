/// Chooses how a month is shown (PHO-7). On a month with nothing in it, see `EmptyMonthLayouts`.
public struct SetLayoutUseCase: Sendable {
    private let repository: any LibraryRepository
    private let emptyMonthLayouts: EmptyMonthLayouts

    public init(repository: any LibraryRepository, emptyMonthLayouts: EmptyMonthLayouts) {
        self.repository = repository
        self.emptyMonthLayouts = emptyMonthLayouts
    }

    public func callAsFunction(_ month: CalendarMonth, layout: Layout) async -> EditResult {
        await repository.editMonth(month, emptyMonthLayouts) { entry in
            var entry = entry
            entry.layout = layout
            return .to(entry)
        }
    }
}
