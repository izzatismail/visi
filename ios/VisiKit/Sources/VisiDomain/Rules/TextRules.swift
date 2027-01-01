import Foundation

/// Cleaning, counting and trimming text (ADR-004). The cases in `shared/fixtures/text` hold both apps to the same
/// results. It works on Unicode scalars: a `Character` can hold a space together with a mark that follows it.
public enum TextRules {
    public static let goalLimit = 80
    public static let highlightLimit = 80
    public static let messageLimit = 80
    public static let noteLimit = 500

    /// The fixed list of spaces, as in shared/fixtures/text/spaces.json: Unicode's White_Space characters.
    public static func isSpace(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x0009...0x000D, 0x0020, 0x0085, 0x00A0, 0x1680, 0x2000...0x200A, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000:
            true
        default: false
        }
    }

    /// True when `text` is empty or holds only spaces and line breaks.
    public static func isBlank(_ text: String) -> Bool {
        text.unicodeScalars.allSatisfy(isSpace)
    }

    /// Each line break or tab becomes one space.
    public static func lineBreaksToSpaces(_ text: String) -> String {
        replacingBreaks(in: text, with: " ")
    }

    /// A single-line field: a goal, a highlight line or the message to yourself. Ends are not trimmed.
    public static func cleanLine(_ text: String) -> String {
        normalise(lineBreaksToSpaces(text))
    }

    /// A note: line breaks are kept, each as one line feed. Ends are not trimmed.
    public static func cleanNote(_ text: String) -> String {
        normalise(replacingBreaks(in: text, with: "\n"))
    }

    /// A single-line field as it is stored.
    public static func storedLine(_ text: String) -> String {
        trimSpaces(cleanLine(text).unicodeScalars[...])
    }

    /// A note as it is stored.
    public static func storedNote(_ text: String) -> String {
        trimSpaces(cleanNote(text).unicodeScalars[...])
    }

    /// Text from UTF-16, without its unpaired surrogates, for use where raw UTF-16 comes in. A `String` cannot hold
    /// one: typed text that has already reached the app as a `String` holds U+FFFD in its place, which stays and
    /// counts as 1. ADR-004 accepts that difference from Android.
    public static func string(fromUTF16 units: [UInt16]) -> String {
        var scalars = String.UnicodeScalarView()
        var decoder = UTF16()
        var input = units.makeIterator()
        while true {
            switch decoder.decode(&input) {
            case .scalarValue(let scalar): scalars.append(scalar)
            case .error: continue
            case .emptyInput: return String(scalars)
            }
        }
    }

    /// The length in Unicode code points. A CR LF pair is one line break, so it counts as 1.
    public static func count(_ text: String) -> Int {
        var count = 0
        var previous: Unicode.Scalar?
        for scalar in text.unicodeScalars {
            if !(previous == "\r" && scalar == "\n") { count += 1 }
            previous = scalar
        }
        return count
    }

    public static func fits(_ text: String, limit: Int) -> Bool {
        count(text) <= limit
    }

    /// The longest start of `text` that fits `limit` and ends between two visible characters: what a paste that is
    /// too long keeps. The cut may differ slightly between phones, because the system finds the characters.
    public static func cut(_ text: String, limit: Int) -> String {
        var total = 0
        var end = text.startIndex
        while end < text.endIndex {
            total += count(String(text[end]))
            if total > limit { break }
            end = text.index(after: end)
        }
        return String(text[..<end])
    }

    /// The start of a long note as a highlight line: the most whole words that fit (D42). No "…" is added.
    public static func highlightLine(_ note: String) -> String {
        let line = storedLine(note)
        if fits(line, limit: highlightLimit) { return line }
        let scalars = Array(line.unicodeScalars)
        // A space at index i leaves i code points before it.
        if let lastSpace = (1...highlightLimit).reversed().first(where: { isSpace(scalars[$0]) }) {
            return trimSpaces(scalars[..<lastSpace])
        }
        return cut(line, limit: highlightLimit)
    }

    private static func trimSpaces<Scalars: BidirectionalCollection>(_ scalars: Scalars) -> String
    where Scalars.Element == Unicode.Scalar {
        guard let first = scalars.firstIndex(where: { !isSpace($0) }),
            let last = scalars.lastIndex(where: { !isSpace($0) })
        else { return "" }
        var trimmed = String.UnicodeScalarView()
        trimmed.append(contentsOf: scalars[first...last])
        return String(trimmed)
    }

    /// Replaces each line break and tab. A CR LF pair is one line break.
    private static func replacingBreaks(in text: String, with replacement: Unicode.Scalar) -> String {
        var result = String.UnicodeScalarView()
        var previous: Unicode.Scalar?
        for scalar in text.unicodeScalars {
            switch scalar {
            case "\n" where previous == "\r": break
            case "\n", "\u{B}", "\u{C}", "\r", "\u{85}", "\u{2028}", "\u{2029}": result.append(replacement)
            case "\t": result.append(" ")
            default: result.append(scalar)
            }
            previous = scalar
        }
        return String(result)
    }

    /// Drops control characters, then composes (NFC). A line feed left here is wanted.
    private static func normalise(_ text: String) -> String {
        var kept = String.UnicodeScalarView()
        kept.append(contentsOf: text.unicodeScalars.filter { $0 == "\n" || !isControl($0) })
        return String(kept).precomposedStringWithCanonicalMapping
    }

    static func isControl(_ scalar: Unicode.Scalar) -> Bool {
        scalar.properties.generalCategory == .control
    }
}
