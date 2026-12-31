import SwiftUI

extension View {
    /// A bottom sheet: the system's sheet in the app's colours, with a title and no drag handle. It is closed by a
    /// swipe down, a tap outside or the VoiceOver escape gesture, and its content scrolls at large text sizes.
    public func visiSheet<Content: View>(
        _ title: String, isPresented: Binding<Bool>, @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        sheet(isPresented: isPresented) {
            VisiSheetContent(title: title, content: content)
        }
    }
}

private struct VisiSheetContent<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content
    /// The sheet is as tall as what it holds; the system limits it to the screen.
    @State private var height: CGFloat = 320

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VisiSpace.s) {
                Text(title)
                    .visiText(.heading)
                    .foregroundStyle(VisiColor.text)
                    .accessibilityAddTraits(.isHeader)
                content()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, VisiSpace.m)
            .padding(.vertical, 20)
            .onGeometryChange(for: CGFloat.self) {
                $0.size.height
            } action: {
                height = $0
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.hidden)
        .presentationCornerRadius(24)
        .presentationBackground(VisiColor.surface)
    }
}
