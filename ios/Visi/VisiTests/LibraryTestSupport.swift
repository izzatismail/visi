import Foundation
import Synchronization
import VisiDomain

@testable import Visi

/// A value that the store's closures, on other threads, can change.
nonisolated final class Box<Value: Sendable>: Sendable {
    private let stored: Mutex<Value>

    init(_ value: Value) { stored = Mutex(value) }

    var value: Value {
        get { stored.withLock { $0 } }
        set { stored.withLock { $0 = newValue } }
    }

    func update(_ change: (inout Value) -> Void) {
        stored.withLock { change(&$0) }
    }
}

/// Fires once; `wait` returns once it has.
nonisolated struct Signal: Sendable {
    private let stream: AsyncStream<Void>
    private let continuation: AsyncStream<Void>.Continuation

    init() { (stream, continuation) = AsyncStream.makeStream() }

    func fire() { continuation.finish() }

    func wait() async {
        for await _ in stream {}
    }
}

/// The real disk, with a stand-in for each failure (a full disk, a flush, a rename, a folder sync).
nonisolated struct FaultyDisk: LibraryDisk {
    let real = PosixDisk()
    let beforeWrite = Box<@Sendable () -> Void>({})
    let writeFails = Box(false)
    let flushFails = Box(false)
    let renameFails = Box(false)
    let syncWorks = Box(true)
    let synced = Box<[String]>([])
    /// Runs after the store has seen that a file is there.
    let afterPresence = Box<@Sendable (URL) -> Void>({ _ in })

    func presence(_ file: URL) -> FilePresence {
        let presence = real.presence(file)
        if presence == .present { afterPresence.value(file) }
        return presence
    }

    func read(_ file: URL, upTo limit: Int) throws -> Data { try real.read(file, upTo: limit) }

    func write(_ data: Data, to file: URL) throws {
        beforeWrite.value()
        if writeFails.value {
            // Half the file is there when the disk fills up.
            try real.write(data.prefix(data.count / 2), to: file)
            throw LibraryDiskError(code: ENOSPC)
        }
        try real.write(data, to: file)
        if flushFails.value { throw LibraryDiskError(code: EIO) }
    }

    func rename(_ file: URL, to target: URL) throws {
        if renameFails.value { throw LibraryDiskError(code: EIO) }
        try real.rename(file, to: target)
    }

    func sync(folder: URL) -> Bool {
        synced.update { $0.append(folder.lastPathComponent) }
        return syncWorks.value && real.sync(folder: folder)
    }

    func remove(_ file: URL) throws { try real.remove(file) }

    func makeFolder(_ folder: URL) throws { try real.makeFolder(folder) }

    func fileNames(in folder: URL) -> [String]? { real.fileNames(in: folder) }
}

nonisolated struct FixedClock: VisiDomain.Clock {
    var year = 2026

    func now() -> Date { Date(timeIntervalSince1970: 1_773_316_800) }

    func today() -> LocalDate { LocalDate(year: year, month: 3, day: 12)! }

    func untilTomorrow() -> Duration { .seconds(12 * 60 * 60) }
}

/// A folder of its own for one test, removed with it.
nonisolated final class TestFolder: Sendable {
    let root = FileManager.default.temporaryDirectory.appending(
        // A space, as in "Application Support", so a path that is percent-encoded would be found out.
        path: "library test-\(UUID().uuidString)", directoryHint: .isDirectory)

    init() throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    var directory: URL { root.appending(path: "library", directoryHint: .isDirectory) }
    var file: URL { directory.appending(path: "library.json", directoryHint: .notDirectory) }
    var scratch: URL { directory.appending(path: "library.json.tmp", directoryHint: .notDirectory) }
    var photos: URL { directory.appending(path: "photos", directoryHint: .isDirectory) }

    func exists(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
    }

    func bytes() throws -> Data { try Data(contentsOf: file) }

    func put(_ text: String, at url: URL) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url)
    }

    func photoFile(_ hash: String) throws -> URL {
        let photo = photos.appending(path: "\(hash).jpg", directoryHint: .notDirectory)
        try put("sample", at: photo)
        return photo
    }

    func setPermissions(_ permissions: Int, of url: URL) {
        try? FileManager.default.setAttributes(
            [.posixPermissions: permissions], ofItemAtPath: url.path(percentEncoded: false))
    }

    deinit {
        setPermissions(0o755, of: directory)
        setPermissions(0o755, of: photos)
        setPermissions(0o644, of: file)
        try? FileManager.default.removeItem(at: root)
    }
}
