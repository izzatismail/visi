import Foundation
import VisiDomain

/// Wiring by hand (ADR-002): one container, created at start.
final class AppContainer {
    let getCurrentMonth = GetCurrentMonthUseCase(clock: DeviceClock())

    let library = LibraryStore(
        directory: .applicationSupportDirectory.appending(path: "library", directoryHint: .isDirectory),
        clock: DeviceClock(),
        // Nothing can finish setup yet. The build task that adds setup (B09) has to answer this from its state,
        // or a document missing after setup would be replaced by an empty one.
        setupDone: { false },
        onSavedWithoutSync: { reportSavedWithoutSync() },
        holdAwake: { await BackgroundTime.hold() }
    )

    private var opening: Task<Void, Never>?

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
}
