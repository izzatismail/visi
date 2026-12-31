import SwiftUI

/// Shows a press and nothing else, so a disabled control keeps the colours it is given.
struct VisiPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.7 : 1)
    }
}
