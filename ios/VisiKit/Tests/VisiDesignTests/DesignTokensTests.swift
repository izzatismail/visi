import Foundation
import Testing

@testable import VisiDesign

private let repository = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()

/// The token values in code are the ones written in DESIGN-SYSTEM.md (plan B02).
struct DesignTokensTests {
    /// The cells of every table row under the heading, up to the next heading of the same or a higher level.
    private func rows(under heading: String) throws -> [[String]] {
        let document = try String(
            contentsOf: repository.appending(path: "docs/02-design/DESIGN-SYSTEM.md"), encoding: .utf8)
        let level = heading.prefix { $0 == "#" }.count
        let lines = document.split(separator: "\n", omittingEmptySubsequences: false)
        let start = try #require(lines.firstIndex { $0.hasPrefix(heading) }, "No heading \(heading)")
        return lines[(start + 1)...]
            .prefix { !($0.hasPrefix("#") && $0.prefix { $0 == "#" }.count <= level) }
            .filter { $0.hasPrefix("| `") }
            .map { line in
                line.trimmingCharacters(in: CharacterSet(charactersIn: "|"))
                    .split(separator: "|")
                    .map { $0.trimmingCharacters(in: .whitespaces) }
            }
    }

    private func named(_ colors: VisiColorValues) -> [String: String] {
        Dictionary(
            uniqueKeysWithValues: Mirror(reflecting: colors).children.map { child in
                (child.label!, String(format: "#%06X", child.value as! UInt32))
            })
    }

    @Test func appColoursMatchTheDesignSystem() throws {
        let rows = try rows(under: "## App colour").filter { $0[0].hasPrefix("`color.") }
        func column(_ index: Int) -> [String: String] {
            Dictionary(
                uniqueKeysWithValues: rows.map {
                    (String($0[0].dropFirst("`color.".count).dropLast()), $0[index])
                })
        }
        #expect(column(2) == named(.light))
        #expect(column(3) == named(.dark))
    }

    @Test func appTextStylesMatchTheDesignSystem() throws {
        let expected = Dictionary(
            uniqueKeysWithValues: try rows(under: "### App and widget").map { row in
                let sizes = row[1].split(separator: "/").map { Int($0.trimmingCharacters(in: .whitespaces))! }
                let name = String(row[0].dropFirst("`text.".count).dropLast())
                return (name, TextToken(sizes[0], sizes[1], Int(row[2])!))
            })
        let actual = Dictionary(uniqueKeysWithValues: VisiTextStyle.allCases.map { ("\($0)", $0.token) })
        #expect(actual == expected)
    }

    @Test func spacingShapeAndSizeMatchTheDesignSystem() throws {
        let values = Dictionary(
            uniqueKeysWithValues: try rows(under: "## Spacing, shape, size").map { ($0[0], $0[1]) })
        func numbers(_ name: String) throws -> [Int] {
            try #require(values[name]).split { !$0.isNumber }.map { Int($0)! }
        }
        func whole(_ points: CGFloat...) -> [Int] { points.map { Int($0) } }

        #expect(
            try numbers("`space.xs`, `s`, `m`, `l`, `xl`")
                == whole(VisiSpace.xs, VisiSpace.s, VisiSpace.m, VisiSpace.l, VisiSpace.xl))
        #expect(try numbers("`space.gridGap`") == whole(VisiSpace.gridGap))
        #expect(try numbers("`radius.card`") == whole(VisiRadius.card, VisiRadius.widgetCard))
        #expect(try numbers("`radius.photo`") == whole(VisiRadius.photo))
        #expect(values["`radius.button`"] == "full")
        #expect(try numbers("`size.touch`") == whole(VisiSize.touch))
        #expect(try numbers("`size.addButton`") == whole(VisiSize.addButtonHeight, VisiSize.addButtonMinWidth))
        #expect(try numbers("`elevation.card`") == whole(VisiSize.cardBorder))
        #expect(try numbers("`motion.standard`") == [VisiMotion.standardMillis])
        // Every row is covered above: a new token in the document fails here.
        #expect(values.count == 9)
    }

    /// The app's accent colour, which the system's own controls use, is `color.primary`.
    @Test func accentColourIsThePrimaryToken() throws {
        struct Catalog: Decodable {
            struct Entry: Decodable {
                struct Value: Decodable { let components: [String: String] }
                let color: Value
            }
            let colors: [Entry]
        }
        let file = repository.appending(path: "ios/Visi/Visi/Assets.xcassets/AccentColor.colorset/Contents.json")
        let catalog = try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: file))
        let found = catalog.colors.map { entry in
            ["red", "green", "blue"].reduce(into: "#") { $0 += entry.color.components[$1]!.dropFirst(2) }
        }
        #expect(found == [VisiColorValues.light, VisiColorValues.dark].map { String(format: "#%06X", $0.primary) })
    }
}
