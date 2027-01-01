import Foundation
import Testing
import VisiDomain

@testable import Visi

/// `shared/fixtures/library`: `cases.json` says which check each file fails, if any. An accepted file with
/// `readsAs` is read as that other file, for example with its months sorted.
struct LibraryFixturesTests {
    private struct Cases: Decodable {
        struct Case: Decodable {
            let file: String
            let check: String?
            let problem: String?
            let readsAs: String?
        }
        let cases: [Case]
    }

    /// A JSON value with its text as bytes, so nothing counts as the same unless it is. Numbers are compared by
    /// value: a fixture may write 1.0 where the app writes 1.
    private enum Tree: Decodable, Equatable {
        case null
        case flag(Bool)
        case number(Double)
        case text([UInt8])
        case list([Tree])
        case object([[UInt8]: Tree])

        init(from decoder: any Decoder) throws {
            let value = try decoder.singleValueContainer()
            if value.decodeNil() {
                self = .null
            } else if let flag = try? value.decode(Bool.self) {
                self = .flag(flag)
            } else if let number = try? value.decode(Double.self) {
                self = .number(number)
            } else if let text = try? value.decode(String.self) {
                self = .text(Array(text.utf8))
            } else if let list = try? value.decode([Tree].self) {
                self = .list(list)
            } else {
                let object = try value.decode([String: Tree].self)
                self = .object(Dictionary(uniqueKeysWithValues: object.map { (Array($0.key.utf8), $0.value) }))
            }
        }
    }

    private func cases() throws -> [Cases.Case] {
        try SharedFixtures.decode(Cases.self, from: "library/cases.json").cases
    }

    private func tree(_ data: Data) throws -> Tree {
        try JSONDecoder().decode(Tree.self, from: data)
    }

    @Test func eachFileIsAcceptedOrFailsItsCheck() throws {
        let cases = try cases()
        #expect(cases.contains { $0.check == nil } && cases.contains { $0.check != nil })
        for item in cases {
            let result = LibraryJson.read(try SharedFixtures.data("library/\(item.file)"))
            var check: LibraryCheck?
            if case .rejected(let failed) = result { check = failed }
            #expect(check?.rawValue == item.check, "\(item.file)")
            #expect(check?.problem.rawValue == item.problem, "\(item.file)")
        }
    }

    @Test func anAcceptedFileIsTheSameAfterWritingAndReadingAgain() throws {
        for item in try cases() where item.check == nil {
            let data = try SharedFixtures.data("library/\(item.file)")
            guard case .loaded(let library) = LibraryJson.read(data) else {
                Issue.record("\(item.file) was not loaded")
                continue
            }
            let written = try LibraryJson.write(library)
            #expect(LibraryJson.read(written) == .loaded(library), "\(item.file)")
            // The same fields and values, so nothing is added, left out, renamed or changed.
            let expected = try item.readsAs.map { try SharedFixtures.data("library/\($0)") } ?? data
            #expect(try tree(written) == tree(expected), "\(item.file)")
            #expect(LibraryJson.read(expected) == .loaded(library), "\(item.file)")
        }
    }

    @Test func everyFixtureFileHasACase() throws {
        let listed = Set(try cases().map(\.file))
        let root = URL(filePath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: "shared/fixtures/library")
        for folder in ["valid", "bad"] {
            let files = try FileManager.default.contentsOfDirectory(atPath: root.appending(path: folder).path())
            for file in files where file.hasSuffix(".json") {
                #expect(listed.contains("\(folder)/\(file)"), "\(folder)/\(file)")
            }
        }
    }
}
