import SwiftUI

#if canImport(UIKit)
    import UIKit
#endif

/// The app colour tokens of docs/02-design/DESIGN-SYSTEM.md for one mode, as 0xRRGGBB.
public struct VisiColorValues: Sendable {
    public let background: UInt32
    public let surface: UInt32
    public let text: UInt32
    public let textMuted: UInt32
    public let primary: UInt32
    public let onPrimary: UInt32
    public let outline: UInt32
    public let danger: UInt32
    public let slot: UInt32
    public let onSlot: UInt32
    public let slotArt: UInt32
    public let slotLight: UInt32

    public static let light = VisiColorValues(
        background: 0xFAFAF8, surface: 0xFFFFFF, text: 0x1B1B1F, textMuted: 0x5C5C66,
        primary: 0x2F4BC7, onPrimary: 0xFFFFFF, outline: 0x80808A, danger: 0xB3261E,
        slot: 0xECECE8, onSlot: 0x4A4A53, slotArt: 0xD3D3CF, slotLight: 0xF9F9F7)

    public static let dark = VisiColorValues(
        background: 0x121316, surface: 0x1E2025, text: 0xF2F2F5, textMuted: 0xB4B6C0,
        primary: 0xA9B8FF, onPrimary: 0x14205C, outline: 0x7E808C, danger: 0xFFB4AB,
        slot: 0x2A2D34, onSlot: 0xCBCDD6, slotArt: 0x3B3F49, slotLight: 0x474B56)
}

/// The colour tokens as colours that follow the phone's light or dark setting, with no setting in the app (THM-7).
public enum VisiColor {
    public static let background = adaptive(\.background)
    public static let surface = adaptive(\.surface)
    public static let text = adaptive(\.text)
    public static let textMuted = adaptive(\.textMuted)
    public static let primary = adaptive(\.primary)
    public static let onPrimary = adaptive(\.onPrimary)
    public static let outline = adaptive(\.outline)
    public static let danger = adaptive(\.danger)
    public static let slot = adaptive(\.slot)
    public static let onSlot = adaptive(\.onSlot)
    public static let slotArt = adaptive(\.slotArt)
    public static let slotLight = adaptive(\.slotLight)

    private static func adaptive(_ token: KeyPath<VisiColorValues, UInt32>) -> Color {
        let light = VisiColorValues.light[keyPath: token]
        let dark = VisiColorValues.dark[keyPath: token]
        #if canImport(UIKit)
            return Color(uiColor: UIColor { UIColor(rgb: $0.userInterfaceStyle == .dark ? dark : light) })
        #else
            // Only for `swift test` on the Mac, where no screen is drawn.
            return Color(
                .sRGB, red: Double(light >> 16 & 0xFF) / 255, green: Double(light >> 8 & 0xFF) / 255,
                blue: Double(light & 0xFF) / 255)
        #endif
    }
}

#if canImport(UIKit)
    extension UIColor {
        fileprivate convenience init(rgb: UInt32) {
            self.init(
                red: CGFloat(rgb >> 16 & 0xFF) / 255, green: CGFloat(rgb >> 8 & 0xFF) / 255,
                blue: CGFloat(rgb & 0xFF) / 255, alpha: 1)
        }
    }
#endif
