/// The stored library. Every change goes through one writer that outlives the screen asking for it.
public protocol LibraryRepository: Sendable {
    /// What was last read from the file or committed to it; nil before the first read. It never holds a change
    /// that was not saved. A refused or failed edit commits nothing, but an edit that finds no file, or cannot see
    /// whether there is one, reads first, and what that read finds is published, for example `missing`.
    var state: any LiveValue<LibraryState?> { get }

    /// The stored document, read and checked now. At the first start it is created, empty.
    func load() async throws -> LibraryState

    /// Applies `change` to the latest library and saves it. `change` runs in the writer, also when the caller has
    /// been cancelled meanwhile. A `change` that throws is a failed save.
    func edit(_ change: @Sendable (Library) throws -> Library) async throws -> SaveResult
}

/// The library was entered again from inside a backup, export, import, restore or Delete all, which could wait for
/// itself for ever. It is a mistake in the app.
public struct LibraryReentered: Error {
    public init() {}
}

/// What there is to show. Anything but `loaded` is "couldn't load", which is not the same as no user data.
public enum LibraryState: Equatable, Sendable {
    case loaded(Library)
    /// There is no document, although setup is done or there are photos.
    case missing
    /// The document is damaged, too large, from a newer version or breaks a rule.
    case rejected(LibraryCheck)
    /// The document could not be read or, at the first start, written. It may be fine.
    case readFailed
}

public enum SaveResult: Equatable, Sendable {
    /// The change is committed, or there was nothing to change. This is what is now stored.
    case saved(Library)
    /// The changed library breaks a rule. Nothing was written.
    case refused(LibraryCheck)
    /// The document could not be read or written. The stored document is as it was.
    case failed
}
