import Foundation

/// Random board for quick games (PlayModeSpec § 9.4). Two sides follow the p. 8 bands: each side's 8 choices are
/// 4 in the enemy's 6″–24″ band, 2 in its own and 2 within 6″ of the centre line, so each half gets 6 and the
/// centre 4. Three or four sides **[HOUSE]**: 6 choices each anywhere outside the deployment zones.
/// Every piece is one choice, keeps out of the zones and keeps 1″ from the others; a piece with no room is skipped.
public enum BoardRandom {
    /// Palette ids drawn from, weighted by repeats. All are one choice each.
    static let pool = ["woods", "woods", "woods", "woods-strip", "hill", "hill", "hill-strip", "water", "water-strip", "rough", "rubble", "building-large"]
    static let gap = 1.0
    static let tries = 40

    /// The board with its pieces replaced; sheets, zones and size are kept.
    public static func fill(_ board: BoardLayout, sideCount: Int, zones: [BoardLayout.Zone], palette: [TerrainPaletteItem], using rng: inout some RandomNumberGenerator) -> BoardLayout {
        let items = pool.compactMap { id in palette.first { $0.id == id } }
        guard !items.isEmpty else { return board }
        var result = board
        result.features = []
        let zones = zones.map(\.area)
        for range in xRanges(board, sideCount: sideCount) {
            let item = items.randomElement(using: &rng)!
            if let piece = place(item, xRange: range, on: result, avoiding: zones, using: &rng) {
                result.features.append(piece)
            }
        }
        return result
    }

    /// One x range for the centre of each piece to place.
    static func xRanges(_ board: BoardLayout, sideCount: Int) -> [ClosedRange<Double>] {
        let w = board.width
        guard sideCount <= 2 else {
            return Array(repeating: 0...w, count: BoardRules.choiceBudget(sideCount: sideCount))
        }
        let mid = w / 2
        let west = max(0, mid - 24)...max(0, mid - 6.5)
        let east = min(w, mid + 6.5)...min(w, mid + 24)
        let centre = max(0, mid - 6)...min(w, mid + 6)
        return Array(repeating: west, count: 6) + Array(repeating: east, count: 6) + Array(repeating: centre, count: 4)
    }

    static func place(_ item: TerrainPaletteItem, xRange: ClosedRange<Double>, on board: BoardLayout, avoiding zones: [BoardLayout.Rect], using rng: inout some RandomNumberGenerator) -> BoardLayout.Feature? {
        let taken = board.features.map(BoardRules.bounds(of:))
        for _ in 0..<tries {
            let x = min(max((Double.random(in: xRange, using: &rng) * 2).rounded() / 2, xRange.lowerBound), xRange.upperBound)
            let y = (Double.random(in: 0...board.depth, using: &rng) * 2).rounded() / 2
            var piece = item.makeFeature(centredAt: x, y, on: board)
            piece.id = UUID()
            if item.width != item.depth {
                let turn = [0.0, 45, 90, 135].randomElement(using: &rng)!
                piece.rotation = turn == 0 ? nil : turn
            }
            let box = BoardRules.bounds(of: piece)
            guard box.x >= 0, box.y >= 0, box.maxX <= board.width, box.maxY <= board.depth else { continue }
            let padded = BoardLayout.Rect(x: box.x - gap, y: box.y - gap, width: box.width + 2 * gap, depth: box.depth + 2 * gap)
            if zones.contains(where: { $0.overlaps(box) }) || taken.contains(where: { $0.overlaps(padded) }) { continue }
            return piece
        }
        return nil
    }
}
