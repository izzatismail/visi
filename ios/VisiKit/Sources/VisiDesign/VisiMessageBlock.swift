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
                // 200 wide as drawn; the full width at the largest text sizes.
                VisiButton(action.label, action: action.action)
                    .frame(maxWidth: textSize.isAccessibilitySize ? .infinity : 200)
            }
        }
        .multilineTextAlignment(.center)
        .padding(VisiSpace.m)
        .frame(maxWidth: .infinity)
        .onAppear { AccessibilityNotification.Announcement(title).post() }
    }
}
