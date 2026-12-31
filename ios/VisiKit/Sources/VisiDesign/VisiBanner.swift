import SwiftUI

/// A button in a banner or dialog: its words and what it does.
public struct VisiAction {
    public let label: String
    public let action: () -> Void

    public init(_ label: String, action: @escaping () -> Void) {
        self.label = label
        self.action = action
    }
}

/// A message in the page, information or error, with its actions. A banner that can be dismissed has an action
/// for that, such as "Not now". VoiceOver announces the message when it appears.
public struct VisiBanner: View {
    private let message: String
    private let error: Bool
    private let actions: [VisiAction]

    public init(_ message: String, error: Bool = false, actions: [VisiAction] = []) {
        self.message = message
        self.error = error
        self.actions = actions
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: VisiSpace.xs) {
            Text(message)
                .visiText(.body)
                .foregroundStyle(VisiColor.text)
            if !actions.isEmpty {
                VisiFlow(spacing: VisiSpace.m, lineSpacing: 0) {
                    ForEach(actions.indices, id: \.self) { index in
                        Button(action: actions[index].action) {
                            Text(actions[index].label)
                                .visiText(.label)
                                .foregroundStyle(VisiColor.primary)
                                .padding(.horizontal, VisiSpace.xs)
                                .frame(minWidth: VisiSize.touch, minHeight: VisiSize.touch, alignment: .leading)
                                .contentShape(.rect)
                        }
                        .buttonStyle(VisiPressStyle())
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, VisiSpace.m)
        .padding(.vertical, 12)
        .background(VisiColor.surface, in: .rect(cornerRadius: VisiRadius.card))
        .overlay {
            RoundedRectangle(cornerRadius: VisiRadius.card)
                .strokeBorder(error ? VisiColor.danger : VisiColor.outline, lineWidth: VisiSize.cardBorder)
        }
        .onAppear { AccessibilityNotification.Announcement(message).post() }
    }
}
