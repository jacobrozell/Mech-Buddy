import SwiftUI
import MechBuddyData
import MechBuddyDomain

struct ForceListView: View {
    private var previewUnits: [MatchUnitState]?

    @Environment(AppDependencies.self) private var dependencies
    @Environment(\.sideNames) private var sideNames
    @State private var units: [MatchUnitState]
    @State private var loadedSession: MatchSession?
    @State private var loadError: String?
    @State private var didLoad: Bool
    @State private var selection: ForceSelection?
    @State private var editingCollection = false
    @State private var managingSaved = false
    @State private var addingMini = false

    init(previewUnits: [MatchUnitState]? = nil) {
        self.previewUnits = previewUnits
        _units = State(initialValue: previewUnits ?? [])
        _loadedSession = State(initialValue: nil)
        _loadError = State(initialValue: nil)
        _didLoad = State(initialValue: previewUnits != nil)
        _selection = State(initialValue: nil)
    }

    var body: some View {
        Group {
            if let loadError {
                EmptyState(
                    systemImage: "exclamationmark.triangle",
                    title: "Couldn’t load the roster",
                    message: loadError,
                    actionTitle: "Try again",
                    action: { Task { await loadForces() } }
                )
            } else if !didLoad {
                ProgressView("Loading roster")
                    .frame(maxWidth: .infinity, minHeight: 240)
            } else if units.isEmpty {
                EmptyState(
                    systemImage: "person.3",
                    title: "Couldn’t load the roster",
                    message: "The mission file didn’t include any ’Mechs.",
                    actionTitle: "Try again",
                    action: { Task { await loadForces() } }
                )
            } else {
                roster
            }
        }
        .environment(\.sideNames, SideNames(loadedSession))
        .navigationTitle("Force")
        .accessibilityIdentifier("force.as.list")
        .task(id: dependencies.sessionRevision) {
            guard previewUnits == nil else { return }
            await loadForces()
        }
        .sheet(item: $selection) { selection in
            UnitFocusSheet(
                unit: selection.unit,
                session: selection.session,
                isReadOnly: true
            )
        }
        .sheet(isPresented: $managingSaved) {
            PlaySavedForcesSheet()
        }
        .sheet(isPresented: $addingMini) {
            PlayCardEntrySheet(onSave: saveMini)
        }
        .sheet(isPresented: $editingCollection) {
            CollectionEditSheet(
                boxes: dependencies.boxSets,
                initial: dependencies.preferences.collection,
                onSave: { owned in
                    dependencies.preferences.recordCollection(owned)
                    dependencies.logger.info(
                        "collection saved boxes=\(owned.boxes.count) singles=\(owned.singles.count)",
                        category: "force"
                    )
                }
            )
        }
    }

