import Testing
import UIKit
import VisiDesign

/// The shared fonts and artwork load in the built app, on the simulator (plan B02, ADR-001 test 5).
struct SharedAssetsTests {
    @Test func everyFontLoads() {
        #expect(VisiFonts.register())
        #expect(VisiFonts.files.count == 7)
        for file in VisiFonts.files {
            let name = String(file.split(separator: "/")[1])
            // iOS gives nil, and text would silently use the system font, if a font is not there.
            #expect(UIFont(name: name, size: 16)?.fontName == name, "\(name)")
        }
    }

    @Test func theArtworkIsInTheApp() {
        #expect(Artwork.shared.motifs.count == Motif.allCases.count)
    }
}
