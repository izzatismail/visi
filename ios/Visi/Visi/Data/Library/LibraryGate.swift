import VisiDomain

/// Marks the work of a session or an exclusive run, also in the tasks it starts, except detached ones.
nonisolated enum LibrarySessionMark {
    @TaskLocal static var inside = false

    /// Nothing of the store may be entered again from inside one: it could wait for itself for ever, so it fails at
    /// once instead.
    static func checkOutside() throws {
        if inside { throw LibraryReentered() }
    }
}

/// The one lock of the library and its photo files (ADR-003, rule 6; ADR-006).
///
/// - An edit and the photo clean-up are let in one at a time.
/// - A backup, export or import is a session: edits go on beside it, and clean-up does not run while there is one.
/// - A restore or Delete all is exclusive: it stops a running backup, waits for the other sessions to end, and holds
///   every new edit, session and clean-up until it is done.
actor LibraryGate {
    // Held by whoever is let in next: briefly by a new session, for its whole run by an edit or an exclusive one.
    private var held = false
    private var waiting: [CheckedContinuation<Void, Never>] = []

    private var sessions = 0
    private var sessionsEnded: CheckedContinuation<Void, Never>?
    private var backups: [Int: @Sendable () -> Void] = [:]
    private var lastBackup = 0

    /// Lets one caller in, in the order they asked. Pair with `unlock`.
    func lock() async {
        guard held else {
            held = true
            return
        }
        await withCheckedContinuation { waiting.append($0) }
    }

    func unlock() {
        // Handed straight to the next in line, so nothing slips in between.
        if waiting.isEmpty { held = false } else { waiting.removeFirst().resume() }
    }

    func startSession() async {
        await lock()
        sessions += 1
        unlock()
    }

    func endSession() {
        sessions -= 1
        if sessions == 0 {
            sessionsEnded?.resume()
            sessionsEnded = nil
        }
    }

    /// Starts `work` as a session that `lockExclusively` cancels. The caller ends it with `endBackup` once the task
    /// has ended.
    func startBackup<Value: Sendable>(
        _ work: @escaping @Sendable () async throws -> Value
    ) async -> (id: Int, task: Task<Value, any Error>) {
        await lock()
        lastBackup += 1
        let task = Task { try await work() }
        backups[lastBackup] = { task.cancel() }
        sessions += 1
        unlock()
        return (lastBackup, task)
    }

    func endBackup(_ id: Int) {
        backups[id] = nil
        endSession()
    }

    /// Cancels the backups, waits until no session is left, and holds everyone else until `unlock`.
    func lockExclusively() async {
        await lock()
        for cancel in backups.values { cancel() }
        if sessions > 0 { await withCheckedContinuation { sessionsEnded = $0 } }
    }

    var hasSessions: Bool { sessions > 0 }
}
