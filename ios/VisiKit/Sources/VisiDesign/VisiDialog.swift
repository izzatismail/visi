import SwiftUI

/// The dimming behind a dialog, as drawn.
private let scrimOpacity = 0.45

extension View {
    /// A confirm dialog: a title, what happens, the confirming button and a way out, stacked. `destructive` draws
    /// the confirming button in the danger colour. `content` holds the choices of a choice dialog. A tap outside
    /// or the VoiceOver escape gesture does the same as the way out.
    public func visiDialog<Content: View>(
        isPresented: Binding<Bool>, title: String, message: String, confirm: VisiAction, dismiss: VisiAction,
        destructive: Bool = false, @ViewBuilder content: @escaping () -> Content = { EmptyView() }
    ) -> some View {
        let dialog = VisiDialog(
            title: title, message: message, confirm: confirm, dismiss: dismiss, destructive: destructive,
            content: content)
        #if os(iOS)
            // The system's own cover slides up; the dialog fades in instead.
            return fullScreenCover(isPresented: isPresented) {
                dialog.presentationBackground(.clear)
            }
            .transaction(value: isPresented.wrappedValue) { $0.disablesAnimations = true }
        #else
            return sheet(isPresented: isPresented) { dialog }
        #endif
    }
}

private struct VisiDialog<Content: View>: View {
    let title: String
    let message: String
    let confirm: VisiAction
    let dismiss: VisiAction
    let destructive: Bool
    @ViewBuilder let content: () -> Content
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Color.black.opacity(scrimOpacity)
                .ignoresSafeArea()
                .onTapGesture(perform: dismiss.action)
                .accessibilityHidden(true)
            ViewThatFits(in: .vertical) {
                card
                // Too tall for the screen, as at the largest text sizes: the card scrolls.
                ScrollView { card }
            }
            .background(VisiColor.surface, in: .rect(cornerRadius: 20))
            .clipShape(.rect(cornerRadius: 20))
            .frame(maxWidth: 560)
            .padding(.horizontal, VisiSpace.xl)
            .padding(.vertical, VisiSpace.m)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .accessibilityAction(.escape, dismiss.action)
        }
        .opacity(shown ? 1 : 0)
        .onAppear {
            withAnimation(VisiMotion.standard(reduceMotion: reduceMotion)) { shown = true }
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .visiText(.heading)
                .foregroundStyle(VisiColor.text)
                .accessibilityAddTraits(.isHeader)
            Text(message)
                .visiText(.body)
                .foregroundStyle(VisiColor.textMuted)
            content()
            VisiButton(
                confirm.label, style: destructive ? .destructive : .primary, minHeight: VisiSize.touch,
                action: confirm.action)
            VisiButton(dismiss.label, style: .text, minHeight: VisiSize.touch, action: dismiss.action)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, VisiSpace.l)
    }
}
