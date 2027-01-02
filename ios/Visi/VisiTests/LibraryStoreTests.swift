import Foundation
import Testing
import VisiDomain

@testable import Visi

private nonisolated let hashA = String(repeating: "a", count: 64)
private nonisolated let hashB = String(repeating: "b", count: 64)

private nonisolated func month(
    _ number: Int = 3,
    goal: String? = nil,
    photo: String? = nil,
    notes: [Note] = []
) -> MonthEntry {
    MonthEntry(
        month: CalendarMonth(year: 2026, month: number),
        goal: goal.map { Goal(text: $0, category: nil, result: nil) },
        layout: .single,
        photos: photo.map { [Photo(id: "p\(number)", file: $0, width: 10, height: 10, crop: sampleCrop)] } ?? [],
        picks: Picks(single: nil, grid2: [], grid3: []),
        notes: notes
    )
}

private nonisolated let sampleCrop = Crop(x: 0.5, y: 0.5, zoom: 1)

private nonisolated func note(_ id: String, _ text: String = "x") -> Note {
    Note(id: id, date: LocalDate(year: 2026, month: 3, day: 1)!, text: text, created: FixedClock().now())
}

private nonisolated func withGoal(_ goal: String) -> @Sendable (Library) -> Library {
    { library in
        var library = library
        library.months = [month(goal: goal)]
        return library
    }
}

private nonisolated func replacing(months: [MonthEntry]) -> @Sendable (Library) -> Library {
    { library in
        var library = library
        library.months = months
        return library
    }
}

private nonisolated func library(of state: LibraryState) throws -> Library {
    guard case .loaded(let library) = state else {
        Issue.record("Not loaded: \(state)")
        throw CancellationError()
    }
    return library
}

private nonisolated func saved(_ result: SaveResult) throws -> Library {
    guard case .saved(let library) = result else {
        Issue.record("Not saved: \(result)")
        throw CancellationError()
    }
    return library
}

private nonisolated func isSaved(_ result: SaveResult) -> Bool {
    if case .saved = result { true } else { false }
}

/// Runs a session of one kind with the given body inside it.
private typealias Open = @Sendable (_ body: @escaping @Sendable () async throws -> Void) async throws -> Void

private nonisolated func sessions(_ store: LibraryStore) -> [(name: String, open: Open)] {
    [
        ("backup", { body in _ = try await store.backUp { _ in try await body() } }),
        ("export", { body in _ = try await store.export { _ in try await body() } }),
        ("import", { body in _ = try await store.importing { _ in try await body() } }),
    ]
}

/// Runs `block` while a session of the given kind is open, from outside that session.
private nonisolated func during(_ open: @escaping Open, _ block: () async throws -> Void) async throws {
    let opened = Signal()
    let close = Signal()
    let session = Task {
        try await open {
            opened.fire()
            await close.wait()
        }
    }
    await opened.wait()
    try await block()
    close.fire()
    try await session.value
}

