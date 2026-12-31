import SwiftUI

/// One app text style as written in the design system: size and line height in points, and the weight.
public struct TextToken: Equatable, Sendable {
    public let size: Int
    public let line: Int
    public let weight: Int

    public init(_ size: Int, _ line: Int, _ weight: Int) {
        self.size = size
        self.line = line
        self.weight = weight
    }

    /// The app font file with this weight.
    var fontName: String {
        switch weight {
        case 700: "PlusJakartaSans-Bold"
        case 600: "PlusJakartaSans-SemiBold"
        case 500: "PlusJakartaSans-Medium"
        default: "PlusJakartaSans-Regular"
        }
    }
}

/// `text.*`
public enum VisiTextTokens {
    public static let display = TextToken(24, 30, 700)
    public static let goal = TextToken(18, 24, 600)
    public static let goalTile = TextToken(14, 18, 600)
    public static let title = TextToken(22, 28, 700)
    public static let heading = TextToken(18, 24, 600)
    public static let body = TextToken(16, 24, 400)
    public static let label = TextToken(14, 20, 600)
    public static let caption = TextToken(12, 16, 500)
}

public enum VisiTextStyle: CaseIterable, Sendable {
    case display, goal, goalTile, title, heading, body, label, caption

    public var token: TextToken {
        switch self {
        case .display: VisiTextTokens.display
        case .goal: VisiTextTokens.goal
        case .goalTile: VisiTextTokens.goalTile
        case .title: VisiTextTokens.title
        case .heading: VisiTextTokens.heading
        case .body: VisiTextTokens.body
        case .label: VisiTextTokens.label
        case .caption: VisiTextTokens.caption
        }
    }

    /// The system style whose text size steps this one follows.
    var relativeTo: Font.TextStyle {
        switch self {
        case .display, .title: .title2
        case .goal, .heading: .headline
        case .goalTile, .label: .subheadline
        case .body: .body
        case .caption: .caption
        }
    }
}

extension View {
    /// The app font at the style's size and line height, following the phone's text size (GEN-4).
    public func visiText(_ style: VisiTextStyle) -> some View {
        modifier(VisiTextModifier(style: style))
    }
}

private struct VisiTextModifier: ViewModifier {
    private let style: VisiTextStyle
    /// What the line height adds to the font's own, which is 1.2 times its size for Plus Jakarta Sans.
    @ScaledMetric private var extra: CGFloat

    init(style: VisiTextStyle) {
        self.style = style
        let added = CGFloat(style.token.line) - 1.2 * CGFloat(style.token.size)
        _extra = ScaledMetric(wrappedValue: max(0, added), relativeTo: style.relativeTo)
        VisiFonts.register()
    }

    func body(content: Content) -> some View {
        content
            .font(.custom(style.token.fontName, size: CGFloat(style.token.size), relativeTo: style.relativeTo))
            .lineSpacing(extra)
            .padding(.vertical, extra / 2)
    }
}
