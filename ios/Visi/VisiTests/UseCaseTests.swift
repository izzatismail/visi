import Foundation
import Testing
import VisiDomain

@testable import Visi

/// A clock the test moves.
private nonisolated struct SetClock: VisiDomain.Clock {
    let date = Box(LocalDate(year: 2026, month: 3, day: 12)!)
    let moment = Box(Date(timeIntervalSince1970: 1_773_316_800))

    func now() -> Date { moment.value }

    func today() -> LocalDate { date.value }

    func untilTomorrow() -> Duration { .seconds(12 * 60 * 60) }
}

/// A new app is a new start: the same files, and nothing in memory.
private nonisolated struct App {
    let store: LibraryStore
    let observeToday: ObserveTodayUseCase
    let observeMonth: ObserveMonthUseCase
    let saveGoal: SaveGoalUseCase
    let deleteGoal: DeleteGoalUseCase
    let setResult: SetResultUseCase
    let addNote: AddNoteUseCase
    let editNote: EditNoteUseCase
    let deleteNote: DeleteNoteUseCase
    let setLayout: SetLayoutUseCase
    let setPicks: SetPicksUseCase
    let layouts: EmptyMonthLayouts
    let lowerFirstYear: LowerFirstYearUseCase

    init(_ folder: TestFolder, _ clock: SetClock) {
        let store = LibraryStore(directory: folder.directory, clock: clock, setupDone: { false })
        let layouts = EmptyMonthLayouts()
        let ids = Box(0)
        self.store = store
        self.layouts = layouts
        observeToday = ObserveTodayUseCase(clock: clock)
        observeMonth = ObserveMonthUseCase(repository: store, observeToday: observeToday, emptyMonthLayouts: layouts)
        saveGoal = SaveGoalUseCase(repository: store, emptyMonthLayouts: layouts)
        deleteGoal = DeleteGoalUseCase(repository: store, emptyMonthLayouts: layouts)
        setResult = SetResultUseCase(repository: store, emptyMonthLayouts: layouts, clock: clock)
        addNote = AddNoteUseCase(repository: store, emptyMonthLayouts: layouts, clock: clock) {
            var number = 0
            ids.update {
                $0 += 1
                number = $0
            }
            return "note-\(number)"
        }
        editNote = EditNoteUseCase(repository: store, emptyMonthLayouts: layouts, clock: clock)
        deleteNote = DeleteNoteUseCase(repository: store, emptyMonthLayouts: layouts, clock: clock)
        setLayout = SetLayoutUseCase(repository: store, emptyMonthLayouts: layouts)
        setPicks = SetPicksUseCase(repository: store, emptyMonthLayouts: layouts)
        lowerFirstYear = LowerFirstYearUseCase(repository: store, clock: clock)
    }

    func library() async throws -> Library {
        let state = try await store.load()
        guard case .loaded(let library) = state else {
            Issue.record("Not loaded: \(state)")
            throw CancellationError()
        }
        return library
    }

    func entry(_ month: CalendarMonth) async throws -> MonthEntry? {
        try await library().months.first { $0.month == month }
    }

    /// The first state observed now.
    func state(_ month: CalendarMonth) async -> MonthState? {
        var states = observeMonth(month).makeAsyncIterator()
        return await states.next()
    }

    func shown(_ month: CalendarMonth) async throws -> (entry: MonthEntry, hasStarted: Bool, firstYear: Int) {
        _ = try await store.load()
        let state = await state(month)
        guard case .loaded(let entry, let hasStarted, let firstYear) = state else {
            Issue.record("Not shown: \(String(describing: state))")
            throw CancellationError()
        }
        return (entry, hasStarted, firstYear)
    }
}

private nonisolated let march = CalendarMonth(year: 2026, month: 3)
private nonisolated let april = CalendarMonth(year: 2026, month: 4)

private nonisolated func day(_ year: Int, _ month: Int, _ day: Int) -> LocalDate {
    LocalDate(year: year, month: month, day: day)!
}

