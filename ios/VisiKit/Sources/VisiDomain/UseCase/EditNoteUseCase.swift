/// Changes a note's date and text. It keeps its ID and the time it was written.
public struct EditNoteUseCase: Sendable {
    private let repository: any LibraryRepository
    private let emptyMonthLayouts: EmptyMonthLayouts
    private let clock: any Clock

    public init(repository: any LibraryRepository, emptyMonthLayouts: EmptyMonthLayouts, clock: any Clock) {
        self.repository = repository
        self.emptyMonthLayouts = emptyMonthLayouts
        self.clock = clock
    }

    public func callAsFunction(
        _ month: CalendarMonth,
        id: String,
        date: LocalDate,
        text: String
    ) async -> EditResult {
        let stored = TextRules.storedNote(text)
        if let refusal = noteRefusal(month: month, date: date, stored: stored, today: clock.today()) {
            return .refused(refusal)
        }
        return await repository.editMonth(month, emptyMonthLayouts) { entry in
            var entry = entry
            // Byte by byte, as the document checks compare IDs.
            guard let index = entry.notes.firstIndex(where: { $0.id.utf8.elementsEqual(id.utf8) }) else {
                return .refuse(.notFound)
            }
            entry.notes[index].date = date
            entry.notes[index].text = stored
            return .to(entry)
        }
    }
}
