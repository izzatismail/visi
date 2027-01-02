import Foundation
import Testing
import VisiDomain

@testable import Visi

/// What is too large, or too exact, to keep as a file in `shared/fixtures`.
nonisolated struct StrictJsonTests {
    private func check(_ text: String, shape: JsonShape = .any) throws -> StrictJson.Report {
        try StrictJson.check(Data(text.utf8), shape: shape)
    }

    private func failure(_ data: Data, maxBytes: Int = StrictJson.maxBytes) -> LibraryCheck? {
        do {
            _ = try StrictJson.check(data, maxBytes: maxBytes)
            return nil
        } catch {
            return error as? LibraryCheck
        }
    }

    private func padded(_ bytes: Int) -> Data {
        var data = Data("{}".utf8)
        data.append(Data(repeating: UInt8(ascii: " "), count: bytes - 2))
        return data
    }

    @Test func aFileAtTheLimitPassesAndOneByteMoreIsTooLarge() {
        #expect(StrictJson.maxBytes == 33_554_432)
        #expect(failure(padded(StrictJson.maxBytes)) == nil)
        #expect(failure(padded(StrictJson.maxBytes + 1)) == .size)
        #expect(LibraryJson.read(padded(StrictJson.maxBytes + 1)) == .rejected(.size))
        #expect(LibraryCheck.size.problem == .tooLarge)
    }

    @Test func aFileThatIsTooLargeAndBrokenIsTooLarge() {
        let broken = Data(("{,}" + String(repeating: " ", count: 2000)).utf8)
        #expect(failure(broken, maxBytes: 1000) == .size)
        #expect(failure(broken, maxBytes: 3000) == .fields)
    }

    @Test func theHeaderIsFoundWhereverItIsAndOnlyInTheOuterObject() throws {
        let header = try check(#"{"a":{"version":9,"format":"x"},"vers\u0069on":2,"format":"visi-library"}"#)
        #expect(header.format == Array("visi-library".utf8))
        #expect(header.version == Array("2".utf8))
        #expect(try check(#"{"version":"2"}"#).version == nil)
    }

    @Test func charactersAreReadFromTheirBytesAndTheirEscapes() throws {
        let header = try check(#"{"format":"é € \ud83c\udfc3 🏃 \u00e9\n\"","version":1}"#)
        #expect(header.format == Array("é € 🏃 🏃 é\n\"".utf8))
    }

    /// The same two keys to Swift's `==`, but not to the format.
    @Test func keysAreComparedCodePointByCodePoint() {
        #expect(failure(Data(#"{"é":1,"é":2}"#.utf8)) == .fields)
        #expect(failure(Data("{\"\u{E9}\":1,\"e\u{301}\":2}".utf8)) == nil)
    }

    @Test(arguments: [
        "", "  ", "[]", "1", "\"a\"", "null", "{", "{}{}", "{\"a\":1", "{\"a\"}", "{a:1}", "{\"a\":01}", "{\"a\":+1}",
        "{\"a\":.5}", "{\"a\":1.}", "{\"a\":1e}", "{\"a\":\"\\x\"}", "{\"a\":\"\\u12\"}", "{\"a\":\"\\ud800\"}",
        "{\"a\":\"\\udc00\"}", "{\"a\":tru}", "{\"a\":\"",
    ])
    func whatIsNotOneObjectOfJsonIsRefused(text: String) {
        #expect(failure(Data(text.utf8)) == .fields)
    }

    @Test(arguments: [
        ("1e999", false), ("-1e999", false), ("1.7976931348623157e308", true), ("1.7976931348623159e308", false),
        ("1e-999", false), ("1e-320", false), ("2.2250738585072014e-308", true), ("2.2250738585072011e-308", false),
        ("0e999", true), ("0.0e-999", true), ("-0", true), ("-0.0", true),
        ("1" + String(repeating: "0", count: 400), false),
        ("0." + String(repeating: "0", count: 400) + "1", false),
        ("1" + String(repeating: "0", count: 301), true),
    ])
    func aNumberOutOfRangeIsRefused(number: String, accepted: Bool) {
        #expect((failure(Data("{\"a\":\(number)}".utf8)) == nil) == accepted)
    }

    /// `JSONDecoder` refuses `0e1` and others like it for a `Double`, which the format accepts.
    @Test(arguments: [
        "0e0", "0e1", "0e2", "0e5", "0e9", "0E5", "0e+5", "0e-5", "0e00", "-0e5", "0.0e5", "-0.000E9", "0e999",
    ])
    func aZeroWithAnExponentIsReadAsACrop(zero: String) throws {
        let sample = try #require(
            String(data: SharedFixtures.data("library/valid/sample.json"), encoding: .utf8))
        let place = try #require(sample.range(of: #""x": 0.5"#))
        let text = sample.replacingCharacters(in: place, with: #""x": \#(zero)"#)
        guard case .loaded(let library) = LibraryJson.read(Data(text.utf8)) else {
            Issue.record("\(zero) was refused")
            return
        }
        #expect(library.months[0].photos[0].crop.x == 0)
    }

    @Test func aKeyOrFractionTheShapeDoesNotAllowIsNoted() throws {
        let shape = JsonShape.object([Array("a".utf8): .list(.object([Array("n".utf8): .wholeNumber]))])
        #expect(try check(#"{"a":[{"n":1},{}]}"#, shape: shape).fitsShape)
        for text in [#"{"b":1}"#, #"{"a":[{"m":1}]}"#, #"{"a":[{"n":1.0}]}"#, #"{"a":[{"n":1e2}]}"#] {
            #expect(try !check(text, shape: shape).fitsShape, "\(text)")
        }
    }

    /// Android cannot hold such a number at all, so no shared fixture can.
    @Test func aModelValueWithNoPlaceInTheFormatBreaksARule() throws {
        guard case .loaded(var library) = LibraryJson.read(try SharedFixtures.data("library/valid/sample.json")) else {
            Issue.record("The sample was not loaded")
            return
        }
        let sample = library
        library.months[0].photos[0].width = Int(Int32.max) + 1
        #expect(LibraryChecks.firstFailure(library) == .fields)
        library = sample
        library.months[0].photos[0].height = 0
        #expect(LibraryChecks.firstFailure(library) == .photos)
        library = sample
        library.months[0].notes[0].created = Date(timeIntervalSince1970: 253_402_300_800)
        #expect(LibraryChecks.firstFailure(library) == .notes)
        library.months[0].notes[0].created = Date(timeIntervalSince1970: -62_167_219_201)
        #expect(LibraryChecks.firstFailure(library) == .notes)
    }
}
