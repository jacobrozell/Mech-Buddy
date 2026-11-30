import Foundation

/// Sections of the full product catalog on the Force tab's collection screen.
public enum ProductSection: String, CaseIterable, Sendable {
    case boxSets
    case innerSphere
    case clan
    case comStar
    case mercenary
    case starLeagueAndFactions
    case battlefieldSupport
    case otherForcePacks
    case mapPacks

    public var title: String {
        switch self {
        case .boxSets: "Box sets"
        case .innerSphere: "ForcePacks: Inner Sphere"
        case .clan: "ForcePacks: Clan"
        case .comStar: "ForcePacks: ComStar"
        case .mercenary: "ForcePacks: Mercenary"
        case .starLeagueAndFactions: "ForcePacks: Star League and Houses"
        case .battlefieldSupport: "Battlefield Support"
        case .otherForcePacks: "Other ForcePacks"
        case .mapPacks: "Map packs"
        }
    }

    /// Where a product id belongs. Ids: `fp-<kind>-…` ForcePacks, `mappack-…` map packs, anything else a box set.
    public static func of(_ box: BoxSetDTO) -> ProductSection {
        let id = box.id
        if id.hasPrefix("mappack-") { return .mapPacks }
        guard id.hasPrefix("fp-") || id.hasPrefix("salvage-") else { return .boxSets }
        if id.hasPrefix("fp-is-") { return .innerSphere }
        if id.hasPrefix("fp-clan-") { return .clan }
        if id.hasPrefix("fp-comstar-") { return .comStar }
        if id.hasPrefix("fp-merc-") { return .mercenary }
        if id.hasPrefix("fp-sl-") || id.hasPrefix("fp-davion-") || id.hasPrefix("fp-kurita-") { return .starLeagueAndFactions }
        if id.hasPrefix("fp-bfs-") { return .battlefieldSupport }
        return .otherForcePacks
    }

    /// Products matching `query` (title, subtitle or a unit name; empty matches all), by section in
    /// `allCases` order, owned products first and catalog order otherwise. Empty sections are left out.
    public static func sections(
        _ boxes: [BoxSetDTO], owned: OwnedCollection, query: String = ""
    ) -> [(section: ProductSection, boxes: [BoxSetDTO])] {
        let text = query.trimmingCharacters(in: .whitespaces)
        let hits = boxes.filter { box in
            text.isEmpty
                || box.title.localizedCaseInsensitiveContains(text)
                || box.subtitle.localizedCaseInsensitiveContains(text)
                || box.units.contains { $0.localizedCaseInsensitiveContains(text) }
        }
        return allCases.compactMap { section in
            let inSection = hits.filter { of($0) == section }
            guard !inSection.isEmpty else { return nil }
            let have = inSection.filter { owned.owns(box: $0.id) }
            return (section, have + inSection.filter { !owned.owns(box: $0.id) })
        }
    }
}
