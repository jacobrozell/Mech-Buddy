import Foundation
import Testing
import MechBuddyData
import MechBuddyDomain

// Random board (PlayModeSpec § 9.4): p. 8 bands for two sides, [HOUSE] spread for three or four.

private final class RandomBundleToken {}

private struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

@Suite("Random board")
struct BoardRandomTests {
    private func palette() throws -> [TerrainPaletteItem] {
        try BundleContentCatalogRepository(bundle: Bundle(for: RandomBundleToken.self)).terrainPalette().items
    }

    @Test("Two sides on 4′ × 6′: 16 choices, 6 in each half band and 4 near the centre, clear of zones and each other")
    func twoSides() throws {
        let items = try palette()
        let zones = BoardZones.generate(width: 72, depth: 48, sideCount: 2)
        let board = BoardLayout(width: 72, depth: 48, zones: zones, features: [.init(kind: .wall, area: .init(x: 1, y: 1, width: 6, depth: 0.5))])
        for seed in UInt64(1)...20 {
            var rng = SeededGenerator(state: seed)
            let filled = BoardRandom.fill(board, sideCount: 2, zones: zones, palette: items, using: &rng)
            #expect(filled.features.count == 16, "seed \(seed)")
            #expect(BoardRules.terrainChoices(filled.features) == filled.features.count)
            let bands = filled.features.map { BoardRules.band(of: $0, tableWidth: 72) }
            #expect(bands.filter { $0 == .half(side: "A") }.count == 6, "seed \(seed)")
            #expect(bands.filter { $0 == .half(side: "B") }.count == 6, "seed \(seed)")
            #expect(bands.filter { $0 == .nearCentre }.count == 4, "seed \(seed)")
            #expect(BoardRules.piecesInsideZones(filled.features, zones: zones) == 0)
            let boxes = filled.features.map(BoardRules.bounds(of:))
            for i in boxes.indices {
                #expect(boxes[i].x >= 0 && boxes[i].maxX <= 72 && boxes[i].y >= 0 && boxes[i].maxY <= 48)
                for j in boxes.indices where j > i { #expect(!boxes[i].overlaps(boxes[j]), "seed \(seed)") }
            }
            #expect(Set(filled.features.compactMap(\.id)).count == 16)
        }
    }

    @Test("Four sides: up to 24 choices, none in a zone; the table, sheets and zones are kept")
    func fourSides() throws {
        let items = try palette()
        let zones = BoardZones.generate(width: 48, depth: 48, sideCount: 4)
        let board = BoardLayout(width: 48, depth: 48, sheets: [.init(name: "Grassland #1", area: .init(x: 0, y: 0, width: 22, depth: 17))])
        var rng = SeededGenerator(state: 7)
        let filled = BoardRandom.fill(board, sideCount: 4, zones: zones, palette: items, using: &rng)
        #expect(filled.features.count > 12 && filled.features.count <= 24)
        #expect(BoardRules.piecesInsideZones(filled.features, zones: zones) == 0)
        #expect(filled.sheets == board.sheets)
        #expect(filled.width == 48 && filled.depth == 48)
    }

    @Test("Same seed, same board")
    func repeatable() throws {
        let items = try palette()
        let board = BoardLayout(width: 48, depth: 36)
        let zones = BoardZones.generate(width: 48, depth: 36, sideCount: 2)
        var a = SeededGenerator(state: 3)
        var b = SeededGenerator(state: 3)
        let one = BoardRandom.fill(board, sideCount: 2, zones: zones, palette: items, using: &a).features.map(\.area)
        let two = BoardRandom.fill(board, sideCount: 2, zones: zones, palette: items, using: &b).features.map(\.area)
        #expect(one == two)
    }
}
