import UIKit

/// Asks the system for time to finish a save when the app is left (ADR-003, P2).
enum BackgroundTime {
    private final class Request {
        var id = UIBackgroundTaskIdentifier.invalid

        func end() {
            guard id != .invalid else { return }
            UIApplication.shared.endBackgroundTask(id)
            id = .invalid
        }
    }

    /// Returns what gives the time back.
    static func hold() -> @Sendable () async -> Void {
        let request = Request()
        request.id = UIApplication.shared.beginBackgroundTask(withName: "library") { request.end() }
        return { await request.end() }
    }
}
