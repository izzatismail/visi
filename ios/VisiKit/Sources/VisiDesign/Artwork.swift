import SwiftUI

/// The shared artwork file, shared/artwork/artwork.json. Both apps draw from the same path data.
public struct Artwork: Decodable, Sendable {
    public let version: Int
    public let strokeWidth: CGFloat
    public let landscape: Landscape
    public let motifs: [String: StrokedArt]
    public let badge: Badge
    public let icons: [String: StrokedArt]

    public struct Landscape: Decodable, Sendable {
        public let sunDiameter: CGFloat
        public let sunPlacements: [String: Point]
        public let hill: String
        public let path: String
    }

    public struct Point: Decodable, Sendable {
        public let x: CGFloat
        public let y: CGFloat
    }

    /// Outline art in a square of `size` units; `cap` is "round" or "butt".
    public struct StrokedArt: Decodable, Sendable {
        public let size: CGFloat
        public let cap: String
        public let paths: [String]
    }

    public struct Badge: Decodable, Sendable {
        public let sizes: [CGFloat]
        public let borderWidth: CGFloat
        public let icon: String
    }

    public static var fileURL: URL? {
        Bundle.module.url(forResource: "artwork/artwork", withExtension: "json")
    }

    /// The bundled file. It is an approved file that the tests read, so failing to read it is a broken build.
    public static let shared: Artwork = {
        guard let url = fileURL, let artwork = try? JSONDecoder().decode(Artwork.self, from: Data(contentsOf: url))
        else { fatalError("The bundled artwork cannot be read") }
        return artwork
    }()

    /// A path from the artwork file (absolute M, L, C and Z), with x and y scaled. Nil if it is not in that form.
    public static func path(_ data: String, scaleX: CGFloat, scaleY: CGFloat) -> Path? {
        var path = Path()
        var tokens = data.split(separator: " ")[...]
        func point() -> CGPoint? {
            guard let x = tokens.popFirst().flatMap({ Double($0) }),
                let y = tokens.popFirst().flatMap({ Double($0) })
            else { return nil }
            return CGPoint(x: x * scaleX, y: y * scaleY)
        }
        while let command = tokens.popFirst() {
            switch command {
            case "M":
                guard let to = point() else { return nil }
                path.move(to: to)
            case "L":
                guard let to = point(), !path.isEmpty else { return nil }
                path.addLine(to: to)
            case "C":
                guard let first = point(), let second = point(), let to = point(), !path.isEmpty else { return nil }
                path.addCurve(to: to, control1: first, control2: second)
            case "Z":
                path.closeSubpath()
            default:
                return nil
            }
        }
        return path.isEmpty ? nil : path
    }
}

/// Category art: one motif for each of the eight categories and a neutral one (PHO-10, GEN-7).
public enum Motif: String, CaseIterable, Sendable {
    case health, career, money, family, learning, travel, personal, other, neutral
}

public enum VisiIconName: String, CaseIterable, Sendable {
    case plus, right, circle, check, partly
}

/// Where the sun sits, which differs by the kind of slot in the mockups.
public enum SunPlacement: String, CaseIterable, Sendable {
    case tile, single, gridTwoTop, gridTwoBottom, widgetSmall, widgetMedium, yearTile
}
