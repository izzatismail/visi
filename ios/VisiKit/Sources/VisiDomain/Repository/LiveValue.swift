import Foundation

/// A value that can be read now and followed: what Android's `StateFlow` is there.
public protocol LiveValue<Value>: Sendable {
    associatedtype Value: Sendable

    var value: Value { get }

    /// Calls `changed` now and after every change, until the returned closure is called. It carries no value: the
    /// reader takes `value`, which is the latest, so readers never go back to an older one. It is called with no
    /// lock held, on the setter's thread, so calls from two setters may overlap, and one may still arrive just
    /// after the watch was stopped.
    func watch(_ changed: @escaping @Sendable () -> Void) -> @Sendable () -> Void
}

extension LiveValue {
    /// The value now, then the latest after each change. A reader that is slow misses those between.
    public var values: some AsyncSequence<Value, Never> & Sendable {
        let (changes, continuation) = AsyncStream.makeStream(of: Void.self, bufferingPolicy: .bufferingNewest(1))
        let stop = watch { continuation.yield() }
        continuation.onTermination = { _ in stop() }
        // Read when the reader asks, not when the value is set.
        return changes.map { _ in value }
    }
}

/// The side of a `LiveValue` that sets it. Its state is used only under its lock, and no watcher is ever called under
/// it: a stream takes locks of its own, which a reader that is being cancelled holds while it stops its watch.
public final class MutableLiveValue<Value: Sendable>: LiveValue, @unchecked Sendable {
    private let lock = NSLock()
    private var current: Value
    private var watchers: [Int: @Sendable () -> Void] = [:]
    private var lastWatcher = 0

    public init(_ value: Value) {
        current = value
    }

    public var value: Value {
        get { lock.withLock { current } }
        set { update { $0 = newValue } }
    }

    var watcherCount: Int {
        lock.withLock { watchers.count }
    }

    /// Every watcher hears of it, also when the value is left as it was.
    public func update(_ change: (inout Value) -> Void) {
        let watching = lock.withLock {
            change(&current)
            return Array(watchers.values)
        }
        for changed in watching { changed() }
    }

    /// Sets the value, and tells the watchers only when it differs from the one before.
    public func setIfChanged(_ value: Value) where Value: Equatable {
        let watching: [@Sendable () -> Void] = lock.withLock {
            guard value != current else { return [] }
            current = value
            return Array(watchers.values)
        }
        for changed in watching { changed() }
    }

    public func watch(_ changed: @escaping @Sendable () -> Void) -> @Sendable () -> Void {
        let id = lock.withLock {
            lastWatcher += 1
            watchers[lastWatcher] = changed
            return lastWatcher
        }
        // After it is in, so that no change falls between.
        changed()
        return { [self] in
            lock.withLock { watchers[id] = nil }
        }
    }
}
