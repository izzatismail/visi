import SwiftUI

/// An empty or failed state: art, a title, what it means, and one action such as "Try again".
public struct VisiMessageBlock: View {
    private let title: String
    private let message: String?
    private let motif: Motif
    private let action: VisiAction?
    @Environment(\.dynamicTypeSize) private var textSize

    public init(_ title: String, message: String? = nil, motif: Motif = .neutral, action: VisiAction? = nil) {
        self.title = title
        self.message = message
        self.motif = motif
        self.action = action
    }

    public var body: some View {
        VStack(spacing: 12) {
            CategoryArt(motif, size: 72)
            Text(title)
                .visiText(.heading)
                .foregroundStyle(VisiColor.text)
            if let message {
                Text(message)
                    .visiText(.body)
                    .foregroundStyle(VisiColor.textMuted)
            }
            if let action {
                // 200 wide as drawn, wider for a longer label; the full width at the largest text sizes.
                let button = VisiButton(action.label, action: action.action)
                if textSize.isAccessibilitySize {
                    button
                } else {
                    AtLeastWide(width: 200) { button }
                }
            }
        }
        .multilineTextAlignment(.center)
        .padding(VisiSpace.m)
        .frame(maxWidth: .infinity)
        .onAppear { AccessibilityNotification.Announcement(title).post() }
    }
}

/// Its view at the view's own width, but at least `width` and never more than there is room for.
private struct AtLeastWide: Layout {
    let width: CGFloat

    private func proposal(_ available: ProposedViewSize, _ view: LayoutSubview) -> ProposedViewSize {
        let wanted = max(width, view.sizeThatFits(.unspecified).width)
        return ProposedViewSize(width: min(wanted, available.width ?? wanted), height: nil)
    }

    func sizeThatFits(proposal available: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        subviews.first.map { $0.sizeThatFits(proposal(available, $0)) } ?? .zero
    }

    func placeSubviews(in bounds: CGRect, proposal available: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: proposal(available, subviews[0]))
    }
}
