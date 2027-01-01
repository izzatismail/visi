import SwiftUI

/// `space.*`
public enum VisiSpace {
    public static let xs: CGFloat = 4
    public static let s: CGFloat = 8
    public static let m: CGFloat = 16
    public static let l: CGFloat = 24
    public static let xl: CGFloat = 32
    public static let gridGap: CGFloat = 4
}

/// `radius.*`. `radius.button` is "full": buttons and chips use a capsule.
public enum VisiRadius {
    public static let card: CGFloat = 12
    public static let widgetCard: CGFloat = 22
    public static let photo: CGFloat = 8
}

/// `size.*` and `elevation.card`
public enum VisiSize {
    public static let touch: CGFloat = 48
    public static let addButtonHeight: CGFloat = 56
    public static let addButtonMinWidth: CGFloat = 160
    public static let cardBorder: CGFloat = 1
}

/// `motion.standard`
public enum VisiMotion {
    public static let standardMillis = 250

    /// No animation when the phone asks for reduced motion.
    public static func standard(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeInOut(duration: Double(standardMillis) / 1000)
    }
}
