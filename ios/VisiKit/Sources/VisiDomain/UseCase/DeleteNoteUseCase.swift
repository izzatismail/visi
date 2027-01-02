/// Deletes a note; one already gone is not an error. The screen asks first (MON-9).
public struct DeleteNoteUseCase: Sendable {
    private let repository: any LibraryRepository
    private let emptyMonthLayouts: EmptyMonthLayouts
    private let clock: any Clock

    public init(repository: any LibraryRepository, emptyMonthLayouts: EmptyMonthLayouts, clock: any Clock) {
        self.repository = repository
        self.emptyMonthLayouts = emptyMonthLayouts
        self.clock = clock
    }

    public func callAsFunction(_ month: CalendarMonth, id: String) async -> EditResult {
        guard month.hasStarted(by: clock.today()) else { return .refused(.notStarted) }
        return await repository.editMonth(month, emptyMonthLayouts) { entry in
            var entry = entry
            entry.notes.removeAll { $0.id.utf8.elementsEqual(id.utf8) }
            return .to(entry)
        }
    }
}
