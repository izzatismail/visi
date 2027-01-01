import Foundation
import Testing
import VisiDomain

/// `shared/fixtures/text`. It runs on a simulator, whose system finds the visible characters and composes accents.
struct TextFixturesTests {
    private struct Spaces: Decodable {
        let spaces: [String]
    }

    private struct Clean: Decodable {
        struct Case: Decodable {
            let name: String
            let kind: String
            let input: String
            let stored: String
            let count: Int
        }
        struct Surrogates: Decodable {
            let name: String
            let inputUtf16: [UInt16]
            let stored: String
        }
        let cases: [Case]
        let unpairedSurrogates: [Surrogates]
    }

    private struct Limits: Decodable {
        struct Case: Decodable {
            let name: String
            let text: String
            let limit: Int
            let count: Int
            let fits: Bool
            let cut: String
        }
        let cases: [Case]
    }

    private struct Highlights: Decodable {
        struct Case: Decodable {
            let name: String
            let note: String
            let line: String
        }
        let cases: [Case]
    }

    @Test func theSpacesAreTheFixedList() throws {
        let expected = try SharedFixtures.decode(Spaces.self, from: "text/spaces.json").spaces
            .map { try #require(UInt32($0, radix: 16)) }
        let spaces = (0...0x10FFFF as ClosedRange<UInt32>)
            .filter { Unicode.Scalar($0).map(TextRules.isSpace) ?? false }
        #expect(spaces == expected)
    }

    @Test func textIsCleanedAsStored() throws {
        let cases = try SharedFixtures.decode(Clean.self, from: "text/clean.json").cases
        #expect(!cases.isEmpty)
        // Proof that the fixtures reach the rules as they are written, not already composed.
        #expect(cases.contains { scalars($0.input) != scalars($0.input.precomposedStringWithCanonicalMapping) })
        for item in cases {
            try #require(item.kind == "line" || item.kind == "note")
            let stored =
                item.kind == "line" ? TextRules.storedLine(item.input) : TextRules.storedNote(item.input)
            #expect(scalars(stored) == scalars(item.stored), "\(item.name)")
            #expect(TextRules.count(stored) == item.count, "\(item.name)")
        }
    }

    @Test func unpairedSurrogatesAreDropped() throws {
        let cases = try SharedFixtures.decode(Clean.self, from: "text/clean.json").unpairedSurrogates
        #expect(!cases.isEmpty)
        for item in cases {
            let stored = TextRules.storedLine(TextRules.string(fromUTF16: item.inputUtf16))
            #expect(scalars(stored) == scalars(item.stored), "\(item.name)")
        }
    }

    @Test func textIsCountedAndCutAtTheLimit() throws {
        let cases = try SharedFixtures.decode(Limits.self, from: "text/limits.json").cases
        #expect(!cases.isEmpty)
        for item in cases {
            #expect(TextRules.count(item.text) == item.count, "\(item.name)")
            #expect(TextRules.fits(item.text, limit: item.limit) == item.fits, "\(item.name)")
            #expect(scalars(TextRules.cut(item.text, limit: item.limit)) == scalars(item.cut), "\(item.name)")
        }
    }

    @Test func aLongNoteBecomesAHighlightLine() throws {
        let cases = try SharedFixtures.decode(Highlights.self, from: "text/highlight.json").cases
        #expect(!cases.isEmpty)
        for item in cases {
            #expect(scalars(TextRules.highlightLine(item.note)) == scalars(item.line), "\(item.name)")
        }
    }
}
