import Foundation

/// Adds a dated note to a month that has started (NOTE-1, NOTE-4, MON-6).
public struct AddNoteUseCase: Sendable {
    private let repository: any LibraryRepository
    private let emptyMonthLayouts: EmptyMonthLayouts
    private let clock: any Clock
    private let newID: @Sendable () -> String

    public init(
        repository: any LibraryRepository,
        emptyMonthLayouts: EmptyMonthLayouts,
        clock: any Clock,
        newID: @escaping @Sendable () -> String = { UUID().uuidString.lowercased() }
    ) {
        self.repository = repository
        self.emptyMonthLayouts = emptyMonthLayouts
        self.clock = clock
        self.newID = newID
    }

    public func callAsFunction(_ month: CalendarMonth, date: LocalDate, text: String) async -> EditResult {
        let stored = TextRules.storedNote(text)
        if let refusal = noteRefusal(month: month, date: date, stored: stored, today: clock.today()) {
            return .refused(refusal)
        }
        let note = Note(id: newID(), date: date, text: stored, created: clock.now())
        return await repository.editMonth(month, emptyMonthLayouts) { entry in
            var entry = entry
            entry.notes.append(note)
            return .to(entry)
        }
    }
}