private nonisolated func photos(_ count: Int) -> [Photo] {
    (1...count).map { number in
        Photo(
            id: "p\(number)", file: String(repeating: String(number), count: 64), width: 10, height: 10,
            crop: Crop(x: 0.5, y: 0.5, zoom: 1))
    }
}

/// The store, with something that happens between a commit and the caller hearing of it.
private nonisolated struct AfterCommit: LibraryRepository {
    let store: LibraryStore
    let then: @Sendable () async -> Void

    var state: any LiveValue<LibraryState?> { store.state }

    func load() async throws -> LibraryState { try await store.load() }

    func edit(_ change: @Sendable (Library) throws -> Library) async throws -> SaveResult {
        let result = try await store.edit(change)
        await then()
        return result
    }
}

/// The use cases over the real store. The same cases as Android's `UseCaseCases`.
@Suite(.timeLimit(.minutes(2)))
nonisolated struct UseCaseTests {
    private let folder: TestFolder
    private let clock = SetClock()

    init() throws {
        folder = try TestFolder()
    }

    private func app() -> App {
        App(folder, clock)
    }

    private var today: LocalDate { clock.today() }

    private func withPhotos(_ app: App, _ month: CalendarMonth, _ count: Int) async throws {
        _ = try await app.store.edit { library in
            var library = library
            library.months = [
                MonthEntry(
                    month: month, goal: nil, layout: .single, photos: photos(count),
                    picks: Picks(single: nil, grid2: [], grid3: []), notes: [])
            ]
            return library
        }
    }

    @Test func aGoalIsCleanedAndKeptWithItsCategory() async throws {
        let app = app()
        // A decomposed "é", a tab, a line break and spaces at both ends.
        #expect(await app.saveGoal(march, text: "  Cafe\u{301}\tand\r\nrun  ", category: .health) == .saved)
        let goal = try await app.entry(march)?.goal
        #expect(goal == Goal(text: "Caf\u{E9} and run", category: .health, result: nil))
        #expect(goal?.text.unicodeScalars.contains("\u{E9}") == true)
        let longest = String(repeating: "a", count: 80)
        #expect(await app.saveGoal(march, text: longest, category: nil) == .saved)
        #expect(try await app.entry(march)?.goal == Goal(text: longest, category: nil, result: nil))
    }

    @Test func aBlankOrTooLongGoalIsRefused() async throws {
        let app = app()
        _ = await app.saveGoal(march, text: "Run", category: nil)
        let before = try await app.library()
        #expect(await app.saveGoal(march, text: " \n\u{3000} ", category: nil) == .refused(.blank))
        #expect(
            await app.saveGoal(march, text: String(repeating: "a", count: 81), category: nil) == .refused(.tooLong))
        #expect(try await app.library() == before)
    }

    @Test func editingAGoalKeepsItsResultAndDeletingItKeepsNotesAndPhotos() async throws {
        let app = app()
        try await withPhotos(app, march, 1)
        _ = await app.saveGoal(march, text: "Run", category: .health)
        _ = await app.addNote(march, date: today, text: "Ran")
        #expect(await app.setResult(march, result: .partly) == .saved)
        _ = await app.saveGoal(march, text: "Swim", category: nil)
        #expect(try await app.entry(march)?.goal == Goal(text: "Swim", category: nil, result: .partly))

        #expect(await app.deleteGoal(march) == .saved)
        let entry = try #require(try await app.entry(march))
        #expect(entry.goal == nil)
        #expect(entry.photos.count == 1)
        #expect(entry.notes.map(\.text) == ["Ran"])
    }

    @Test func aResultNeedsAGoalAndCanBeCleared() async throws {
        let app = app()
        #expect(await app.setResult(march, result: .achieved) == .refused(.noGoal))
        #expect(await app.setResult(march, result: nil) == .saved)
        _ = await app.saveGoal(march, text: "Run", category: nil)
        _ = await app.setResult(march, result: .notYet)
        #expect(try await app.entry(march)?.goal?.result == .notYet)
        #expect(await app.setResult(march, result: nil) == .saved)
        #expect(try await app.entry(march)?.goal?.result == nil)
    }

    @Test func aMonthNotStartedTakesAGoalPhotosAndLayoutButNoNoteOrResult() async throws {
        let app = app()
        #expect(try await app.shown(april).hasStarted == false)
        try await withPhotos(app, april, 1)
        #expect(await app.saveGoal(april, text: "Run", category: nil) == .saved)
        #expect(await app.setLayout(april, layout: .grid2) == .saved)
        #expect(await app.setPicks(april, layout: .grid2, photoIDs: ["p1"]) == .saved)
        let notStarted = EditResult.refused(.notStarted)
        let first = day(2026, 4, 1)
        #expect(await app.setResult(april, result: .achieved) == notStarted)
        #expect(await app.setResult(april, result: nil) == notStarted)
        #expect(await app.addNote(april, date: first, text: "Ran") == notStarted)
        #expect(await app.editNote(april, id: "note-1", date: first, text: "Ran") == notStarted)
        #expect(await app.deleteNote(april, id: "note-1") == notStarted)

        // From the first day of the month.
        clock.date.value = first
        #expect(await app.setResult(april, result: .achieved) == .saved)
        #expect(await app.addNote(april, date: today, text: "Ran") == .saved)
    }

    @Test func startedIsJudgedByYearBeforeMonth() async throws {
        let app = app()
        _ = try await app.library()
        clock.date.value = day(2027, 1, 1)
        let december = CalendarMonth(year: 2026, month: 12)
        #expect(await app.addNote(december, date: day(2026, 12, 31), text: "Ran") == .saved)
        let january = CalendarMonth(year: 2028, month: 1)
        #expect(await app.addNote(january, date: day(2028, 1, 1), text: "Ran") == .refused(.notStarted))
    }

    @Test func aNoteIsCleanedDatedInItsMonthAndKeepsWhenItWasWritten() async throws {
        let app = app()
        #expect(await app.addNote(march, date: day(2026, 3, 1), text: " one\r\ntwo\t ") == .saved)
        let note = try #require(try await app.entry(march)?.notes.first)
        #expect(note.text == "one\ntwo")
        #expect(note.created == clock.now())

        clock.moment.value += 60
        #expect(await app.editNote(march, id: note.id, date: day(2026, 3, 2), text: "three") == .saved)
        var expected = note
        expected.date = day(2026, 3, 2)
        expected.text = "three"
        #expect(try await app.entry(march)?.notes == [expected])

        let before = try await app.library()
        let outside = EditResult.refused(.dateOutsideMonth)
        #expect(await app.addNote(march, date: day(2026, 2, 28), text: "x") == outside)
        #expect(await app.editNote(march, id: note.id, date: day(2025, 3, 2), text: "x") == outside)
        #expect(await app.addNote(march, date: today, text: " \n ") == .refused(.blank))
        #expect(await app.editNote(march, id: note.id, date: today, text: "") == .refused(.blank))
        #expect(
            await app.addNote(march, date: today, text: String(repeating: "a", count: 501)) == .refused(.tooLong))
        #expect(await app.editNote(march, id: "gone", date: today, text: "x") == .refused(.notFound))
        #expect(try await app.library() == before)

        // 500 characters, each CR LF being one.
        let longest = String(repeating: "a\r\n", count: 249) + "ab"
        #expect(await app.addNote(march, date: today, text: longest) == .saved)
    }

    @Test func aNewNoteHasALowerCaseUUID() async throws {
        let app = app()
        let addNote = AddNoteUseCase(
            repository: app.store, emptyMonthLayouts: EmptyMonthLayouts(), clock: clock)
        #expect(await addNote(march, date: today, text: "Ran") == .saved)
        let id = try #require(try await app.entry(march)?.notes.first?.id)
        #expect(UUID(uuidString: id) != nil)
        #expect(id == id.lowercased())
    }

    @Test func notesAreShownNewestFirst() async throws {
        let app = app()
        _ = await app.addNote(march, date: day(2026, 3, 5), text: "fifth")
        _ = await app.addNote(march, date: day(2026, 3, 9), text: "ninth, first written")
        _ = await app.addNote(march, date: day(2026, 3, 9), text: "ninth, same second")
        clock.moment.value += 1
        _ = await app.addNote(march, date: day(2026, 3, 9), text: "ninth, later")
        _ = await app.addNote(march, date: day(2026, 3, 1), text: "first")
        #expect(
            try await app.shown(march).entry.notes.map(\.text) == [
                "ninth, later", "ninth, same second", "ninth, first written", "fifth", "first",
            ])
    }

    @Test func aNoteDateDefaultsToTodayOnlyInTheCurrentMonth() {
        let defaultNoteDate = DefaultNoteDateUseCase(clock: clock)
        #expect(defaultNoteDate(march) == today)
        #expect(defaultNoteDate(CalendarMonth(year: 2026, month: 2)) == nil)
        #expect(defaultNoteDate(CalendarMonth(year: 2025, month: 3)) == nil)
    }

    @Test func aMonthLeftWithNothingIsNotStored() async throws {
        let app = app()
        _ = await app.saveGoal(march, text: "Run", category: nil)
        _ = await app.addNote(march, date: today, text: "Ran")
        let id = try #require(try await app.entry(march)?.notes.first?.id)
        _ = await app.deleteGoal(march)
        #expect(await app.deleteNote(march, id: id) == .saved)
        #expect(try await app.library().months.isEmpty)
        // Already gone.
        #expect(await app.deleteNote(march, id: id) == .saved)
        #expect(await app.deleteGoal(march) == .saved)
        #expect(try await app.library().months.isEmpty)
    }

    @Test func monthsStayOldestFirst() async throws {
        let app = app()
        let later = CalendarMonth(year: 2027, month: 1)
        for month in [later, march, april, CalendarMonth(year: 2026, month: 12)] {
            #expect(await app.saveGoal(month, text: "Run", category: nil) == .saved)
        }
        _ = await app.saveGoal(april, text: "Swim", category: nil)
        #expect(
            try await app.library().months.map(\.month) == [
                march, april, CalendarMonth(year: 2026, month: 12), later,
            ])
    }

    @Test func aLayoutOnAnEmptyMonthLastsUntilARestart() async throws {
        let app = app()
        #expect(await app.setLayout(march, layout: .grid3) == .saved)
        #expect(try await app.shown(march).entry.layout == .grid3)
        #expect(try await app.library().months.isEmpty)
        #expect(!String(decoding: try folder.bytes(), as: UTF8.self).contains("grid3"))
        #expect(try await self.app().shown(march).entry.layout == .single)
    }

    @Test func theChosenLayoutIsStoredWithTheMonthsFirstGoalOrNote() async throws {
        let app = app()
        let february = CalendarMonth(year: 2026, month: 2)
        _ = await app.setLayout(march, layout: .grid2)
        _ = await app.setLayout(february, layout: .grid3)
        _ = await app.saveGoal(march, text: "Run", category: nil)
        _ = await app.addNote(february, date: day(2026, 2, 1), text: "Ran")
        let restarted = self.app()
        #expect(try await restarted.entry(march)?.layout == .grid2)
        #expect(try await restarted.entry(february)?.layout == .grid3)
    }

    @Test func aMonthThatEmptiesKeepsItsLayoutUntilARestart() async throws {
        let app = app()
        _ = await app.saveGoal(march, text: "Run", category: nil)
        _ = await app.setLayout(march, layout: .grid2)
        _ = await app.deleteGoal(march)
        #expect(try await app.shown(march).entry.layout == .grid2)
        // The single layout chosen afterwards is not overridden by the one remembered before.
        _ = await app.setLayout(march, layout: .single)
        _ = await app.saveGoal(march, text: "Swim", category: nil)
        #expect(try await app.entry(march)?.layout == .single)
    }

    // The delete runs once the save has committed and before the save has returned to its caller.
    @Test func aGoalDeletedRightAfterASaveStillLeavesTheLayout() async throws {
        let app = app()
        _ = await app.setLayout(march, layout: .grid2)
        let repository = AfterCommit(store: app.store) {
            #expect(await app.deleteGoal(march) == .saved)
        }
        let saveGoal = SaveGoalUseCase(repository: repository, emptyMonthLayouts: app.layouts)
        #expect(await saveGoal(march, text: "Run", category: nil) == .saved)
        #expect(try await app.entry(march) == nil)
        #expect(try await app.shown(march).entry.layout == .grid2)
    }

    // Swift calls the two forms of "é" equal; the document does not.
    @Test func aGoalSavedAgainInItsComposedFormIsWritten() async throws {
        let app = app()
        _ = try await app.store.edit { library in
            var library = library
            library.months = [
                MonthEntry(
                    month: march, goal: Goal(text: "Cafe\u{301}", category: nil, result: nil), layout: .single,
                    photos: [], picks: Picks(single: nil, grid2: [], grid3: []), notes: [])
            ]
            return library
        }
        #expect(await app.saveGoal(march, text: "Cafe\u{301}", category: nil) == .saved)
        let written = try folder.bytes()
        #expect(written.range(of: Data("Caf\u{E9}".utf8)) != nil)
        #expect(written.range(of: Data("Cafe\u{301}".utf8)) == nil)
        let text = try await app.entry(march)?.goal?.text
        #expect(text?.unicodeScalars.count == 4)
    }

    @Test func aNoteSavedAgainInItsComposedFormIsWritten() async throws {
        let app = app()
        _ = try await app.store.edit { library in
            var library = library
            library.months = [
                MonthEntry(
                    month: march, goal: nil, layout: .single, photos: [],
                    picks: Picks(single: nil, grid2: [], grid3: []),
                    notes: [
                        Note(id: "n1", date: day(2026, 3, 1), text: "Cafe\u{301}", created: clock.now())
                    ])
            ]
            return library
        }
        #expect(await app.editNote(march, id: "n1", date: day(2026, 3, 1), text: "Cafe\u{301}") == .saved)
        let written = try folder.bytes()
        #expect(written.range(of: Data("Caf\u{E9}".utf8)) != nil)
        #expect(written.range(of: Data("Cafe\u{301}".utf8)) == nil)
    }

    // The Kelvin sign is equal to "K" for Swift, and is no letter an ID may hold.
    @Test func anIDThatOnlyLooksTheSameIsNotTakenForNoChange() async throws {
        let app = app()
        _ = try await app.store.edit { library in
            var library = library
            library.months = [
                MonthEntry(
                    month: march, goal: nil, layout: .single, photos: [],
                    picks: Picks(single: nil, grid2: [], grid3: []),
                    notes: [Note(id: "K", date: day(2026, 3, 1), text: "Ran", created: clock.now())])
            ]
            return library
        }
        let result = try await app.store.edit { library in
            var library = library
            library.months[0].notes[0].id = "\u{212A}"
            return library
        }
        #expect(result == .refused(.fields))
    }

    @Test func picksAreThisMonthsPhotosUpToWhatTheLayoutHolds() async throws {
        let app = app()
        try await withPhotos(app, march, 9)
        let four = ["p4", "p3", "p2", "p1"]
        #expect(await app.setPicks(march, layout: .single, photoIDs: ["p2"]) == .saved)
        #expect(await app.setPicks(march, layout: .grid2, photoIDs: four) == .saved)
        #expect(await app.setPicks(march, layout: .grid3, photoIDs: (2...9).map { "p\($0)" }) == .saved)
        let picks = try #require(try await app.entry(march)?.picks)
        #expect(picks.single == "p2")
        #expect(picks.grid2 == four)
        #expect(picks.grid3.count == 8)

        let before = try await app.library()
        let breaks = EditResult.refused(.breaksRule)
        #expect(await app.setPicks(march, layout: .single, photoIDs: ["p1", "p2"]) == breaks)
        #expect(await app.setPicks(march, layout: .grid2, photoIDs: four + ["p5"]) == breaks)
        #expect(await app.setPicks(march, layout: .grid2, photoIDs: ["p1", "p1"]) == breaks)
        #expect(await app.setPicks(march, layout: .grid2, photoIDs: ["other"]) == breaks)
        #expect(await app.setPicks(april, layout: .single, photoIDs: ["p1"]) == breaks)
        #expect(try await app.library() == before)

        #expect(await app.setPicks(march, layout: .single, photoIDs: []) == .saved)
        #expect(try await app.entry(march)?.picks.single == nil)
    }

    @Test func aTenthPhotoIsRefused() async throws {
        let app = app()
        _ = try await app.library()
        try await withPhotos(app, march, 9)
        let before = try await app.library()
        _ = try await app.store.edit { library in
            var library = library
            var tenth = library.months[0].photos[0]
            tenth.id = "p10"
            library.months[0].photos.append(tenth)
            return library
        }
        #expect(try await app.library() == before)
    }

    @Test func aMonthBeforeTheFirstYearIsRefused() async throws {
        let app = app()
        let before = try await app.library()
        let earlier = CalendarMonth(year: 2025, month: 12)
        #expect(await app.saveGoal(earlier, text: "Run", category: nil) == .refused(.breaksRule))
        #expect(try await app.library() == before)
    }

    @Test func rapidChangesToOneMonthAreAllKept() async throws {
        let app = app()
        _ = try await app.library()
        let date = today
        let results = await withTaskGroup(of: EditResult.self) { group in
            group.addTask { await app.saveGoal(march, text: "Run", category: nil) }
            group.addTask { await app.setLayout(march, layout: .grid2) }
            for number in 1...10 {
                group.addTask { await app.addNote(march, date: date, text: "Note \(number)") }
            }
            return await group.reduce(into: []) { $0.append($1) }
        }
        #expect(results == Array(repeating: .saved, count: 12))
        let entry = try #require(try await app.entry(march))
        #expect(entry.goal?.text == "Run")
        #expect(entry.layout == .grid2)
        #expect(entry.notes.count == 10)
    }

    @Test func aDocumentThatCannotBeReadShowsAsNotLoadedAndTakesNoChange() async throws {
        let app = app()
        #expect(await app.state(march) == .loading)
        try folder.put("{", at: folder.file)
        _ = try await app.store.load()
        #expect(await app.state(march) == .couldNotLoad)
        #expect(await app.saveGoal(march, text: "Run", category: nil) == .failed)
        #expect(await app.setLayout(march, layout: .grid2) == .failed)
        clock.date.value = day(2020, 1, 1)
        await app.lowerFirstYear()
        #expect(try folder.bytes() == Data("{".utf8))
    }

    @Test func anObservedMonthFollowsSavesAndTheDate() async throws {
        let app = app()
        _ = try await app.library()
        var states = app.observeMonth(april).makeAsyncIterator()
        guard case .loaded(_, false, _) = await states.next() else {
            Issue.record("April had started")
            return
        }
        _ = await app.saveGoal(april, text: "Run", category: nil)
        guard case .loaded(let entry, _, 2026) = await states.next() else {
            Issue.record("The save was not shown")
            return
        }
        #expect(entry.goal?.text == "Run")
        clock.date.value = day(2026, 4, 1)
        let following = Task { await app.observeToday.follow() }
        guard case .loaded(_, true, _) = await states.next() else {
            Issue.record("April had not started")
            return
        }
        following.cancel()
        await following.value
    }

    // The user's decision of 2027-01-02: a clock that was ahead at the first start.
    @Test func aFirstYearAheadOfThePhoneIsLowered() async throws {
        clock.date.value = day(2030, 1, 1)
        #expect(try await app().library().firstYear == 2030)
        clock.date.value = day(2026, 3, 12)
        let app = app()
        #expect(await app.saveGoal(march, text: "Run", category: nil) == .refused(.breaksRule))
        await app.lowerFirstYear()
        #expect(try await app.library().firstYear == 2026)
        #expect(await app.saveGoal(march, text: "Run", category: nil) == .saved)
    }

    @Test func theFirstYearIsNeverRaised() async throws {
        let app = app()
        #expect(try await app.library().firstYear == 2026)
        clock.date.value = day(2031, 1, 1)
        await app.lowerFirstYear()
        #expect(try await app.library().firstYear == 2026)
    }

    // A phone that has lost its clock.
    @Test func aPhoneYearBefore2000LowersNothing() async throws {
        let app = app()
        _ = try await app.library()
        let before = try folder.bytes()
        for year in [1970, 1999] {
            clock.date.value = day(year, 12, 31)
            await app.lowerFirstYear()
            #expect(try folder.bytes() == before)
        }
        clock.date.value = day(2000, 1, 1)
        await app.lowerFirstYear()
        #expect(try await app.library().firstYear == 2000)
    }

    @Test func loweringTheFirstYearKeepsEverySavedMonth() async throws {
        let app = app()
        _ = try await app.library()
        _ = try await app.store.edit { library in
            var library = library
            library.firstYear = 2100
            return library
        }
        _ = await app.saveGoal(CalendarMonth(year: 2250, month: 1), text: "Far", category: nil)
        let before = try await app.library().months
        await app.lowerFirstYear()
        let library = try await app.library()
        // 2250 must stay within 200 years of the first year.
        #expect(library.firstYear == 2050)
        #expect(library.months == before)
    }

    @Test func noResultHoldsTheUsersWords() async throws {
        let app = app()
        let secret = "secret words"
        let results = [
            await app.saveGoal(march, text: secret + String(repeating: "a", count: 80), category: nil),
            await app.addNote(april, date: today, text: secret),
            await app.editNote(march, id: "gone", date: today, text: secret),
            await app.saveGoal(CalendarMonth(year: 2020, month: 1), text: secret, category: nil),
        ]
        #expect(!results.contains(.saved))
        #expect(!String(describing: results).contains("secret"))
        _ = await app.saveGoal(march, text: secret, category: nil)
        _ = await app.addNote(march, date: today, text: secret)
        let shown = await app.state(march)
        #expect(!String(reflecting: shown).contains("secret"))
        #expect(!String(reflecting: app.store.state.value).contains("secret"))
    }
}

