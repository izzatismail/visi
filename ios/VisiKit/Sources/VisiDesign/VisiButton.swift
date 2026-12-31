import SwiftUI

public enum VisiButtonStyle: Sendable {
    case primary, secondary, text, destructive
}

/// A button. `disabledReason` shows above a disabled button and is read with it. While `working` the button keeps
/// its colours, shows a spinner beside its words (for example "Saving…") and does nothing when tapped.
public struct VisiButton: View {
    /// Buttons are 52 high on screens and 48 in dialogs, as drawn.
    public static let height: CGFloat = 52

    private let title: String
    private let style: VisiButtonStyle
    private let enabled: Bool
    private let disabledReason: String?
    private let working: Bool
    private let minHeight: CGFloat
    private let action: () -> Void

    public init(
        _ title: String, style: VisiButtonStyle = .primary, enabled: Bool = true, disabledReason: String? = nil,
        working: Bool = false, minHeight: CGFloat = VisiButton.height, action: @escaping () -> Void
    ) {
        self.title = title
        self.style = style
        self.enabled = enabled
        self.disabledReason = disabledReason
        self.working = working
        self.minHeight = minHeight
        self.action = action
    }

    private var content: Color {
        switch style {
        case .primary: VisiColor.onPrimary
        case .secondary: VisiColor.text
        case .text: VisiColor.primary
        case .destructive: VisiColor.danger
        }
    }

    private var border: Color? {
        switch style {
        case .secondary: VisiColor.outline
        case .destructive: VisiColor.danger
        case .primary, .text: nil
        }
    }

    public var body: some View {
        // A disabled button: slot fill, muted label, no border and no change of opacity.
        let off = !enabled && !working
        let reason = enabled ? nil : disabledReason
        let label = off ? VisiColor.textMuted : content
        VStack(spacing: VisiSpace.s) {
            if let reason {
                // VoiceOver reads the reason with the button, so not a second time here.
                Text(reason)
                    .visiText(.caption)
                    .foregroundStyle(VisiColor.textMuted)
                    .multilineTextAlignment(.center)
                    .accessibilityHidden(true)
            }
            Button(action: action) {
                HStack(spacing: VisiSpace.s) {
                    if working {
                        // The words beside it say what is happening.
                        ProgressView()
                            .controlSize(.small)
                            .tint(label)
                            .accessibilityHidden(true)
                    }
                    Text(title)
                        .visiText(.label)
                        .multilineTextAlignment(.center)
                }
                .foregroundStyle(label)
                .padding(.horizontal, VisiSpace.m)
                .padding(.vertical, VisiSpace.s)
                .frame(maxWidth: .infinity, minHeight: minHeight)
                .background(off ? VisiColor.slot : style == .primary ? VisiColor.primary : .clear, in: .capsule)
                .overlay {
                    if let border, !off {
                        Capsule().strokeBorder(border, lineWidth: VisiSize.cardBorder)
                    }
                }
                .contentShape(.capsule)
            }
            .buttonStyle(VisiPressStyle())
            .disabled(!enabled || working)
            .accessibilityValue(reason ?? "")
        }
    }
}

/// The pinned Add button: 56 high, with a plus.
public struct VisiAddButton: View {
    private let title: String
    private let action: () -> Void

    public init(_ title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: VisiSpace.s) {
                VisiIcon(.plus, color: VisiColor.onPrimary)
                Text(title).visiText(.label)
            }
            .foregroundStyle(VisiColor.onPrimary)
            .padding(.horizontal, VisiSpace.l)
            .padding(.vertical, VisiSpace.s)
            // 200 wide as drawn, and never narrower than the design system's minimum.
            .frame(minWidth: max(200, VisiSize.addButtonMinWidth), minHeight: VisiSize.addButtonHeight)
            .background(VisiColor.primary, in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(VisiPressStyle())
    }
}
