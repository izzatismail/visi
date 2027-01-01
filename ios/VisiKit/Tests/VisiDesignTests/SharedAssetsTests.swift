import CoreText
import CryptoKit
import Foundation
import SwiftUI
import Testing

@testable import VisiDesign

private let repository = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()

/// The shared fonts and artwork are in the built package, are the approved files and load (plan B02, ADR-001).
struct SharedAssetsTests {
    private func approved() throws -> [String: String] {
        let list = try String(contentsOf: repository.appending(path: "shared/checksums.sha256"), encoding: .utf8)
        return Dictionary(
            uniqueKeysWithValues: list.split(separator: "\n")
                .filter { !$0.hasPrefix("#") }
                .map { line in
                    let parts = line.split(separator: " ")
                    return (String(parts[1]), String(parts[0]))
                }
                .filter { $0.0.hasPrefix("fonts/") || $0.0.hasPrefix("artwork/") })
    }

    @Test func bundledFilesAreTheApprovedFiles() throws {
        let files = try approved()
        #expect(files.count == 11)
        for (name, checksum) in files {
            let url = try #require(
                VisiFonts.bundled(name), "\(name) is not in the built package")
            let digest = SHA256.hash(data: try Data(contentsOf: url))
            #expect(digest.map { String(format: "%02x", $0) }.joined() == checksum, "\(name)")
        }
    }

    @Test func everyFontFileIsListedInCode() throws {
        let fonts = try approved().keys.filter { $0.hasSuffix(".ttf") }
        #expect(Set(fonts) == Set(VisiFonts.files.map { "fonts/\($0).ttf" }))
    }

    @Test func everyFontLoads() throws {
        #expect(VisiFonts.register())
        for file in VisiFonts.files {
            let name = String(file.split(separator: "/")[1])
            // A missing font gives a system font with another name.
            let font = CTFontCreateWithName(name as CFString, 16, nil)
            #expect(CTFontCopyPostScriptName(font) as String == name)
        }
    }

    @Test func everyTextStyleUsesABundledAppFont() {
        for style in VisiTextStyle.allCases {
            #expect(VisiFonts.files.contains("plus-jakarta-sans/\(style.token.fontName)"), "\(style)")
        }
    }

    @Test func namesInCodeAndInTheArtworkAreTheSame() {
        let artwork = Artwork.shared
        #expect(Set(Motif.allCases.map(\.rawValue)) == Set(artwork.motifs.keys))
        #expect(Set(VisiIconName.allCases.map(\.rawValue)) == Set(artwork.icons.keys))
        #expect(Set(SunPlacement.allCases.map(\.rawValue)) == Set(artwork.landscape.sunPlacements.keys))
        #expect(artwork.icons[artwork.badge.icon] != nil)
    }

    @Test func everyArtworkPathCanBeDrawnInsideItsSquare() throws {
        let artwork = Artwork.shared
        for (name, art) in artwork.motifs.merging(artwork.icons, uniquingKeysWith: { first, _ in first }) {
            #expect(["round", "butt"].contains(art.cap), "\(name)")
            for data in art.paths {
                let path = try #require(Artwork.path(data, scaleX: 1, scaleY: 1), "\(name): \(data)")
                let square = CGRect(x: 0, y: 0, width: art.size, height: art.size)
                #expect(square.contains(path.cgPath.boundingBoxOfPath), "\(name)")
            }
        }
        for data in [artwork.landscape.hill, artwork.landscape.path] {
            #expect(Artwork.path(data, scaleX: 1, scaleY: 1) != nil)
        }
    }

    @Test func otherPathCommandsAreRefused() {
        for data in ["", "L 1 1", "M 1 1 H 2", "M 1", "m 1 1", "M 1 1 C 2 2"] {
            #expect(Artwork.path(data, scaleX: 1, scaleY: 1) == nil, "\(data)")
        }
    }
}
