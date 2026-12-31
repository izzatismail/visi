import CoreText
import Foundation

/// The shared font files (ADR-001). Only Plus Jakarta Sans is used on screens (GEN-8); the others are for videos
/// and month pictures.
public enum VisiFonts {
    /// Each file's name is also the font's PostScript name.
    public static let files = [
        "plus-jakarta-sans/PlusJakartaSans-Regular",
        "plus-jakarta-sans/PlusJakartaSans-Medium",
        "plus-jakarta-sans/PlusJakartaSans-SemiBold",
        "plus-jakarta-sans/PlusJakartaSans-Bold",
        "fraunces/Fraunces9pt-SemiBold",
        "space-grotesk/SpaceGrotesk-Medium",
        "space-grotesk/SpaceGrotesk-Bold",
    ]

    public static func url(for file: String) -> URL? {
        bundled("fonts/\(file).ttf")
    }

    /// A shared file in this package, named as in shared/checksums.sha256, or nil if it is not there.
    static func bundled(_ name: String) -> URL? {
        Bundle.module.url(forResource: name, withExtension: nil)
    }

    /// Registers every font for this process, once. Text styles do this before first use.
    @discardableResult
    public static func register() -> Bool { registered }

    private static let registered: Bool = files.reduce(true) { done, file in
        guard let url = url(for: file) else { return false }
        return CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil) && done
    }
}
