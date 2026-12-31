import SwiftUI

/// The greyed landscape of an empty slot (PHO-6). It is decoration: the slot that holds it carries the label.
public struct PlaceholderLandscape: View {
    private let placement: SunPlacement

    public init(_ placement: SunPlacement) {
        self.placement = placement
    }

    public var body: some View {
        Canvas { context, size in
            let landscape = Artwork.shared.landscape
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(VisiColor.slot))
            if let sun = landscape.sunPlacements[placement.rawValue] {
                let diameter = landscape.sunDiameter * min(size.width, size.height)
                let box = CGRect(x: sun.x * size.width, y: sun.y * size.height, width: diameter, height: diameter)
                context.fill(Path(ellipseIn: box), with: .color(VisiColor.slotLight))
            }
            for (data, color) in [(landscape.hill, VisiColor.slotArt), (landscape.path, VisiColor.slotLight)] {
                if let path = Artwork.path(data, scaleX: size.width, scaleY: size.height) {
                    context.fill(path, with: .color(color))
                }
            }
        }
        .accessibilityHidden(true)
    }
}

private struct StrokedArtwork: View {
    let art: Artwork.StrokedArt?
    let size: CGFloat
    let color: Color

    var body: some View {
        Canvas { context, canvas in
            guard let art else { return }
            // The line keeps its width at every size; only the shape scales.
            let scale = canvas.width / art.size
            // Mitred corners with a limit of 4, as the design file's exports have them.
            let stroke = StrokeStyle(
                lineWidth: Artwork.shared.strokeWidth, lineCap: art.cap == "round" ? .round : .butt,
                lineJoin: .miter, miterLimit: 4)
            for data in art.paths {
                if let path = Artwork.path(data, scaleX: scale, scaleY: scale) {
                    context.stroke(path, with: .color(color), style: stroke)
                }
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

public struct CategoryArt: View {
    private let motif: Motif
    private let size: CGFloat
    private let color: Color

    public init(_ motif: Motif, size: CGFloat, color: Color = VisiColor.onSlot) {
        self.motif = motif
        self.size = size
        self.color = color
    }

    public var body: some View {
        StrokedArtwork(art: Artwork.shared.motifs[motif.rawValue], size: size, color: color)
    }
}

/// A decorative icon: whatever holds it carries the meaning for screen readers.
public struct VisiIcon: View {
    private let icon: VisiIconName
    private let color: Color
    private let size: CGFloat

    public init(_ icon: VisiIconName, color: Color, size: CGFloat = 24) {
        self.icon = icon
        self.color = color
        self.size = size
    }

    public var body: some View {
        StrokedArtwork(art: Artwork.shared.icons[icon.rawValue], size: size, color: color)
    }
}

/// The "+" badge of an empty slot, 32 to 48 across. A mark only: the whole slot is the target.
public struct AddBadge: View {
    private let size: CGFloat

    public init(size: CGFloat) {
        self.size = size
    }

    public var body: some View {
        VisiIcon(.plus, color: VisiColor.text)
            .frame(width: size, height: size)
            .background(VisiColor.surface, in: .circle)
            .overlay(Circle().strokeBorder(VisiColor.onSlot, lineWidth: Artwork.shared.badge.borderWidth))
            .accessibilityHidden(true)
    }
}
