import Foundation
import Testing
import MechBuddyData
import MechBuddyDomain

/// Products catalog: ForcePacks, boxes and map packs in as-box-sets.json, with their card faces.
@Suite("Products catalog")
struct ProductCatalogTests {
    private var catalog: BundleContentCatalogRepository {
        BundleContentCatalogRepository(bundle: Bundle(for: ProductBundleToken.self))
    }

    private var legacy: Set<String> { ["agoac", "alpha-strike-box", "starter-box", "core-box", "mercenaries-box"] }

    @Test("Every product decodes with unique ids, a title and an https source")
    func decodes() throws {
        let boxes = try catalog.boxSets().boxes
        #expect(boxes.count > 80)
        #expect(Set(boxes.map(\.id)).count == boxes.count)
        for box in boxes {
            #expect(!box.title.isEmpty && !box.subtitle.isEmpty && box.subtitle.count <= 48, "\(box.id)")
            #expect(URL(string: box.sourceURL)?.scheme == "https", "\(box.id)")
            if !box.contentsConfirmed { #expect(box.units.isEmpty, "\(box.id) lists units it can't confirm") }
        }
    }

    @Test("Key products are listed")
    func keyProducts() throws {
        let ids = Set(try catalog.boxSets().boxes.map(\.id))
        for id in ["beginner-box-2e", "clan-invasion-box", "fp-is-command", "fp-clan-command", "fp-comstar-battle",
                   "fp-merc-wolfs-dragoons-assault-star", "fp-legendary-1", "mappack-deserts", "mappack-tukayyid"] {
            #expect(ids.contains(id), "\(id)")
        }
    }

    @Test("Every mini in a new product maps to a card library face by chassis")
    func minisHaveFaces() throws {
        let lib = CardLibrary(try catalog.cardLibrary())
        let chassis = Set(lib.faces.map { UnitChassis.key($0.chassis) })
        for box in try catalog.boxSets().boxes where !legacy.contains(box.id) {
            for unit in box.units {
                #expect(chassis.contains(UnitChassis.key(unit)), "\(box.id): \(unit)")
            }
        }
    }

    @Test("A typed name finds its library card by name or chassis; an unknown mini finds nothing")
    func knownByName() throws {
        let lib = CardLibrary(try catalog.cardLibrary())
        #expect(lib.known("grendel")?.chassis == "Grendel")
        #expect(lib.known("Viking IIC")?.techBase == .clan)
        #expect(lib.known("Stone Rhino") == nil)
        #expect(lib.known("  ") == nil)
    }

    @Test("New faces are unchecked and carry no stats")
    func newFacesUnchecked() throws {
        for face in try catalog.cardLibrary().cards where face.printedCard.hasPrefix("fp-") {
            #expect(!face.isChecked && face.pv == nil && face.armor == nil && face.mv == nil, "\(face.id)")
        }
    }

    @Test("Map packs list maps, every sheet size is stated or marked unconfirmed, and owning one yields its maps")
    func mapPacks() throws {
        let boxes = try catalog.boxSets().boxes
        let packs = boxes.filter(\.isMapPack)
        #expect(packs.count == 8)
        for pack in packs {
            #expect(pack.units.isEmpty && pack.miniCount == 0, "\(pack.id)")
            #expect(!(pack.maps ?? []).isEmpty, "\(pack.id)")
            if pack.sizeUnconfirmed == true {
                #expect(pack.sheetInches == nil, "\(pack.id)")
            } else {
                let size = try #require(pack.sheetInches, "\(pack.id) needs a sheet size")
                #expect(size.count == 2 && size.allSatisfy { (10...40).contains($0) }, "\(pack.id)")
            }
        }
        for box in boxes where box.maps != nil && box.sheetInches != nil {
            #expect(box.sheetInches?.count == 2, "\(box.id)")
        }
        let deserts = try #require(packs.first { $0.id == "mappack-deserts" })
        let owned = CollectionMath.ownedMaps(OwnedCollection(boxes: [deserts.id: 1]), boxes: boxes)
        #expect(owned.map(\.name) == deserts.maps)
    }

    @Test("Owning a ForcePack puts its minis in the Force tab group")
    func forcePackGroup() throws {
        let boxes = try catalog.boxSets().boxes
        let groups = CollectionMath.groups(OwnedCollection(boxes: ["fp-clan-command": 1]), boxes: boxes)
        #expect(groups.first?.units.map(\.name) == ["Dire Wolf", "Mist Lynx", "Shadow Cat", "Stormcrow", "Summoner"])
    }
}
private final class ProductBundleToken {}

@Suite("Product sections and optional Size")
struct ProductSectionTests {
    private var catalog: BundleContentCatalogRepository {
        BundleContentCatalogRepository(bundle: Bundle(for: ProductBundleToken.self))
    }

    @Test("Every product lands in a section; owned products lead their section; search filters")
    func sections() throws {
        let boxes = try catalog.boxSets().boxes
        let all = ProductSection.sections(boxes, owned: .empty)
        #expect(all.flatMap(\.boxes).count == boxes.count)
        #expect(all.map(\.section).contains(.mapPacks) && all.map(\.section).contains(.battlefieldSupport))
        let owned = OwnedCollection(boxes: ["fp-clan-support": 1])
        let clan = try #require(ProductSection.sections(boxes, owned: owned).first { $0.section == .clan })
        #expect(clan.boxes.first?.id == "fp-clan-support")
        let found = ProductSection.sections(boxes, owned: .empty, query: "dire wolf").flatMap(\.boxes).map(\.id)
        #expect(found.contains("fp-clan-command") && !found.contains("fp-is-command"))
    }

    @Test("Onboarding starters exist in the catalog")
    func starters() throws {
        let ids = Set(try catalog.boxSets().boxes.map(\.id))
        for id in ["agoac", "alpha-strike-box", "beginner-box-2e", "clan-invasion-box", "core-box", "aces-snowblind"] { #expect(ids.contains(id), "\(id)") }
    }

    @Test("Unchecked faces have no Size; checked faces always have one")
    func sizes() throws {
        let lib = try catalog.cardLibrary()
        for face in lib.cards {
            if face.isChecked { #expect((1...4).contains(face.sz ?? 0), "\(face.id)") }
            if face.printedCard.hasPrefix("fp-") { #expect(face.sz == nil && face.sizeText == "Size ?", "\(face.id)") }
        }
    }

    @Test("The hand-entry draft has no Size until one is picked")
    func draftNeedsSize() {
        var draft = UserCardDraft()
        #expect(draft.size == nil)
        #expect(draft.issue(for: .size) != nil)
        draft.size = 2
        #expect(draft.issue(for: .size) == nil)
    }

    @Test("A face saved without sz still decodes")
    func decodesWithoutSize() throws {
        let json = #"{"id":"x","name":"X","chassis":"X","printedCard":"p","boxes":[],"techBase":"clan"}"#
        let face = try JSONDecoder().decode(CardFaceDTO.self, from: Data(json.utf8))
        #expect(face.sz == nil)
    }
}
