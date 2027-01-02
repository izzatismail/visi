import CryptoKit
import Foundation
import VisiDomain

/// What a session that holds photo files may do: change the document, through the same writer as everyone.
nonisolated struct ImportSession: Sendable {
    let edit: @Sendable (_ change: @escaping @Sendable (Library) throws -> Library) async -> SaveResult
}

/// What a restore or Delete all may do while it holds everything else.
nonisolated struct ExclusiveSession: Sendable {
    /// Stores a library in place of the document, whether or not that one can be read.
    let replace: @Sendable (Library) async -> SaveResult
}

/// Asks for time to finish a write when the app is left. Returns what gives the time back.
typealias HoldAwake = @Sendable () async -> @Sendable () async -> Void

/// The store of `library/` (ADR-003): `library.json`, and the photo files beside it.
///
/// This actor is the one writer. It reads, changes and replaces the document without suspending, so no other work
/// comes in between, and a save goes on when whoever asked for it is cancelled. It runs on a queue of its own,
/// because it waits for the disk.
///
/// Every read goes to the file: `load`, a snapshot and clean-up read it in full. A save reads every byte too, and
/// skips only the decoding of bytes it already knows (DATA-FORMAT.md).
actor LibraryStore: LibraryRepository {
    private nonisolated let queue = DispatchSerialQueue(label: "com.izzatismail.Visi.library")
    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

    private let directory: URL
    private let file: URL
    private let scratch: URL
    private let photos: URL

    private let clock: any VisiDomain.Clock
    private let setupDone: @Sendable () -> Bool
    private let disk: any LibraryDisk
    private let maxBytes: Int
    private let onFullRead: @Sendable () throws -> Void
    private let onSavedWithoutSync: @Sendable () -> Void
    private let holdAwake: HoldAwake

    private let gate = LibraryGate()
    /// Set only by this actor, where it reads and commits, so it follows the file in order.
    private nonisolated let published = MutableLiveValue<LibraryState?>(nil)
    nonisolated var state: any LiveValue<LibraryState?> { published }
    private var started = false
    /// The imports, restores and Delete alls that are still running. Only they may write through their session.
    private var writingSessions: Set<Int> = []
    private var lastWritingSession = 0
    /// The SHA-256 of one document and the library it holds: one this store read in full without fault, or wrote.
    private var known: (digest: SHA256.Digest, library: Library)?

    /// `directory` is the `library` folder. `onFullRead` is for tests, which count the full reads or make one fail.
    init(
        directory: URL,
        clock: any VisiDomain.Clock,
        setupDone: @escaping @Sendable () -> Bool,
        disk: any LibraryDisk = PosixDisk(),
        maxBytes: Int = StrictJson.maxBytes,
        onFullRead: @escaping @Sendable () throws -> Void = {},
        onSavedWithoutSync: @escaping @Sendable () -> Void = {},
        holdAwake: @escaping HoldAwake = { {} }
    ) {
        self.directory = directory
        file = directory.appending(path: "library.json", directoryHint: .notDirectory)
        scratch = directory.appending(path: "library.json.tmp", directoryHint: .notDirectory)
        photos = directory.appending(path: "photos", directoryHint: .isDirectory)
        self.clock = clock
        self.setupDone = setupDone
        self.disk = disk
        self.maxBytes = maxBytes
        self.onFullRead = onFullRead
        self.onSavedWithoutSync = onSavedWithoutSync
        self.holdAwake = holdAwake
    }

    func load() async throws -> LibraryState {
        try LibrarySessionMark.checkOutside()
        start()
        await gate.lock()
        let state = read()
        await gate.unlock()
        return state
    }

    func edit(_ change: @Sendable (Library) throws -> Library) async throws -> SaveResult {
        try LibrarySessionMark.checkOutside()
        let release = await holdAwake()
        start()
        await gate.lock()
        let result = save(change)
        await gate.unlock()
        await release()
        return result
    }

    /// Runs a backup with one snapshot of the library. Edits go on meanwhile; photo files stay. A restore or Delete
    /// all cancels it. Nil, and `work` does not run, when the document cannot be read: nothing is then uploaded.
    ///
    /// The session lasts until the work has ended, also when it is slow to stop and when the caller is cancelled.
    func backUp<Value: Sendable>(
        _ work: @escaping @concurrent @Sendable (Library) async throws -> Value
    ) async throws -> Value? {
        try LibrarySessionMark.checkOutside()
        start()
        let (id, task) = await gate.startBackup { [self] () async throws -> Value? in
            try await LibrarySessionMark.$inside.withValue(true) {
                guard let library = await snapshot() else { return nil }
                try Task.checkCancellation()
                let value = try await work(library)
                // A cancelled backup is not a finished one, whatever its work returned.
                try Task.checkCancellation()
                return value
            }
        }
        let result = await withTaskCancellationHandler {
            await task.result
        } onCancel: {
            task.cancel()
        }
        await gate.endBackup(id)
        return try result.get()
    }

    /// Like `backUp`, for an export, which nothing here cancels.
    func export<Value: Sendable>(
        _ work: @concurrent @Sendable (Library) async throws -> Value
    ) async throws -> Value? {
        try await session { [self] () async throws -> Value? in
            guard let library = snapshot() else { return nil }
            return try await work(library)
        }
    }

    /// Runs a photo import, which writes files before the document names them: no clean-up runs meanwhile. Nil when
    /// the document cannot be read. Change the document with the session, never with `edit`.
    func importing<Value: Sendable>(
        _ work: @concurrent @Sendable (ImportSession) async throws -> Value
    ) async throws -> Value? {
        return try await self.session { [self] () async throws -> Value? in
            guard snapshot() != nil else { return nil }
            let id = openWritingSession()
            defer { writingSessions.remove(id) }
            let session = ImportSession { [self] change in await write(id) { store in store.save(change) } }
            return try await work(session)
        }
    }

    /// For a restore or Delete all: stops a running backup, waits for an export or import to end, then holds every
    /// other change until `work` is done. When the caller is cancelled while this waits, `work` does not run.
    func exclusively<Value: Sendable>(
        _ work: @concurrent @Sendable (ExclusiveSession) async throws -> Value
    ) async throws -> Value {
        try LibrarySessionMark.checkOutside()
        start()
        await gate.lockExclusively()
        // The wait above does not end early, so a caller that gave up during it is only seen here.
        if Task.isCancelled {
            await gate.unlock()
            throw CancellationError()
        }
        let id = openWritingSession()
        let session = ExclusiveSession { [self] library in await write(id) { store in store.commit(library) } }
        let result: Result<Value, any Error>
        do {
            result = .success(try await LibrarySessionMark.$inside.withValue(true) { try await work(session) })
        } catch {
            result = .failure(error)
        }
        writingSessions.remove(id)
        await gate.unlock()
        return try result.get()
    }

    /// Deletes the photo files the document does not name (ADR-003, rule 6 and P3). Only when there is no session,
    /// the document loads, and its folder can be synced now. Returns how many were deleted.
    @discardableResult
    func cleanUpPhotos() async throws -> Int {
        try LibrarySessionMark.checkOutside()
        start()
        await gate.lock()
        var deleted = 0
        if await !gate.hasSessions { deleted = deleteUnnamedPhotos() }
        await gate.unlock()
        return deleted
    }

    // MARK: Behind the lock

    private func session<Value: Sendable>(_ work: () async throws -> Value) async throws -> Value {
        try LibrarySessionMark.checkOutside()
        start()
        await gate.startSession()
        let result: Result<Value, any Error>
        do {
            result = .success(try await LibrarySessionMark.$inside.withValue(true) { try await work() })
        } catch {
            result = .failure(error)
        }
        await gate.endSession()
        return try result.get()
    }

    private func openWritingSession() -> Int {
        lastWritingSession += 1
        writingSessions.insert(lastWritingSession)
        return lastWritingSession
    }

    /// A write by a session that is already in. A session that has ended writes nothing: it no longer holds what
    /// kept clean-up, and for a restore everyone else, out of its way.
    private func write(
        _ session: Int,
        _ body: @Sendable (isolated LibraryStore) -> SaveResult
    ) async -> SaveResult {
        let release = await holdAwake()
        // Looked at after the wait, with no suspension before the write.
        let result = writingSessions.contains(session) ? body(self) : .failed
        await release()
        return result
    }

    // Once, before anything else: removes what an interrupted write left.
    private func start() {
        guard !started else { return }
        started = true
        try? disk.remove(scratch)
        for name in disk.fileNames(in: photos) ?? [] where name.hasSuffix(".tmp") {
            try? disk.remove(photos.appending(path: name, directoryHint: .notDirectory))
        }
    }

    private func snapshot() -> Library? {
        if case .loaded(let library) = read() { library } else { nil }
    }

    // MARK: Reading and writing, with no suspension

    private func read() -> LibraryState {
        let state = readFile()
        published.value = state
        return state
    }

    private func readFile() -> LibraryState {
        switch disk.presence(file) {
        case .unknown:
            return .readFailed
        case .present:
            guard let data = contents() else { return .readFailed }
            return decode(data)
        case .missing:
            // Only a file seen to be missing becomes an empty library.
            if setupDone() { return .missing }
            guard let names = disk.fileNames(in: photos) else { return .readFailed }
            if names.contains(where: { $0.hasSuffix(".jpg") }) { return .missing }
            guard case .saved(let library) = commit(emptyLibrary()) else { return .readFailed }
            return .loaded(library)
        }
    }

    // One byte past the limit is enough to know that a file is too large.
    private func contents() -> Data? {
        try? disk.read(file, upTo: maxBytes + 1)
    }

    private func decode(_ data: Data) -> LibraryState {
        do {
            try onFullRead()
        } catch {
            return .readFailed
        }
        switch LibraryJson.read(data, maxBytes: maxBytes) {
        case .loaded(let library):
            known = (SHA256.hash(data: data), library)
            return .loaded(library)
        case .rejected(let check):
            known = nil
            return .rejected(check)
        }
    }

    // The library of the document as it is on the disk now.
    private func current() -> Library? {
        guard let data = contents() else { return nil }
        if let known, known.digest == SHA256.hash(data: data) { return known.library }
        if case .loaded(let library) = decode(data) { return library }
        return nil
    }

    private func save(_ change: (Library) throws -> Library) -> SaveResult {
        // Creates the document at the first start, and refuses to make one up in place of a missing one.
        if disk.presence(file) != .present {
            guard case .loaded = read() else { return .failed }
        }
        guard let library = current(), let changed = try? change(library) else { return .failed }
        // A change that changes nothing writes nothing, as on Android.
        if isSameDocument(changed, library) {
            published.value = .loaded(library)
            return .saved(library)
        }
        return commit(changed)
    }

    // Swift's `==` calls composed and decomposed text equal, which would leave the stored form as it was where Android
    // writes the new one. So the strings of what it calls equal are compared again, byte by byte.
    private func isSameDocument(_ changed: Library, _ stored: Library) -> Bool {
        // Equal libraries have the same shape, so their strings pair up.
        changed == stored
            && zip(changed.months, stored.months).allSatisfy { new, old in
                strings(of: new).elementsEqual(strings(of: old)) { $0.utf8.elementsEqual($1.utf8) }
            }
    }

    // Every string of a month. An ID or file name too: the Kelvin sign equals "K".
    private func strings(of month: MonthEntry) -> [String] {
        [month.goal?.text ?? "", month.picks.single ?? ""] + month.picks.grid2 + month.picks.grid3
            + month.photos.flatMap { [$0.id, $0.file] } + month.notes.flatMap { [$0.id, $0.text] }
    }

    // The checks run here, before every write (ADR-003, rule 7). The old document is not read, so a restore or
    // Delete all replaces one that is damaged, newer, unreadable or too large all the same.
    private func commit(_ library: Library) -> SaveResult {
        if let check = LibraryChecks.firstFailure(library) { return .refused(check) }
        let exact = LibraryJson.exactForm(library)
        let isNew = disk.presence(file) == .missing
        var made: [URL] = []
        do {
            let data = try LibraryJson.write(exact)
            guard data.count <= maxBytes else { return .failed }
            var folder = directory
            while disk.presence(folder) == .missing {
                made.append(folder)
                folder.deleteLastPathComponent()
            }
            try disk.makeFolder(directory)
            try disk.write(data, to: scratch)
            try disk.rename(scratch, to: file)
            known = (SHA256.hash(data: data), exact)
        } catch {
            // A full disk, a folder that cannot be made, or a file that cannot be written or renamed.
            try? disk.remove(scratch)
            return .failed
        }
        sync(isNew: isNew, made: made)
        published.value = .loaded(exact)
        return .saved(exact)
    }

    // The document is already in place, so a failure here does not undo the save (ADR-003, P3 step 5).
    private func sync(isNew: Bool, made: [URL]) {
        var folders = [directory]
        if isNew { folders.append(directory.deletingLastPathComponent()) }
        // A folder just made is an entry of the one above it, which has to reach the disk too.
        folders += made.dropFirst().map { $0.deletingLastPathComponent() }
        let synced = folders.map { disk.sync(folder: $0) }
        if synced.contains(false) { onSavedWithoutSync() }
    }

    // What the app writes at its first start: this year, every reminder on at 8pm, the widget not hidden.
    private func emptyLibrary() -> Library {
        let years = LibraryChecks.firstYears
        return Library(
            firstYear: min(max(clock.today().year, years.lowerBound), years.upperBound),
            settings: Settings(
                reminders: ReminderSettings(
                    midMonth: true,
                    monthEnd: true,
                    firstNudge: true,
                    time: LocalTime(hour: 20, minute: 0)!
                ),
                widgetHidden: false
            ),
            months: []
        )
    }

    private func deleteUnnamedPhotos() -> Int {
        guard case .loaded(let library) = read(), disk.sync(folder: directory),
            let names = disk.fileNames(in: photos)
        else { return 0 }
        // Bytes, because Swift calls some different strings equal.
        let named = Set(library.months.flatMap { $0.photos.map { Array("\($0.file).jpg".utf8) } })
        var deleted = 0
        for name in names where isPhotoName(name) && !named.contains(Array(name.utf8)) {
            let photo = photos.appending(path: name, directoryHint: .notDirectory)
            if (try? disk.remove(photo)) != nil { deleted += 1 }
        }
        return deleted
    }

    // 64 lower-case hex digits and ".jpg". Nothing else in the folder is touched.
    private func isPhotoName(_ name: String) -> Bool {
        let bytes = Array(name.utf8)
        return bytes.count == 68 && bytes.suffix(4).elementsEqual(".jpg".utf8)
            && bytes.prefix(64).allSatisfy { (0x30...0x39).contains($0) || (0x61...0x66).contains($0) }
    }
}