/// The store on a simulator, with the real folder sync. The same behaviour as Android's `LibraryStoreCases`.
@Suite(.timeLimit(.minutes(2)))
nonisolated struct LibraryStoreTests {
    private let folder: TestFolder
    private let disk = FaultyDisk()
    private let setupDone = Box(false)
    private let fullReads = Box(0)
    private let onFullRead = Box<@Sendable () throws -> Void>({})
    private let unsyncedSaves = Box(0)

    init() throws {
        folder = try TestFolder()
    }

    /// A new store stands for a new start of the app.
    private func store(maxBytes: Int = StrictJson.maxBytes, year: Int = 2026) -> LibraryStore {
        LibraryStore(
            directory: folder.directory,
            clock: FixedClock(year: year),
            setupDone: { [setupDone] in setupDone.value },
            disk: disk,
            maxBytes: maxBytes,
            onFullRead: { [fullReads, onFullRead] in
                fullReads.update { $0 += 1 }
                try onFullRead.value()
            },
            onSavedWithoutSync: { [unsyncedSaves] in unsyncedSaves.update { $0 += 1 } }
        )
    }

    private func stored(_ store: LibraryStore) async throws -> Library {
        try library(of: await store.load())
    }

    private func goal(_ store: LibraryStore) async throws -> String? {
        let months = try await stored(store).months
        return months.count == 1 ? months[0].goal?.text : nil
    }

    // MARK: The first start and a missing document

    @Test func theFirstStartWritesAnEmptyDocument() async throws {
        let library = try await stored(store())
        #expect(library.firstYear == 2026)
        #expect(library.months.isEmpty)
        let reminders = library.settings.reminders
        #expect(reminders.midMonth && reminders.monthEnd && reminders.firstNudge)
        #expect(reminders.time == LocalTime(hour: 20, minute: 0))
        #expect(!library.settings.widgetHidden)
        #expect(LibraryJson.read(try folder.bytes()) == .loaded(library))
        #expect(disk.synced.value == ["library", folder.root.lastPathComponent])
        #expect(unsyncedSaves.value == 0)
        #expect(!folder.exists(folder.scratch))
    }

    @Test(arguments: [(1999, 2000), (2000, 2000), (2200, 2200), (2201, 2200)])
    func theFirstYearIsBroughtIntoItsRange(year: Int, firstYear: Int) async throws {
        #expect(try await stored(store(year: year)).firstYear == firstYear)
    }

    @Test(arguments: ["setup", "photos"])
    func aMissingDocumentIsNotReplacedAfterSetupOrBesidePhotos(reason: String) async throws {
        setupDone.value = reason == "setup"
        let photo = reason == "photos" ? try folder.photoFile(hashA) : nil
        let store = store()
        #expect(try await store.load() == .missing)
        #expect(try await store.edit(withGoal("Run")) == .failed)
        #expect(try await store.cleanUpPhotos() == 0)
        #expect(try await store.backUp { _ in "uploaded" } == nil)
        #expect(try await store.export { _ in "exported" } == nil)
        #expect(try await store.importing { _ in "imported" } == nil)
        #expect(!folder.exists(folder.file))
        if let photo { #expect(folder.exists(photo)) }
    }

    @Test func aPhotoFolderThatCannotBeListedIsNotTakenForAnEmptyOne() async throws {
        try FileManager.default.createDirectory(at: folder.photos, withIntermediateDirectories: true)
        folder.setPermissions(0o000, of: folder.photos)
        let store = store()
        #expect(try await store.load() == .readFailed)
        #expect(try await store.edit(withGoal("Run")) == .failed)
        #expect(try await store.cleanUpPhotos() == 0)
        #expect(!folder.exists(folder.file))
    }

    /// The file goes between the store seeing it and reading it.
    @Test func aDocumentThatWasThereIsNeverReplacedByAnEmptyOne() async throws {
        _ = try await store().edit(withGoal("Run"))
        disk.afterPresence.value = { [file = folder.file] url in
            if url == file { try? FileManager.default.removeItem(at: file) }
        }
        #expect(try await store().load() == .readFailed)
        #expect(!folder.exists(folder.file))
    }

    @Test func theStateFollowsWhatIsReadAndCommittedAndNothingElse() async throws {
        let store = store()
        #expect(store.state.value == nil)
        let first = try await stored(store)
        #expect(store.state.value == .loaded(first))

        func published() throws -> String? {
            let state = try #require(store.state.value)
            return try library(of: state).months.first?.goal?.text
        }
        _ = try await store.edit(withGoal("Run"))
        #expect(try published() == "Run")
        // Refused, and a write that fails: the state still holds what is in the file.
        _ = try await store.edit(withGoal(String(repeating: "a", count: 81)))
        #expect(try published() == "Run")
        disk.writeFails.value = true
        #expect(try await store.edit(withGoal("Swim")) == .failed)
        #expect(try published() == "Run")
        // A change that changes nothing writes nothing.
        #expect(isSaved(try await store.edit { $0 }))
        disk.writeFails.value = false

        _ = try await store.exclusively { await $0.replace(first) }
        #expect(store.state.value == .loaded(first))

        try folder.put("{", at: folder.file)
        _ = try await store.load()
        #expect(store.state.value == .rejected(.fields))
    }

    @Test(arguments: ["backup", "export", "import", "clean-up"])
    func aReadForASessionOrForCleanUpIsPublishedToo(kind: String) async throws {
        let store = store()
        _ = try await store.load()
        try folder.put("{", at: folder.file)
        switch kind {
        case "backup": _ = try await store.backUp { _ in true }
        case "export": _ = try await store.export { _ in true }
        case "import": _ = try await store.importing { _ in true }
        default: try await store.cleanUpPhotos()
        }
        #expect(store.state.value == .rejected(.fields))
    }

    // MARK: Reading and saving

    @Test func aSaveIsReadAfterARestart() async throws {
        let library = try saved(await store().edit(withGoal("Run")))
        #expect(library.months.first?.goal?.text == "Run")
        #expect(try await stored(store()) == library)
    }

    @Test(arguments: [
        ("", LibraryCheck.fields),
        ("{\"format\":\"visi-lib", .fields),
        (#"{"format":"visi-library","version":2}"#, .version),
    ])
    func aDocumentThatCannotBeReadIsNeverWrittenOverAndItsPhotosStay(text: String, check: LibraryCheck) async throws {
        let photo = try folder.photoFile(hashA)
        try folder.put(text, at: folder.file)
        let store = store()
        #expect(try await store.load() == .rejected(check))
        #expect(try await store.edit(withGoal("Run")) == .failed)
        #expect(try await store.cleanUpPhotos() == 0)
        #expect(try await store.backUp { _ in "uploaded" } == nil)
        #expect(try folder.bytes() == Data(text.utf8))
        #expect(folder.exists(photo))
        #expect(!folder.exists(folder.scratch))
    }

    @Test func aDocumentIsReadAgainOnRetryAndNotTakenFromMemory() async throws {
        let store = store()
        _ = try await store.edit(withGoal("Run"))
        let good = try folder.bytes()
        try folder.put("{", at: folder.file)
        #expect(try await store.load() == .rejected(.fields))
        try good.write(to: folder.file)
        #expect(try await goal(store) == "Run")
    }

    @Test func aSaveThatBreaksARuleIsRefusedAndNothingChanges() async throws {
        let store = store()
        _ = try await store.edit(withGoal("Run"))
        let before = try folder.bytes()
        #expect(try await store.edit(withGoal(String(repeating: "a", count: 81))) == .refused(.goal))
        #expect(try folder.bytes() == before)
        #expect(try await goal(store) == "Run")
    }

    @Test func aChangeThatThrowsIsAFailedSave() async throws {
        let store = store()
        #expect(try await store.edit { _ in throw CancellationError() } == .failed)
        let result1 = try await store.edit(withGoal("Run"))
        #expect(isSaved(result1))
    }

    @Test(arguments: ["full disk", "flush", "rename", "read-only folder", "scratch is a folder"])
    func aWriteThatFailsKeepsTheOldDocumentAndNoTemporaryFile(fault: String) async throws {
        let store = store()
        _ = try await store.edit(withGoal("Old"))
        let before = try folder.bytes()
        switch fault {
        case "full disk": disk.writeFails.value = true
        case "flush": disk.flushFails.value = true
        case "rename": disk.renameFails.value = true
        case "read-only folder": folder.setPermissions(0o555, of: folder.directory)
        // A real failure of the system call, not a stand-in.
        default: try FileManager.default.createDirectory(at: folder.scratch, withIntermediateDirectories: false)
        }
        #expect(try await store.edit(withGoal("New")) == .failed)
        disk.writeFails.value = false
        disk.flushFails.value = false
        disk.renameFails.value = false
        folder.setPermissions(0o755, of: folder.directory)
        if fault == "scratch is a folder" { try FileManager.default.removeItem(at: folder.scratch) }
        #expect(try folder.bytes() == before)
        #expect(try await goal(store) == "Old")
        // The next start removes what could not be removed at once.
        #expect(try await goal(self.store()) == "Old")
        #expect(!folder.exists(folder.scratch))
    }

    @Test func aFirstDocumentThatCannotBeWrittenIsAReadFailureAndIsTriedAgain() async throws {
        disk.writeFails.value = true
        let store = store()
        #expect(try await store.load() == .readFailed)
        #expect(try await store.edit(withGoal("Run")) == .failed)
        #expect(!folder.exists(folder.file))
        #expect(!folder.exists(folder.scratch))
        disk.writeFails.value = false
        let result2 = try await store.edit(withGoal("Run"))
        #expect(isSaved(result2))
    }

    @Test func aDocumentPastTheSizeLimitIsNotCommitted() async throws {
        let store = store(maxBytes: 1000)
        _ = try await store.edit(withGoal("Old"))
        let before = try folder.bytes()
        let notes = (1...20).map { note("n\($0)", String(repeating: "x", count: 100)) }
        #expect(try await store.edit(replacing(months: [month(notes: notes)])) == .failed)
        #expect(try folder.bytes() == before)
        #expect(!folder.exists(folder.scratch))
    }

    @Test func temporaryFilesLeftByACrashAreRemovedAtTheNextStart() async throws {
        _ = try await store().edit(withGoal("Run"))
        try folder.put("{\"half", at: folder.scratch)
        let temporary = folder.photos.appending(path: "\(hashA).tmp", directoryHint: .notDirectory)
        try folder.put("half", at: temporary)
        #expect(try await goal(store()) == "Run")
        #expect(!folder.exists(folder.scratch))
        #expect(!folder.exists(temporary))
    }

    @Test func rapidEditsAreAllKept() async throws {
        let store = store()
        try await withThrowingTaskGroup(of: Void.self) { group in
            for number in 1...40 {
                group.addTask {
                    _ = try await store.edit { library in
                        var library = library
                        library.months = [month(notes: (library.months.first?.notes ?? []) + [note("n\(number)")])]
                        return library
                    }
                }
            }
            try await group.waitForAll()
        }
        #expect(try await stored(store).months.first?.notes.count == 40)
    }

    /// Leaving the screen cancels the task that asked; the save goes on.
    @Test func aSaveGoesOnWhenItsCallerLeaves() async throws {
        let store = store()
        _ = try await store.load()
        let writing = Signal()
        let release = DispatchSemaphore(value: 0)
        disk.beforeWrite.value = {
            writing.fire()
            // The store's own queue waits, not the pool the tests run on.
            _ = release.wait(timeout: .now() + 10)
        }
        let screen = Task { try await store.edit(withGoal("Run")) }
        await writing.wait()
        screen.cancel()
        disk.beforeWrite.value = {}
        release.signal()
        let result3 = try await screen.value
        #expect(isSaved(result3))
        #expect(try await goal(store) == "Run")
    }

    /// Leaving the app: time is asked for before the write and given back after it, also when it fails.
    @Test func everyWriteAsksForTimeToFinishAndGivesItBack() async throws {
        let events = Box<[String]>([])
        disk.beforeWrite.value = { events.update { $0.append("write") } }
        let store = LibraryStore(
            directory: folder.directory,
            clock: FixedClock(),
            setupDone: { false },
            disk: disk,
            holdAwake: {
                events.update { $0.append("hold") }
                return { events.update { $0.append("release") } }
            }
        )
        _ = try await store.load()
        events.value = []
        let library = try saved(await store.edit(withGoal("Run")))
        _ = try await store.importing { session in await session.edit(withGoal("Import")) }
        _ = try await store.exclusively { session in await session.replace(library) }
        disk.writeFails.value = true
        #expect(try await store.edit(withGoal("Lost")) == .failed)
        #expect(events.value == Array(repeating: ["hold", "write", "release"], count: 4).flatMap { $0 })
    }

    // MARK: Folder sync and photo clean-up

    @Test func aSaveWithoutAFolderSyncCountsAsSavedAndCleanUpWaitsForOne() async throws {
        let store = store()
        _ = try await store.load()
        let named = try folder.photoFile(hashA)
        let unnamed = try folder.photoFile(hashB)
        _ = try await store.edit(replacing(months: [month(photo: hashA)]))
        disk.syncWorks.value = false
        let result4 = try await store.edit(replacing(months: [month(goal: "Run", photo: hashA)]))
        #expect(isSaved(result4))
        #expect(unsyncedSaves.value == 1)
        #expect(try await store.cleanUpPhotos() == 0)
        #expect(folder.exists(unnamed))
        disk.syncWorks.value = true
        #expect(try await store.cleanUpPhotos() == 1)
        #expect(folder.exists(named))
        #expect(!folder.exists(unnamed))
    }

    /// The system takes the sync of a folder on this simulator. It says nothing about surviving a power cut.
    @Test func theRealFolderSyncSucceeds() throws {
        try FileManager.default.createDirectory(at: folder.photos, withIntermediateDirectories: true)
        let disk = PosixDisk()
        #expect(disk.sync(folder: folder.directory))
        #expect(disk.sync(folder: folder.photos))
        #expect(!disk.sync(folder: folder.root.appending(path: "none", directoryHint: .isDirectory)))
    }

    /// A directory entry is only as long as its name, so each name is read from its own bytes and no further. Run
    /// with Address Sanitizer to see a read past the end.
    @Test func aFolderOfSeveralHundredFilesIsListed() throws {
        var expected = Set<String>()
        for number in 0..<400 {
            let hex = String(number, radix: 16)
            let hash = String(repeating: "0", count: 64 - hex.count) + hex
            _ = try folder.photoFile(hash)
            expected.insert("\(hash).jpg")
        }
        let names = try #require(PosixDisk().fileNames(in: folder.photos))
        #expect(names.count == expected.count)
        #expect(Set(names) == expected)
    }

    @Test func cleanUpRemovesOnlyPhotoFilesNothingNames() async throws {
        let store = store()
        _ = try await store.load()
        let other = try folder.photoFile("other")
        let upperCase = try folder.photoFile(String(repeating: "C", count: 64))
        let subfolder = folder.photos.appending(path: "\(String(repeating: "d", count: 64)).jpg")
        try FileManager.default.createDirectory(at: subfolder, withIntermediateDirectories: true)
        let unnamed = try folder.photoFile(hashB)
        #expect(try await store.cleanUpPhotos() == 1)
        #expect(!folder.exists(unnamed))
        for kept in [other, upperCase, subfolder] { #expect(folder.exists(kept)) }
    }

    @Test func aPhotoWrittenWithoutItsDocumentLeavesAnAppThatOpens() async throws {
        let store = store()
        await #expect(throws: CancellationError.self) {
            _ = try await store.importing { _ -> Int in
                _ = try folder.photoFile(hashA)
                throw CancellationError()
            }
        }
        // The session has ended, although its work threw.
        #expect(try await store.exclusively { _ in true })
        let next = self.store()
        _ = try library(of: await next.load())
        #expect(try await next.cleanUpPhotos() == 1)
    }

    // MARK: Sessions

    @Test func cleanUpDoesNotRunDuringABackupExportOrImport() async throws {
        let store = store()
        _ = try await store.load()
        let unnamed = try folder.photoFile(hashB)
        for (name, open) in sessions(store) {
            try await during(open) {
                let deleted = try await store.cleanUpPhotos()
                #expect(deleted == 0, "\(name)")
            }
        }
        #expect(folder.exists(unnamed))
        #expect(try await store.cleanUpPhotos() == 1)
    }

    @Test func editsGoOnDuringABackupOrExportAndTheRunKeepsItsSnapshot() async throws {
        let store = store()
        _ = try await store.edit(withGoal("Before"))
        let snapshot = Box<Library?>(nil)
        let backup: Open = { body in
            _ = try await store.backUp { library in
                snapshot.value = library
                try await body()
            }
        }
        try await during(backup) {
            let result = try await store.edit(withGoal("During a backup"))
            #expect(isSaved(result))
        }
        #expect(snapshot.value?.months.first?.goal?.text == "Before")
        let export: Open = { body in _ = try await store.export { _ in try await body() } }
        try await during(export) {
            let result = try await store.edit(withGoal("During an export"))
            #expect(isSaved(result))
        }
        let result = try await store.importing { session in await session.edit(withGoal("By the import")) }
        #expect(result.map(isSaved) == true)
        #expect(try await goal(store) == "By the import")
    }

    @Test(.timeLimit(.minutes(1)))
    func enteringTheStoreAgainFromASessionFailsAtOnce() async throws {
        let store = store()
        _ = try await store.load()
        let calls: [(String, @Sendable () async throws -> Void)] = [
            ("load", { _ = try await store.load() }),
            ("edit", { _ = try await store.edit(withGoal("Run")) }),
            ("clean-up", { _ = try await store.cleanUpPhotos() }),
            ("backup", { _ = try await store.backUp { _ in 0 } }),
            ("export", { _ = try await store.export { _ in 0 } }),
            ("import", { _ = try await store.importing { _ in 0 } }),
            ("exclusive", { _ = try await store.exclusively { _ in 0 } }),
            // A task started inside is still inside.
            ("child", { try await Task { _ = try await store.load() }.value }),
        ]
        let restore: Open = { body in try await store.exclusively { _ in try await body() } }
        for (kind, open) in sessions(store) + [("restore", restore)] {
            for (name, call) in calls {
                try await open {
                    await #expect(throws: LibraryReentered.self, "\(name) inside \(kind)") { try await call() }
                }
            }
        }
        // Nothing is left held.
        let result7 = try await store.edit(withGoal("Run"))
        #expect(isSaved(result7))
    }

    @Test func aCancelledBackupStaysASessionUntilItsWorkHasEnded() async throws {
        let store = store()
        _ = try await store.load()
        let unnamed = try folder.photoFile(hashB)
        let working = Signal()
        let finish = Signal()
        let finished = Box(false)
        let caller = Task {
            try await store.backUp { _ in
                working.fire()
                // Work that does not stop when asked to.
                await Task { await finish.wait() }.value
                finished.value = true
            }
        }
        await working.wait()
        caller.cancel()
        try await Task.sleep(for: .milliseconds(100))
        #expect(try await store.cleanUpPhotos() == 0)
        #expect(folder.exists(unnamed))
        let restored = Box(false)
        let restore = Task {
            try await store.exclusively { _ in
                restored.value = true
                return finished.value
            }
        }
        try await Task.sleep(for: .milliseconds(200))
        #expect(!restored.value)
        finish.fire()
        #expect(try await restore.value)
        await #expect(throws: CancellationError.self) { _ = try await caller.value }
        #expect(try await store.cleanUpPhotos() == 1)
    }

    @Test func aRestoreStopsABackupAndHoldsEverythingElse() async throws {
        let store = store()
        var restored = try await stored(store)
        restored.months = [month(goal: "Restored")]
        let uploading = Signal()
        let stopped = Box(false)
        let backup = Task {
            try await store.backUp { _ in
                uploading.fire()
                defer { stopped.value = true }
                try await Task.sleep(for: .seconds(60))
            }
        }
        await uploading.wait()
        let edited = Box(false)
        let edit = try await store.exclusively { [restored] session in
            #expect(stopped.value)
            // Detached, so it does not count as being inside the restore.
            let edit = Task.detached {
                let result = try await store.edit(withGoal("After the restore"))
                edited.value = true
                return result
            }
            try await Task.sleep(for: .milliseconds(200))
            #expect(!edited.value)
            let result8 = await session.replace(restored)
            #expect(isSaved(result8))
            return edit
        }
        await #expect(throws: CancellationError.self) { _ = try await backup.value }
        let result9 = try await edit.value
        #expect(isSaved(result9))
        #expect(try await goal(store) == "After the restore")
    }

    @Test func aRestoreWaitsForAnExport() async throws {
        let store = store()
        _ = try await store.load()
        let exporting = Signal()
        let finish = Signal()
        let exported = Box(false)
        let export = Task {
            try await store.export { _ in
                exporting.fire()
                await finish.wait()
                exported.value = true
            }
        }
        await exporting.wait()
        let restore = Task { try await store.exclusively { _ in exported.value } }
        try await Task.sleep(for: .milliseconds(200))
        finish.fire()
        #expect(try await restore.value)
        _ = try await export.value
    }

    @Test func cleanUpWaitsForARestoreAndThenKeepsWhatItNames() async throws {
        let store = store()
        var restored = try await stored(store)
        restored.months = [month(photo: hashA)]
        let named = try folder.photoFile(hashA)
        let unnamed = try folder.photoFile(hashB)
        let cleaned = Box(false)
        let cleanUp = try await store.exclusively { [restored] session in
            let cleanUp = Task.detached {
                let count = try await store.cleanUpPhotos()
                cleaned.value = true
                return count
            }
            try await Task.sleep(for: .milliseconds(200))
            #expect(!cleaned.value)
            let result10 = await session.replace(restored)
            #expect(isSaved(result10))
            return cleanUp
        }
        #expect(try await cleanUp.value == 1)
        #expect(folder.exists(named))
        #expect(!folder.exists(unnamed))
    }

    @Test func aRestoreCancelledWhileItWaitsLeavesTheDocumentAlone() async throws {
        let store = store()
        var changed = try await stored(store)
        changed.months = [month(goal: "Restored")]
        let library = changed
        let before = try folder.bytes()
        for (name, open) in sessions(store) where name != "backup" {
            let ran = Box(false)
            var restore: Task<SaveResult, any Error>?
            try await during(open) {
                let task = Task {
                    try await store.exclusively { session in
                        ran.value = true
                        return await session.replace(library)
                    }
                }
                try await Task.sleep(for: .milliseconds(200))
                #expect(!ran.value, "\(name)")
                task.cancel()
                restore = task
            }
            let cancelled = try #require(restore)
            await #expect(throws: CancellationError.self, "\(name)") { _ = try await cancelled.value }
            #expect(!ran.value, "\(name)")
            #expect(try folder.bytes() == before, "\(name)")
        }
        // Nothing is left held.
        let result = try await store.edit(withGoal("After"))
        #expect(isSaved(result))
    }

    /// The write has been asked for and is still waiting for background time when its session ends.
    @Test(arguments: ["import", "restore"])
    func aWriteStillWaitingWhenItsSessionEndsIsRefused(kind: String) async throws {
        let holding = Box(false)
        let waiting = Signal()
        let go = Signal()
        let store = LibraryStore(
            directory: folder.directory,
            clock: FixedClock(),
            setupDone: { false },
            disk: disk,
            holdAwake: {
                if holding.value {
                    waiting.fire()
                    await go.wait()
                }
                return {}
            }
        )
        var changed = try await stored(store)
        changed.months = [month(goal: "Late")]
        let library = changed
        let before = try folder.bytes()
        holding.value = true
        let late = Box<Task<SaveResult, Never>?>(nil)
        if kind == "import" {
            _ = try await store.importing { session in
                late.value = Task { await session.edit(withGoal("Late")) }
                await waiting.wait()
            }
        } else {
            try await store.exclusively { session in
                late.value = Task { await session.replace(library) }
                await waiting.wait()
            }
        }
        go.fire()
        let write = try #require(late.value)
        #expect(await write.value == .failed)
        #expect(try folder.bytes() == before)
    }

    @Test func aSessionThatHasEndedWritesNothing() async throws {
        let store = store()
        var changed = try await stored(store)
        changed.months = [month(goal: "Late")]
        let library = changed
        let imports = Box<ImportSession?>(nil)
        let restores = Box<ExclusiveSession?>(nil)
        _ = try await store.importing { imports.value = $0 }
        try await store.exclusively { restores.value = $0 }
        // One that ended because its work threw.
        let failed = Box<ExclusiveSession?>(nil)
        await #expect(throws: CancellationError.self) {
            try await store.exclusively {
                failed.value = $0
                throw CancellationError()
            }
        }
        let before = try folder.bytes()
        let late = try #require(imports.value)
        #expect(await late.edit(withGoal("Late")) == .failed)
        for session in [restores.value, failed.value] {
            let ended = try #require(session)
            #expect(await ended.replace(library) == .failed)
            // Also while a later session of the same kind is open.
            let during = try await store.exclusively { _ in await ended.replace(library) }
            #expect(during == .failed)
        }
        let during = try await store.importing { _ in await late.edit(withGoal("Late")) }
        #expect(during == .failed)
        #expect(try folder.bytes() == before)
    }

    // MARK: Restore and Delete all

    @Test(arguments: ["{", #"{"format":"visi-library","version":2}"#, nil])
    func aRestoreReplacesADocumentThatCannotBeReadOrIsMissing(before: String?) async throws {
        setupDone.value = true
        if let before { try folder.put(before, at: folder.file) }
        let store = store()
        guard case .loaded(let sample) = LibraryJson.read(try SharedFixtures.data("library/valid/sample.json")) else {
            Issue.record("The sample was not loaded")
            return
        }
        var tooLong = sample
        tooLong.months = [month(goal: String(repeating: "a", count: 81))]
        let refused = try await store.exclusively { [tooLong] in await $0.replace(tooLong) }
        #expect(refused == .refused(.goal))
        #expect((try? folder.bytes()) == before.map { Data($0.utf8) })
        let result11 = try await store.exclusively { await $0.replace(sample) }
        #expect(isSaved(result11))
        #expect(try await stored(store) == sample)
        let result12 = try await store.edit(withGoal("Run"))
        #expect(isSaved(result12))
    }

    @Test(arguments: ["read error", "too large", "cannot be opened"])
    func aRestoreReplacesADocumentTooLargeOrNotReadable(fault: String) async throws {
        var library = try await stored(store())
        library.months = [month(goal: "Restored")]
        _ = try await store().edit(withGoal("Old"))
        let store = store()
        var unread = LibraryState.readFailed
        switch fault {
        case "too large":
            let handle = try FileHandle(forWritingTo: folder.file)
            try handle.truncate(atOffset: UInt64(StrictJson.maxBytes + 1))
            try handle.close()
            unread = .rejected(.size)
        case "read error": onFullRead.value = { throw LibraryDiskError(code: EIO) }
        // Android leaves such a file, which its store library cannot get past. Nothing here reads it.
        default: folder.setPermissions(0o000, of: folder.file)
        }
        #expect(try await store.load() == unread)
        #expect(try await store.edit(withGoal("Edit")) == .failed)
        let result13 = try await store.exclusively { [library] in await $0.replace(library) }
        #expect(isSaved(result13))
        onFullRead.value = {}
        #expect(try await stored(store) == library)
        let result14 = try await store.edit(withGoal("After"))
        #expect(isSaved(result14))
    }

    // MARK: What a save does not read again

    @Test func aSaveDoesNotDecodeBytesItAlreadyKnowsAndALoadAlwaysDoes() async throws {
        _ = try await store().edit(withGoal("Run"))
        let store = store()
        fullReads.value = 0
        // The first read of a process is a full one.
        _ = try await store.edit(withGoal("One"))
        #expect(fullReads.value == 1)
        _ = try await store.edit(withGoal("Two"))
        _ = try await store.edit(withGoal("Three"))
        #expect(fullReads.value == 1)
        #expect(try await goal(store) == "Three")
        _ = try await store.load()
        #expect(fullReads.value == 3)
        _ = try await store.export { _ in 0 }
        #expect(fullReads.value == 4)
        _ = try await store.importing { session in await session.edit(withGoal("Four")) }
        #expect(fullReads.value == 5)
        _ = try await store.cleanUpPhotos()
        #expect(fullReads.value == 6)
    }

    @Test func aFileChangedBetweenSavesIsReadInFullEvenAtTheSameSizeAndTime() async throws {
        let store = store()
        _ = try await store.edit(withGoal("Run"))
        let path = folder.file.path(percentEncoded: false)
        let time = try #require(try FileManager.default.attributesOfItem(atPath: path)[.modificationDate] as? Date)
        func change(_ old: String, _ new: String) throws {
            let before = try folder.bytes()
            let text = try #require(String(data: before, encoding: .utf8)).replacingOccurrences(of: old, with: new)
            #expect(text.utf8.count == before.count)
            try Data(text.utf8).write(to: folder.file)
            try FileManager.default.setAttributes([.modificationDate: time], ofItemAtPath: path)
        }
        try change(#""Run""#, #""Sun""#)
        fullReads.value = 0
        let library = try saved(
            await store.edit { library in
                var library = library
                library.settings.widgetHidden = true
                return library
            })
        #expect(fullReads.value == 1)
        #expect(library.months.first?.goal?.text == "Sun")
        try change(#""months""#, #""mouths""#)
        let damaged = try folder.bytes()
        #expect(try await store.edit(withGoal("Lost")) == .failed)
        #expect(try folder.bytes() == damaged)
    }

    @Test func whatASaveKeepsInMemoryIsWhatAFullReadGives() async throws {
        struct Cases: Decodable {
            struct Case: Decodable {
                let file: String
                let check: String?
            }
            let cases: [Case]
        }
        let cases = try SharedFixtures.decode(Cases.self, from: "library/cases.json").cases
        let accepted = cases.filter { $0.check == nil }.map(\.file)
        #expect(accepted.count > 10)
        let store = store()
        for name in accepted {
            guard case .loaded(let library) = LibraryJson.read(try SharedFixtures.data("library/\(name)")) else {
                Issue.record("\(name) was not loaded")
                continue
            }
            #expect(isSaved(try await store.exclusively { await $0.replace(library) }), "\(name)")
            fullReads.value = 0
            let kept = try saved(await store.edit { $0 })
            #expect(fullReads.value == 0, "\(name)")
            #expect(LibraryJson.read(try folder.bytes()) == .loaded(kept), "\(name)")
            #expect(kept == library, "\(name)")
        }
    }

    @Test func whatIsStoredIsInItsExactForm() async throws {
        let store = store()
        var created = note("n")
        created.created = Date(timeIntervalSince1970: 1_773_316_800.75)
        var first = month(photo: hashA, notes: [created])
        first.photos[0].crop = Crop(x: 1.0 / 3, y: 0.5, zoom: 1)
        let library = try saved(await store.edit(replacing(months: [month(5), first])))
        #expect(library.months.count == 1)
        #expect(library.months[0].photos[0].crop.x == 0.3333)
        #expect(library.months[0].notes[0].created == Date(timeIntervalSince1970: 1_773_316_800))
        #expect(try await stored(store) == library)
    }
}
