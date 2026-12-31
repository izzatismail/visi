import SwiftUI

/// The switch's picture only, 52 by 32. It is not a control by itself: use `VisiSwitch`, or a switch row, which
/// is one target with its label.
struct SwitchTrack: View {
    let isOn: Bool
    let enabled: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Capsule()
            .fill(isOn ? VisiColor.primary : VisiColor.surface)
            .overlay(
                Capsule().strokeBorder(isOn ? VisiColor.primary : VisiColor.outline, lineWidth: VisiSize.cardBorder)
            )
            .overlay(alignment: .leading) {
                Circle()
                    .fill(isOn ? VisiColor.onPrimary : VisiColor.outline)
                    .frame(width: 24, height: 24)
                    .offset(x: isOn ? 24 : 4)
            }
            .frame(width: 52, height: 32)
            // Shown as the design system shows a disabled icon control.
            .opacity(enabled ? 1 : 0.38)
            // The knob moves towards the trailing edge when on, in either writing direction.
            .animation(VisiMotion.standard(reduceMotion: reduceMotion), value: isOn)
            .accessibilityHidden(true)
    }
}

/// A switch on its own. `label` is what VoiceOver calls it.
public struct VisiSwitch: View {
    private let label: String
    @Binding private var isOn: Bool
    private let enabled: Bool

    public init(_ label: String, isOn: Binding<Bool>, enabled: Bool = true) {
        self.label = label
        _isOn = isOn
        self.enabled = enabled
    }

    public var body: some View {
        Button {
            isOn.toggle()
        } label: {
            SwitchTrack(isOn: isOn, enabled: enabled)
                .frame(minHeight: VisiSize.touch)
                .contentShape(.rect)
        }
        .buttonStyle(VisiPressStyle())
        .disabled(!enabled)
        .accessibilityRepresentation {
            Toggle(label, isOn: $isOn).disabled(!enabled)
        }
    }
}
