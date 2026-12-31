import SwiftUI

private let rowHeight: CGFloat = 56

/// A row's words, with what belongs at its end. With `stacks`, that goes below the words at the largest text sizes,
/// so that long words are not broken in a narrow column.
private struct RowContent<Trailing: View>: View {
    let label: String
    let hint: String?
    var destructive = false
    var stacks = false
    @ViewBuilder let trailing: Trailing
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let stacked = stacks && textSize.isAccessibilitySize
        let layout =
            stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: VisiSpace.s))
            : AnyLayout(HStackLayout(spacing: VisiSpace.m))
        layout {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .visiText(.body)
                    .foregroundStyle(destructive ? VisiColor.danger : VisiColor.text)
                if let hint {
                    Text(hint).visiText(.caption).foregroundStyle(VisiColor.textMuted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            trailing
        }
        .multilineTextAlignment(.leading)
        .padding(.horizontal, VisiSpace.m)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, minHeight: rowHeight, alignment: .leading)
        .background(VisiColor.surface, in: .rect(cornerRadius: VisiRadius.card))
        .contentShape(.rect(cornerRadius: VisiRadius.card))
    }
}

/// A row that opens something. When disabled it has no chevron, and `hint` says why.
public struct VisiLinkRow: View {
    private let label: String
    private let hint: String?
    private let enabled: Bool
    private let destructive: Bool
    private let action: () -> Void

    public init(
        _ label: String, hint: String? = nil, enabled: Bool = true, destructive: Bool = false,
        action: @escaping () -> Void
    ) {
        self.label = label
        self.hint = hint
        self.enabled = enabled
        self.destructive = destructive
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            RowContent(label: label, hint: hint, destructive: destructive) {
                if enabled {
                    VisiIcon(.right, color: VisiColor.text).flipsForRightToLeftLayoutDirection(true)
                }
            }
        }
        .buttonStyle(VisiPressStyle())
        .disabled(!enabled)
    }
}

/// A label with its current value, such as "Time, 8:00 pm". Tappable when `action` is given.
public struct VisiValueRow: View {
    private let label: String
    private let value: String
    private let hint: String?
    private let action: (() -> Void)?

    public init(_ label: String, value: String, hint: String? = nil, action: (() -> Void)? = nil) {
        self.label = label
        self.value = value
        self.hint = hint
        self.action = action
    }

    public var body: some View {
        let row = RowContent(label: label, hint: hint, stacks: true) {
            Text(value).visiText(.label).foregroundStyle(VisiColor.textMuted)
        }
        if let action {
            Button(action: action) { row }.buttonStyle(VisiPressStyle())
        } else {
            row.accessibilityElement(children: .combine)
        }
    }
}

/// A setting that is on or off. The whole row is the switch, so VoiceOver reads one control.
public struct VisiSwitchRow: View {
    private let label: String
    @Binding private var isOn: Bool
    private let hint: String?
    private let enabled: Bool

    public init(_ label: String, isOn: Binding<Bool>, hint: String? = nil, enabled: Bool = true) {
        self.label = label
        _isOn = isOn
        self.hint = hint
        self.enabled = enabled
    }

    public var body: some View {
        Button {
            isOn.toggle()
        } label: {
            RowContent(label: label, hint: hint, stacks: true) {
                SwitchTrack(isOn: isOn, enabled: enabled)
            }
        }
        .buttonStyle(VisiPressStyle())
        .disabled(!enabled)
        .accessibilityRepresentation {
            Toggle(isOn: $isOn) {
                Text(label)
                if let hint { Text(hint) }
            }
            .disabled(!enabled)
        }
    }
}

/// A note in the month's list: its date and its text.
public struct VisiNoteRow: View {
    private let date: String
    private let text: String
    private let action: () -> Void
    @Environment(\.dynamicTypeSize) private var textSize

    public init(date: String, text: String, action: @escaping () -> Void) {
        self.date = date
        self.text = text
        self.action = action
    }

    public var body: some View {
        let layout =
            textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: VisiSpace.xs))
            : AnyLayout(HStackLayout(spacing: 12))
        Button(action: action) {
            layout {
                Text(date).visiText(.caption).foregroundStyle(VisiColor.textMuted)
                Text(text)
                    .visiText(.body)
                    .foregroundStyle(VisiColor.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .multilineTextAlignment(.leading)
            .padding(VisiSpace.m)
            .frame(maxWidth: .infinity, minHeight: rowHeight, alignment: .leading)
            .background(VisiColor.surface, in: .rect(cornerRadius: VisiRadius.card))
            .contentShape(.rect(cornerRadius: VisiRadius.card))
        }
        .buttonStyle(VisiPressStyle())
    }
}
