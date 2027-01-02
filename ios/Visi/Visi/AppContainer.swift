import Foundation
import VisiDomain

/// Wiring by hand (ADR-002): one container, created at start.
final class AppContainer {
    let library: LibraryStore

    let getCurrentMonth: GetCurrentMonthUseCase
    let observeToday: ObserveTodayUseCase
    let observeMonth: ObserveMonthUseCase
    let loadLibrary: LoadLibraryUseCase
    let saveGoal: SaveGoalUseCase
    let deleteGoal: DeleteGoalUseCase
    let setResult: SetResultUseCase
    let defaultNoteDate: DefaultNoteDateUseCase
    let addNote: AddNoteUseCase
    let editNote: EditNoteUseCase
    let deleteNote: DeleteNoteUseCase
    let setLayout: SetLayoutUseCase
    let setPicks: SetPicksUseCase
    private let lowerFirstYear: LowerFirstYearUseCase

    private var opening: Task<Void, Never>?

    /// `directory` and `clock` are passed in by tests.
    init(
        directory: URL = .applicationSupportDirectory.appending(path: "library", directoryHint: .isDirectory),
        clock: any VisiDomain.Clock = DeviceClock()
    ) {
        let library = LibraryStore(
            directory: directory,
            clock: clock,
            // Nothing can finish setup yet. The build task that adds setup (B09) has to answer this from its state,
            // or a document missing after setup would be replaced by an empty one.
            setupDone: { false },
            onSavedWithoutSync: { reportSavedWithoutSync() },
            holdAwake: { await BackgroundTime.hold() }
        )
        self.library = library
        let layouts = EmptyMonthLayouts()
        getCurrentMonth = GetCurrentMonthUseCase(clock: clock)
        observeToday = ObserveTodayUseCase(clock: clock)
        observeMonth = ObserveMonthUseCase(repository: library, observeToday: observeToday, emptyMonthLayouts: layouts)
        loadLibrary = LoadLibraryUseCase(repository: library)
        saveGoal = SaveGoalUseCase(repository: library, emptyMonthLayouts: layouts)
        deleteGoal = DeleteGoalUseCase(repository: library, emptyMonthLayouts: layouts)
        setResult = SetResultUseCase(repository: library, emptyMonthLayouts: layouts, clock: clock)
        defaultNoteDate = DefaultNoteDateUseCase(clock: clock)
        addNote = AddNoteUseCase(repository: library, emptyMonthLayouts: layouts, clock: clock)
        editNote = EditNoteUseCase(repository: library, emptyMonthLayouts: layouts, clock: clock)
        deleteNote = DeleteNoteUseCase(repository: library, emptyMonthLayouts: layouts, clock: clock)
        setLayout = SetLayoutUseCase(repository: library, emptyMonthLayouts: layouts)
        setPicks = SetPicksUseCase(repository: library, emptyMonthLayouts: layouts)
        lowerFirstYear = LowerFirstYearUseCase(repository: library, clock: clock)
    }

    /// Once per process, when a scene is first shown: writes the first document if there is none, then removes photo
    /// files nothing names.
    func openLibrary() {
        guard opening == nil else { return }
        opening = Task { [library] in
            // Neither is called from inside a session, so neither throws. What cannot be loaded is shown by B05.
            _ = try? await library.load()
            _ = try? await library.cleanUpPhotos()
        }
    }

    /// For as long as a scene is on screen, from its opening or return: takes the date again, follows it over
    /// midnight, and lowers a first year that lies after the phone's year. Ends when cancelled.
    func whileVisible() async {
        openLibrary()
        async let following: Void = observeToday.follow()
        // After the opening, so that the document is not read twice at a start.
        await opening?.value
        if !Task.isCancelled { await lowerFirstYear() }
        await following
    }
}