    private var roster: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: TMSpace.xl) {
                contextLabel
                let sides = loadedSession?.sideIds ?? SideId.missionPair
                ForEach(sides, id: \.self) { side in
                    sideSection(side)
                }
                if sides.count == 2 {
                    PVBalanceBar(
                        sideA: PlayForceMath.pointValue(of: sides[0], in: units),
                        sideB: PlayForceMath.pointValue(of: sides[1], in: units)
                    )
                }
                ForceCollectionSection(
                    collection: dependencies.preferences.collection,
                    boxes: dependencies.boxSets,
                    onEdit: { editingCollection = true },
                    onAddMini: { addingMini = true }
                )
                // Saved forces live with Play mode (PM9), so the entry follows the same flag.
                if dependencies.releaseSurface.isEnabled(.playMode) {
                    PlaySavedForcesRow(identifier: "force.as.savedForces") { managingSaved = true }
                }
            }
            .padding(TMSpace.lg)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
    }

    private var contextLabel: some View {
        Text(loadedSession == nil ? "Ridge Line roster" : "In this match")
            .font(TMFont.detail.weight(.semibold))
            .padding(.horizontal, TMSpace.md)
            .padding(.vertical, TMSpace.xs)
            .background(Color.secondary.opacity(0.12), in: Capsule())
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private func sideSection(_ side: SideId) -> some View {
        let sideUnits = units.filter { $0.side == side }
        if !sideUnits.isEmpty {
            VStack(alignment: .leading, spacing: TMSpace.sm) {
                Eyebrow(sideNames(side)) {
                    HStack(spacing: TMSpace.sm) {
                        SideBadge(side: side)
                        Text("PV \(PlayForceMath.pointValue(of: side, in: units))")
                            .font(TMFont.stat)
                            .monospacedDigit()
                    }
                }
                ForEach(sideUnits) { unit in
                    ForceUnitCard(
                        unit: unit,
                        accessibilityIdentifier: "force.as.unit.\(unit.name)"
                    ) {
                        open(unit)
                    }
                    .background {
                        Color.clear
                            .frame(width: 1, height: 1)
                            .accessibilityElement()
                            .accessibilityIdentifier("force.as.unit.\(unit.id.uuidString)")
                            .accessibilityLabel(unit.name)
                    }
                }
            }
        }
    }

    private func open(_ unit: MatchUnitState) {
        let session = loadedSession ?? MatchSession(
            scenarioId: .ridgeLine,
            ruleset: .ridgeLine,
            units: units,
            forcesLoaded: true
        )
        selection = ForceSelection(unit: unit, session: session)
    }

    /// Saves the card and counts one of that mini as owned.
    private func saveMini(_ face: CardFaceDTO) {
        do {
            try dependencies.userContent.saveUserCard(face)
            dependencies.reloadUserCards()
            var owned = dependencies.preferences.collection ?? .empty
            owned.addSingle(face.name)
            dependencies.preferences.recordCollection(owned)
        } catch {
            dependencies.logger.error("save mini: \(error)", category: "persistence")
        }
    }

    private func loadForces() async {
        do {
            if let session = try MatchStore.loadActive(from: dependencies.matchSessions) {
                loadedSession = session
                units = session.units
            } else {
                let scenario = try dependencies.content.ridgeLineScenario()
                loadedSession = nil
                units = GuidedScenarioFactory.makeUnits(from: scenario)
            }
            loadError = nil
            didLoad = true
        } catch {
            loadError = error.localizedDescription
            units = []
            loadedSession = nil
            didLoad = true
        }
    }
}

private struct ForceSelection: Identifiable {
    var unit: MatchUnitState
    var session: MatchSession
    var id: UUID { unit.id }
}

private struct PVBalanceBar: View {
    @Environment(\.sideNames) private var sideNames
    var sideA: Int
    var sideB: Int

    var body: some View {
        let total = max(sideA + sideB, 1)
        let gap = abs(sideA - sideB)
        VStack(alignment: .leading, spacing: TMSpace.sm) {
            Eyebrow("PV balance")
            HStack(spacing: TMSpace.sm) {
                SideBadge(side: .lanceA)
                GeometryReader { geo in
                    HStack(spacing: 2) {
                        Capsule()
                            .fill(TMColor.sideA)
                            .frame(width: geo.size.width * CGFloat(sideA) / CGFloat(total))
                        Capsule()
                            .fill(TMColor.sideB)
                            .frame(width: geo.size.width * CGFloat(sideB) / CGFloat(total))
                    }
                }
                .frame(height: 10)
                .accessibilityHidden(true)
                SideBadge(side: .lanceB)
            }
            Text(caption(gap: gap))
                .font(TMFont.detail)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Point value balance. \(sideNames(.lanceA)) \(sideA), \(sideNames(.lanceB)) \(sideB). \(caption(gap: gap))")
    }

    private func caption(gap: Int) -> String {
        // Says who is ahead and by how much; "Gap 3 — even" read as jargon.
        if gap == 0 { return "Even match: both sides have \(sideA) PV." }
        let leader = sideA > sideB ? sideNames(.lanceA) : sideNames(.lanceB)
        if gap <= 5 { return "Even match. \(leader) has \(gap) more PV." }
        return "\(leader) has \(gap) more PV."
    }
}

#if DEBUG
#Preview("Force") {
    PlayPreviewHost {
        NavigationStack {
            ForceListView(previewUnits: [PreviewFixtures.shadowHawk, PreviewFixtures.locust])
        }
    }
}
#endif
