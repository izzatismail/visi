import SwiftUI

// What sheets and dialogs share to get on and off the screen. Each is drawn in a clear full-screen cover, and the
// system loses one that is asked for while another is still up. So they take turns: the next cover is presented
// only once the one before it has gone.

extension View {
    /// Goes on the content of each window, so that the sheets and dialogs of one window do not wait for another's.
    public func visiCoverRoot() -> some View {
        modifier(VisiCoverRoot())
    }
}

/// Whose turn it is to cover one window, or one cover, for what is opened from inside it.
@MainActor @Observable
final class VisiCoverQueue {
    /// For views with no `visiCoverRoot` above them, as in previews.
    static let shared = VisiCoverQueue()

    /// Held weakly, so that a view that leaves the screen with its cover up does not block the next one.
    private(set) weak var holder: VisiCoverTurn?

    /// Takes the turn if nobody has it, also not this caller, whose cover is then still on its way out.
    func take(_ turn: VisiCoverTurn) -> Bool {
        guard holder == nil else { return false }
        holder = turn
        return true
    }

    func release(_ turn: VisiCoverTurn) {
        if holder === turn { holder = nil }
    }
}

final class VisiCoverTurn {}

extension EnvironmentValues {
    @Entry var visiCoverQueue: VisiCoverQueue?
}

private struct VisiCoverRoot: ViewModifier {
    @State private var queue = VisiCoverQueue()

    func body(content: Content) -> some View {
        content.environment(\.visiCoverQueue, queue)
    }
}

#if os(iOS)
    /// Keeps a clear cover over the screen while `isPresented` is true, when it is its turn.
    struct VisiCover<Screen: View>: ViewModifier {
        @Binding var isPresented: Bool
        /// Whether the screen calls `closed` once it has animated out. Otherwise the cover goes at once.
        let closesItself: Bool
        @ViewBuilder let screen: (_ closed: @escaping () -> Void) -> Screen

        @State private var covering = false
        @State private var turn = VisiCoverTurn()
        @State private var inside = VisiCoverQueue()
        @Environment(\.visiCoverQueue) private var above

        private var queue: VisiCoverQueue { above ?? .shared }

        func body(content: Content) -> some View {
            content
                .fullScreenCover(isPresented: system, onDismiss: { queue.release(turn) }) {
                    screen { cover(false) }
                        .presentationBackground(.clear)
                        .environment(\.visiCoverQueue, inside)
                }
                .onChange(of: isPresented, initial: true) { _, open in
                    if open {
                        present()
                    } else if !closesItself {
                        cover(false)
                    }
                }
                .onChange(of: queue.holder == nil) { _, free in
                    if free && isPresented { present() }
                }
        }

        /// The system writes here only when it takes the cover down itself, as for `dismiss()` inside it.
        private var system: Binding<Bool> {
            Binding {
                covering
            } set: { shown in
                guard !shown, covering else { return }
                covering = false
                isPresented = false
            }
        }

        private func present() {
            if !covering && queue.take(turn) { cover(true) }
        }

        /// The cover itself appears and goes at once; what is inside it does the animating.
        private func cover(_ shown: Bool) {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) { covering = shown }
        }
    }
#endif
