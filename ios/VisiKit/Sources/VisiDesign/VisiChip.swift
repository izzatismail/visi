import SwiftUI

/// The shape and size every chip shares.
private struct ChipLabel<Content: View>: View {
    let fill: Color
    let border: Color
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(.horizontal, VisiSpace.m)
            .padding(.vertical, VisiSpace.s)
            .frame(minHeight: VisiSize.touch)
            .background(fill, in: .capsule)
            .overlay(Capsule().strokeBorder(border, lineWidth: VisiSize.cardBorder))
            .contentShape(.capsule)
    }
}

/// One choice of a set, such as a category. VoiceOver says whether it is selected.
public struct VisiChip: View {
    private let label: String
    private let selected: Bool
    private let action: () -> Void

    public init(_ label: String, selected: Bool, action: @escaping () -> Void) {
        self.label = label
        self.selected = selected
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            ChipLabel(
                fill: selected ? VisiColor.primary : .clear,
                border: selected ? VisiColor.primary : VisiColor.outline
            ) {
                Text(label)
                    .visiText(.label)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(selected ? VisiColor.onPrimary : VisiColor.text)
            }
        }
        .buttonStyle(VisiPressStyle())
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// A chip that does something when tapped, such as a note prompt.
public struct VisiPromptChip: View {
    private let label: String
    private let action: () -> Void

    public init(_ label: String, action: @escaping () -> Void) {
        self.label = label
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            ChipLabel(fill: .clear, border: VisiColor.outline) {
                Text(label)
                    .visiText(.label)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(VisiColor.text)
            }
        }
        .buttonStyle(VisiPressStyle())
    }
}

/// The month's result, or "Set result". All results look alike and are told apart by icon and word (REC-9).
public struct VisiResultChip: View {
    private let icon: VisiIconName
    private let label: String
    private let action: () -> Void

    public init(icon: VisiIconName, _ label: String, action: @escaping () -> Void) {
        self.icon = icon
        self.label = label
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            ChipLabel(fill: VisiColor.surface, border: VisiColor.outline) {
                HStack(spacing: VisiSpace.s) {
                    VisiIcon(icon, color: VisiColor.text)
                    Text(label).visiText(.label).foregroundStyle(VisiColor.text)
                }
            }
        }
        .buttonStyle(VisiPressStyle())
    }
}