/// The app's own wiring: its opening and each return lower a first year that lies after the phone's year.
@Suite(.timeLimit(.minutes(1)))
struct AppContainerTests {
    private func firstYear(_ container: AppContainer, becomes year: Int) async {
        for await state in container.library.state.values {
            if case .loaded(let library) = state, library.firstYear == year { return }
        }
    }

    private func setFirstYear(_ container: AppContainer, _ year: Int) async throws {
        _ = try await container.library.edit { library in
            var library = library
            library.firstYear = year
            return library
        }
    }

    @Test func theOpeningAndAReturnTakeTheDateAndLowerAFirstYearThatIsAhead() async throws {
        let folder = try TestFolder()
        let clock = SetClock()
        clock.date.value = day(2030, 1, 1)
        _ = try await AppContainer(directory: folder.directory, clock: clock).library.load()

        clock.date.value = day(2026, 3, 12)
        let container = AppContainer(directory: folder.directory, clock: clock)
        let open = Task { await container.whileVisible() }
        await firstYear(container, becomes: 2026)
        open.cancel()
        await open.value

        // Away: the date moves on, and the stored year is ahead again.
        try await setFirstYear(container, 2030)
        clock.date.value = day(2027, 1, 1)
        let returned = Task { await container.whileVisible() }
        await firstYear(container, becomes: 2027)
        #expect(container.observeToday().value == day(2027, 1, 1))
        returned.cancel()
        await returned.value
    }
}
