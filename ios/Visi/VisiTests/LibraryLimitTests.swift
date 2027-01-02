import Foundation
import Testing
import VisiDomain

@testable import Visi

/// Large documents (plan, P1). A restore and then an edit, also after a restart. Running out of memory cannot be
/// caught here: the system ends the app, and this simulator sets no memory limit, so a real phone near the limit is
/// not covered. Save times are measured separately, in a release build (DEVELOPMENT.md).
@Suite(.serialized, .timeLimit(.minutes(5)))
nonisolated struct LibraryLimitTests {
    // 20 years, every month with a goal, 9 photos and full picks.
    private func library(notesAMonth: Int) -> Library {
        let text = String(repeating: "\u{1F3C3}", count: 500)
        let months = (0..<240).map { index in
            let month = CalendarMonth(year: 2026 + index / 12, month: index % 12 + 1)
            let photos = (0..<9).map { number in
                let hash = String(index * 9 + number, radix: 16)
                return Photo(
                    id: "p\(index)-\(number)", file: String(repeating: "0", count: 64 - hash.count) + hash,
                    width: 2048, height: 1536, crop: Crop(x: 0.5, y: 0.5, zoom: 1))
            }
            let ids = photos.map(\.id)
            return MonthEntry(
                month: month,
                goal: Goal(text: "Sample goal", category: nil, result: nil),
                layout: .grid3,
                photos: photos,
                picks: Picks(single: ids[0], grid2: Array(ids.prefix(4)), grid3: Array(ids.prefix(8))),
                notes: (0..<notesAMonth).map { number in
                    Note(
                        id: "n\(index)-\(number)",
                        date: LocalDate(year: month.year, month: month.month, day: number % 28 + 1)!,
                        text: text,
                        created: FixedClock().now())
                }
            )
        }
        let reminders = ReminderSettings(
            midMonth: true, monthEnd: true, firstNudge: true, time: LocalTime(hour: 20, minute: 0)!)
        return Library(firstYear: 2026, settings: Settings(reminders: reminders, widgetHidden: false), months: months)
    }

    private func store(_ folder: TestFolder) -> LibraryStore {
        LibraryStore(directory: folder.directory, clock: FixedClock(), setupDone: { false })
    }

    private func toggle(_ store: LibraryStore) async throws -> Bool {
        let result = try await store.edit { library in
            var library = library
            library.settings.widgetHidden.toggle()
            return library
        }
        if case .saved = result { return true }
        return false
    }

    /// The expected document, the worst case (a full note a day for 20 years) and one near the 32 MB limit.
    @Test(arguments: [(4, 500_000), (30, 14_000_000), (62, 30_000_000)])
    func aLargeDocumentIsRestoredAndEdited(notesAMonth: Int, atLeast: Int) async throws {
        let folder = try TestFolder()
        let written = try LibraryJson.write(library(notesAMonth: notesAMonth))
        #expect((atLeast...StrictJson.maxBytes).contains(written.count))
        // As an import reads it.
        guard case .loaded(let restored) = LibraryJson.read(written) else {
            Issue.record("The document was not read")
            return
        }
        let first = store(folder)
        _ = try await first.load()
        let replaced = try await first.exclusively { await $0.replace(restored) }
        #expect(replaced == .saved(restored))
        let editedAfterRestore = try await toggle(first)
        #expect(editedAfterRestore)
        let next = store(folder)
        let state = try await next.load()
        guard case .loaded(let loaded) = state else {
            Issue.record("The document was not loaded after a restart")
            return
        }
        #expect(loaded.months.count == 240)
        let editedAfterRestart = try await toggle(next)
        #expect(editedAfterRestart)
    }
}
