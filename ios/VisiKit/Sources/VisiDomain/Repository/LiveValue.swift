import Foundation

/// A value that can be read now and followed: what Android's `StateFlow` is there.
public protocol LiveValue<Value>: Sendable {
    associatedtype Value: Sendable

    var value: Value { get }

    /// Calls `changed` with the value now and after every change, until the returned closure is called. `changed`
    /// runs under the lock, so that it sees the values in order: it may only hand them on, not call back.
    func watch(_ changed: @escaping @Sendable (Value) -> Void) -> @Sendable () -> Void
}

extension LiveValue {
    /// The value now, then each later one. A reader that is slow gets the latest and misses those between.
    public var values: AsyncStream<Value> {
        let (stream, continuation) = AsyncStream.makeStream(of: Value.self, bufferingPolicy: .bufferingNewest(1))
        let stop = watch { continuation.yield($0) }
        continuation.onTermination = { _ in stop() }
        return stream
    }
}

/// The side of a `LiveValue` that sets it. Every use of its state is under its lock.
public final class MutableLiveValue<Value: Sendable>: LiveValue, @unchecked Sendable {
    private let lock = NSLock()
    private var current: Value
    private var watchers: [Int: @Sendable (Value) -> Void] = [:]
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
        lock.withLock {
            change(&current)
            for changed in watchers.values { changed(current) }
        }
    }

    /// Sets the value, and tells the watchers only when it differs from the one before.
    public func setIfChanged(_ value: Value) where Value: Equatable {
        lock.withLock {
            guard value != current else { return }
            current = value
            for changed in watchers.values { changed(current) }
        }
    }

    public func watch(_ changed: @escaping @Sendable (Value) -> Void) -> @Sendable () -> Void {
        let id = lock.withLock {
            lastWatcher += 1
            watchers[lastWatcher] = changed
            changed(current)
            return lastWatcher
        }
        return { [self] in
            lock.withLock { watchers[id] = nil }
        }
    }
}
