import SwiftUI

#if canImport(UIKit)
    import UIKit
#endif

/// The dimming behind a sheet or dialog, as drawn.
let visiScrimOpacity = 0.45

extension View {
    /// A bottom sheet, flush with the left, right and bottom edges, with a title and no drag handle (APR-067). It is
    /// closed by a swipe down, a tap outside or the VoiceOver escape gesture, and its content scrolls when it is
    /// taller than the screen. The system's sheet is not used because it floats inside the screen's edges.
    public func visiSheet<Content: View>(
        _ title: String, isPresented: Binding<Bool>, @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        modifier(VisiSheetPresenter(title: title, isPresented: isPresented, sheet: content))
    }
}

/// Keeps a clear cover over the screen while the sheet is open or still sliding out.
private struct VisiSheetPresenter<Sheet: View>: ViewModifier {
    let title: String
    @Binding var isPresented: Bool
    let sheet: () -> Sheet
    @State private var covering = false

    func body(content: Content) -> some View {
        #if os(iOS)
            content
                .fullScreenCover(isPresented: system) {
                    VisiSheetScreen(title: title, isPresented: $isPresented, content: sheet) { cover(false) }
                        .presentationBackground(.clear)
                }
                .onChange(of: isPresented, initial: true) { _, open in
                    if open { cover(true) }
                }
        #else
            content.sheet(isPresented: $isPresented) { sheet() }
        #endif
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

    /// The cover itself appears and goes at once; the sheet inside it does the sliding.
    private func cover(_ shown: Bool) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { covering = shown }
    }
}

#if os(iOS)
    private struct VisiSheetScreen<Content: View>: View {
        let title: String
        @Binding var isPresented: Bool
        @ViewBuilder let content: () -> Content
        let closed: () -> Void

        @State private var shown = false
        /// How far a swipe has pulled the sheet down.
        @State private var pulled: CGFloat = 0
        @State private var contentHeight: CGFloat = 0
        @State private var panelHeight: CGFloat = 0
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        private let corners = UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24)

        var body: some View {
            GeometryReader { screen in
                ZStack(alignment: .bottom) {
                    Color.black
                        .opacity(shown ? visiScrimOpacity * (1 - min(1, pulled / max(1, panelHeight))) : 0)
                        .ignoresSafeArea()
                        .onTapGesture { isPresented = false }
                        .accessibilityHidden(true)
                    panel
                        // A strip above the sheet always stays free to tap.
                        .padding(.top, VisiSize.touch)
                        .offset(y: shown ? pulled : screen.size.height + screen.safeAreaInsets.bottom)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            }
            .onAppear { slide(isPresented) }
            .onChange(of: isPresented) { _, open in slide(open) }
        }

        private var panel: some View {
            // Always a scroll view, so that what it holds keeps its state when the space changes, as with a keyboard.
            ScrollView {
                VStack(alignment: .leading, spacing: VisiSpace.s) {
                    Text(title)
                        .visiText(.heading)
                        .foregroundStyle(VisiColor.text)
                        .accessibilityAddTraits(.isHeader)
                    content()
                }
                .frame(maxWidth: 560, alignment: .leading)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, VisiSpace.m)
                .padding(.vertical, 20)
                .onGeometryChange(for: CGFloat.self) {
                    $0.size.height
                } action: {
                    contentHeight = $0
                }
                // On what the sheet holds, inside the scroll view whose scrolling it has to work with.
                .contentShape(.rect)
                .gesture(
                    SheetPull {
                        pulled = $0
                    } ended: {
                        release(distance: $0, speed: $1)
                    })
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxHeight: contentHeight)
            .clipShape(corners)
            // The colour runs under the home indicator; the content stays above it.
            .background { corners.fill(VisiColor.surface).ignoresSafeArea(edges: .bottom) }
            // As wide as Android's sheet at most, centred on wider screens.
            .frame(maxWidth: 640)
            .onGeometryChange(for: CGFloat.self) {
                $0.size.height
            } action: {
                panelHeight = $0
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(title)
            .accessibilityAddTraits(.isModal)
            .accessibilityAction(.escape) { isPresented = false }
        }

        private var animation: Animation? { VisiMotion.standard(reduceMotion: reduceMotion) }

        private func slide(_ open: Bool) {
            guard let animation else {
                shown = open
                if !open { closed() }
                return
            }
            withAnimation(animation) {
                shown = open
                if open { pulled = 0 }
            } completion: {
                // Not if it was opened again while sliding out.
                if !isPresented { closed() }
            }
        }

        private func release(distance: CGFloat, speed: CGFloat) {
            if distance > panelHeight / 3 || (distance > 0 && speed > 800) {
                isPresented = false
            } else {
                withAnimation(animation) { pulled = 0 }
            }
        }
    }

    /// A downward pull on the sheet. It works together with the sheet's own scrolling: content that is scrolled
    /// down scrolls back first, and only then does the sheet move.
    private struct SheetPull: UIGestureRecognizerRepresentable {
        let moved: (CGFloat) -> Void
        let ended: (CGFloat, CGFloat) -> Void

        final class Coordinator: NSObject, UIGestureRecognizerDelegate {
            /// The scroll views under the finger: the sheet's own, and any inside it, such as a text field.
            let scrollViews = NSHashTable<UIScrollView>.weakObjects()
            /// The finger's position when the sheet started to move.
            var origin: CGFloat = 0
            var distance: CGFloat = 0

            /// The first finger down starts a new touch: the scroll views of earlier ones are forgotten. This comes
            /// before the new touch's scroll views are asked about.
            func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
                if gestureRecognizer.numberOfTouches == 0 { scrollViews.removeAllObjects() }
                return true
            }

            func gestureRecognizer(
                _ gestureRecognizer: UIGestureRecognizer,
                shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
            ) -> Bool {
                guard let scrollView = other.view as? UIScrollView else { return false }
                scrollViews.add(scrollView)
                return true
            }
        }

        func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

        func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
            let pan = UIPanGestureRecognizer()
            pan.delegate = context.coordinator
            return pan
        }

        func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
            let state = context.coordinator
            // In the window's coordinates, which do not move with the sheet.
            let position = pan.translation(in: nil).y
            switch pan.state {
            case .began, .changed:
                if pan.state == .began {
                    state.origin = 0
                    state.distance = 0
                }
                let scrollViews = state.scrollViews.allObjects
                if state.distance == 0
                    && scrollViews.contains(where: { $0.contentOffset.y > -$0.adjustedContentInset.top + 0.5 })
                {
                    state.origin = position
                    return
                }
                if position > state.origin {
                    for scrollView in scrollViews { scrollView.contentOffset.y = -scrollView.adjustedContentInset.top }
                }
                state.distance = max(0, position - state.origin)
                moved(state.distance)
            case .ended:
                ended(state.distance, pan.velocity(in: nil).y)
            default:
                ended(0, 0)
            }
        }
    }
#endif
