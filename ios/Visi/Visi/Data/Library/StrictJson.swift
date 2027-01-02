import Foundation
import VisiDomain

/// Which keys an object may hold and which numbers are whole ones. `Codable` skips a key it does not know and
/// takes 1.0 for 1, so the strict check looks for both while it reads.
nonisolated indirect enum JsonShape: Sendable {
    case any
    case wholeNumber
    /// A number that may have a fraction and an exponent.
    case decimal
    /// The keys are UTF-8, so they are compared code point by code point.
    case object([[UInt8]: JsonShape])
    case list(JsonShape)
}

/// The strict check of DATA-FORMAT.md: size, UTF-8, the JSON grammar, nesting depth, repeated keys, unpaired
/// surrogates and numbers out of range. It goes over the bytes once and keeps only the keys of the objects it is
/// inside.
nonisolated enum StrictJson {
    static let maxBytes = 32 * 1024 * 1024
    static let maxDepth = 16

    struct Report {
        /// The version header of the outer object: `format` when it is text, `version` when it is a number, as
        /// written.
        var format: [UInt8]?
        var version: [UInt8]?
        /// False when there is a key the shape does not have, or a fraction or exponent where it wants a whole
        /// number. The caller looks at this after the version, so a newer format is reported as newer.
        var fitsShape = true
        /// Where a zero at a `decimal` place has its exponent, as offsets into the bytes. Apple's `JSONDecoder`
        /// refuses some of these, such as `0e5`.
        var zeroExponents: [Range<Int>] = []
    }

    /// Throws `LibraryCheck.size` or `LibraryCheck.fields`.
    static func check(_ data: Data, shape: JsonShape = .any, maxBytes: Int = StrictJson.maxBytes) throws -> Report {
        // Size comes before every other rule, so a file that is both too large and broken is too large.
        guard data.count <= maxBytes else { throw LibraryCheck.size }
        return try data.withUnsafeBytes { raw in
            var parser = Parser(bytes: raw.bindMemory(to: UInt8.self))
            return try parser.document(shape)
        }
    }

    private struct Parser {
        let bytes: UnsafeBufferPointer<UInt8>
        var at = 0
        var depth = 0
        /// The value of the last string that was kept, in UTF-8.
        var text: [UInt8] = []
        var report = Report()

        /// The next byte, not yet consumed, or -1 at the end.
        var next: Int { at < bytes.count ? Int(bytes[at]) : -1 }

        mutating func document(_ shape: JsonShape) throws -> Report {
            skipSpace()
            guard next == Int(UInt8(ascii: "{")) else { throw LibraryCheck.fields }
            try object(shape)
            skipSpace()
            guard next == -1 else { throw LibraryCheck.fields }
            return report
        }

        private func isNext(_ character: Unicode.Scalar) -> Bool {
            next == Int(character.value)
        }

        private mutating func take(_ character: Unicode.Scalar) -> Bool {
            guard isNext(character) else { return false }
            at += 1
            return true
        }

        private mutating func expect(_ character: Unicode.Scalar) throws {
            guard take(character) else { throw LibraryCheck.fields }
        }

        private mutating func skipSpace() {
            while at < bytes.count {
                switch bytes[at] {
                case 0x20, 0x09, 0x0A, 0x0D: at += 1
                default: return
                }
            }
        }

        private mutating func value(_ shape: JsonShape) throws {
            switch next {
            case Int(UInt8(ascii: "{")): try object(shape)
            case Int(UInt8(ascii: "[")): try list(shape)
            case Int(UInt8(ascii: "\"")): try string(keep: false)
            case Int(UInt8(ascii: "t")): try word("true")
            case Int(UInt8(ascii: "f")): try word("false")
            case Int(UInt8(ascii: "n")): try word("null")
            default:
                let (range, isWhole) = try number()
                switch shape {
                case .wholeNumber: if !isWhole { report.fitsShape = false }
                case .decimal: noteZeroExponent(range)
                default: break
                }
            }
        }

        private mutating func word(_ word: StaticString) throws {
            for character in word.description.unicodeScalars { try expect(character) }
        }

        private mutating func object(_ shape: JsonShape) throws {
            depth += 1
            guard depth <= StrictJson.maxDepth else { throw LibraryCheck.fields }
            try expect("{")
            var known: [[UInt8]: JsonShape]?
            if case .object(let keys) = shape { known = keys }
            skipSpace()
            if !isNext("}") {
                var keys = Set<[UInt8]>()
                repeat {
                    skipSpace()
                    guard isNext("\"") else { throw LibraryCheck.fields }
                    try string(keep: true)
                    let key = text
                    guard keys.insert(key).inserted else { throw LibraryCheck.fields }
                    var inner = JsonShape.any
                    if let known {
                        if let shape = known[key] { inner = shape } else { report.fitsShape = false }
                    }
                    skipSpace()
                    try expect(":")
                    skipSpace()
                    if depth == 1 { try headerValue(key, inner) } else { try value(inner) }
                    skipSpace()
                } while take(",")
            }
            try expect("}")
            depth -= 1
        }

        private mutating func headerValue(_ key: [UInt8], _ shape: JsonShape) throws {
            if key.elementsEqual("format".utf8), isNext("\"") {
                try string(keep: true)
                report.format = text
            } else if key.elementsEqual("version".utf8), isNext("-") || isDigit {
                let (range, isWhole) = try number()
                report.version = Array(bytes[range])
                if case .wholeNumber = shape, !isWhole { report.fitsShape = false }
            } else {
                try value(shape)
            }
        }

        private mutating func list(_ shape: JsonShape) throws {
            depth += 1
            guard depth <= StrictJson.maxDepth else { throw LibraryCheck.fields }
            try expect("[")
            var inner = JsonShape.any
            if case .list(let item) = shape { inner = item }
            skipSpace()
            if !isNext("]") {
                repeat {
                    skipSpace()
                    try value(inner)
                    skipSpace()
                } while take(",")
            }
            try expect("]")
            depth -= 1
        }

        // A string from its opening quote. With `keep`, its value is left in `text`.
        private mutating func string(keep: Bool) throws {
            if keep { text.removeAll(keepingCapacity: true) }
            at += 1
            while true {
                let start = at
                // The run of plain characters, which most of a document is.
                while at < bytes.count, bytes[at] >= 0x20, bytes[at] < 0x80, bytes[at] != UInt8(ascii: "\""),
                    bytes[at] != UInt8(ascii: "\\")
                {
                    at += 1
                }
                if keep, at > start { text.append(contentsOf: bytes[start..<at]) }
                guard at < bytes.count, bytes[at] >= 0x20 else { throw LibraryCheck.fields }
                if bytes[at] == UInt8(ascii: "\"") {
                    at += 1
                    return
                }
                if bytes[at] == UInt8(ascii: "\\") {
                    let scalar = try escape()
                    if keep { UTF8.encode(scalar) { text.append($0) } }
                } else {
                    let first = at
                    try utf8()
                    if keep { text.append(contentsOf: bytes[first..<at]) }
                }
            }
        }

        // An escape, from its backslash, as one character. Two `\u` escapes that are a surrogate pair make one.
        private mutating func escape() throws -> Unicode.Scalar {
            at += 1
            let letter = next
            at += 1
            switch letter {
            case Int(UInt8(ascii: "\"")): return "\""
            case Int(UInt8(ascii: "\\")): return "\\"
            case Int(UInt8(ascii: "/")): return "/"
            case Int(UInt8(ascii: "b")): return "\u{8}"
            case Int(UInt8(ascii: "f")): return "\u{C}"
            case Int(UInt8(ascii: "n")): return "\n"
            case Int(UInt8(ascii: "r")): return "\r"
            case Int(UInt8(ascii: "t")): return "\t"
            case Int(UInt8(ascii: "u")): break
            default: throw LibraryCheck.fields
            }
            var unit = try hexUnit()
            if (0xD800...0xDBFF).contains(unit) {
                try expect("\\")
                try expect("u")
                let low = try hexUnit()
                guard (0xDC00...0xDFFF).contains(low) else { throw LibraryCheck.fields }
                unit = 0x10000 + (unit - 0xD800) << 10 + (low - 0xDC00)
            }
            // Nil for a low surrogate that has no high one before it.
            guard let scalar = Unicode.Scalar(unit) else { throw LibraryCheck.fields }
            return scalar
        }

        private mutating func hexUnit() throws -> UInt32 {
            var unit: UInt32 = 0
            for _ in 0..<4 {
                let digit: Int
                switch next {
                case 0x30...0x39: digit = next - 0x30
                case 0x61...0x66: digit = next - 0x61 + 10
                case 0x41...0x46: digit = next - 0x41 + 10
                default: throw LibraryCheck.fields
                }
                unit = unit * 16 + UInt32(digit)
                at += 1
            }
            return unit
        }

        // One character of two to four bytes (RFC 3629).
        private mutating func utf8() throws {
            let first = next
            let following: Int
            var codePoint: Int
            let smallest: Int
            switch first {
            case 0xC2...0xDF: (following, codePoint, smallest) = (1, first & 0x1F, 0x80)
            case 0xE0...0xEF: (following, codePoint, smallest) = (2, first & 0x0F, 0x800)
            case 0xF0...0xF4: (following, codePoint, smallest) = (3, first & 0x07, 0x10000)
            default: throw LibraryCheck.fields
            }
            at += 1
            for _ in 0..<following {
                guard next >= 0, next & 0xC0 == 0x80 else { throw LibraryCheck.fields }
                codePoint = codePoint << 6 | (next & 0x3F)
                at += 1
            }
            // A surrogate, or above U+10FFFF, is no scalar.
            guard codePoint >= smallest, Unicode.Scalar(codePoint) != nil else { throw LibraryCheck.fields }
        }

        private mutating func noteZeroExponent(_ range: Range<Int>) {
            let (e, capital) = (UInt8(ascii: "e"), UInt8(ascii: "E"))
            guard let exponent = bytes[range].firstIndex(where: { $0 == e || $0 == capital }),
                !bytes[range.lowerBound..<exponent].contains(where: { (0x31...0x39).contains($0) })
            else { return }
            report.zeroExponents.append(exponent..<range.upperBound)
        }

        private var isDigit: Bool { next >= 0x30 && next <= 0x39 }

        private mutating func digits() throws {
            guard isDigit else { throw LibraryCheck.fields }
            while isDigit { at += 1 }
        }

        /// Where the number is, and whether it is written without a fraction and an exponent.
        private mutating func number() throws -> (range: Range<Int>, isWhole: Bool) {
            let start = at
            var isWhole = true
            _ = take("-")
            if !take("0") { try digits() }
            if take(".") {
                isWhole = false
                try digits()
            }
            let exponentAt = at
            if take("e") || take("E") {
                isWhole = false
                if !take("+") { _ = take("-") }
                try digits()
            }
            // Without an exponent, a number this short cannot be out of range.
            if at > exponentAt || at - start > 300 { try checkRange(start..<at, exponentAt: exponentAt) }
            return (start..<at, isWhole)
        }

        private func checkRange(_ range: Range<Int>, exponentAt: Int) throws {
            // Nil would mean the system found no value at all, which is only right for zero.
            let value = Double(String(decoding: bytes[range], as: UTF8.self))
            let isZero = !bytes[range.lowerBound..<exponentAt].contains { (0x31...0x39).contains($0) }
            if let value, !value.isFinite { throw LibraryCheck.fields }
            if !isZero {
                guard let value, value.magnitude >= Double.leastNormalMagnitude else { throw LibraryCheck.fields }
            }
        }
    }
}
