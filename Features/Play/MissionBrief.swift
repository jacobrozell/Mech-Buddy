import SwiftUI
import MechBuddyData
import MechBuddyDomain

/// Mission summary used by the Up next card and the mission sheet:
/// what it unlocks, who fights, and the play button.
struct MissionBrief: View {
    struct Link {
        var title: String
        var identifier: String
        var action: () -> Void
    }

    var stop: MissionStop
    var mission: GuidedScenarioDTO?
    /// The mission sheet: adds Objective and Tips, and labels Forces. The Up next card stays compact.
    var showsDetails: Bool = false
    /// Bordered-prominent when true; bordered when a game in progress owns the screen.
    var prominent: Bool = true
    var hasGameInProgress: Bool = false
    var onPlay: (() -> Void)?
    /// False when the caller pins the play button itself (the landscape mission sheet).
    var showsPlayInline: Bool = true
    var links: [Link] = []

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(AppDependencies.self) private var dependencies

    var body: some View {
        VStack(alignment: .leading, spacing: TMSpace.md) {
            VStack(alignment: .leading, spacing: TMSpace.xs) {
                Eyebrow("\(stop.label) · \(stop.statusText)")
                Text(stop.title)
                    .font(TMFont.stepTitle)
                    .accessibilityAddTraits(.isHeader)
                if let meta = metaLine {
                    Text(meta)
                        .font(TMFont.detail)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if showsDetails, let mission {
                objective(mission)
            }
            if !stop.unlocks.isEmpty {
                VStack(alignment: .leading, spacing: TMSpace.xs) {
                    Text(showsDetails || stop.number == 1 ? "You’ll learn" : "Unlocks")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    UnlockChips(rules: stop.unlocks)
                }
            }
            if showsDetails, let notes = mission?.coachNotes, !notes.isEmpty {
                tips(notes)
            }
            if let mission, let force {
                if showsDetails {
                    sectionTitle("Forces")
                }
                if force.canChoose {
                    boxPicker(mission)
                } else if let boxId = force.boxId {
                    Text(MissionBoxForce.caption(boxId))
                        .font(TMFont.detail)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("as.modeHome.boxForce.caption")
                }
                let sideA = force.sides.lanceA.map { PlayForceMath.shortName($0.name) }
                let sideB = force.sides.lanceB.map { PlayForceMath.shortName($0.name) }
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: TMSpace.sm) {
                        roster(.lanceA, names: sideA)
                        roster(.lanceB, names: sideB)
                    }
                } else {
                    HStack(alignment: .top, spacing: TMSpace.md) {
                        roster(.lanceA, names: sideA)
                        Text("vs")
                            .font(TMFont.detail)
                            .foregroundStyle(.secondary)
                        roster(.lanceB, names: sideB)
                    }
                }
                if let check = miniCheck(for: mission) {
                    minisLine(check)
                }
                if showsDetails, let layout = mission.layout {
                    sectionTitle(MissionBriefCopy.mapSectionTitle(openTable: force.openTable))
                    MissionMapsSection(
                        layout: layout,
                        ownedMaps: ownedMapNames,
                        missionId: mission.scenarioId,
                        printedMapsRequired: !force.openTable
                    )
                }
            }
            if stop.state == .locked, let soon = stop.comingSoon {
                Text(soon)
                    .font(TMFont.detail)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if showsPlayInline, let onPlay, stop.state != .locked {
                playButton(onPlay)
            }
            if !links.isEmpty {
                HStack(spacing: TMSpace.lg) {
                    ForEach(links, id: \.identifier) { link in
                        Button(action: link.action) {
                            HStack(spacing: TMSpace.xs) {
                                Text(link.title)
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .accessibilityHidden(true)
                            }
                            .frame(minHeight: 44)
                        }
                        .font(TMFont.detail)
                        .buttonStyle(.borderless)
                        .accessibilityIdentifier(link.identifier)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var force: MissionBoxForce.Resolved? {
        guard let mission else { return nil }
        let owned = Set((dependencies.preferences.collection?.boxes ?? [:]).compactMap { $0.value > 0 ? $0.key : nil })
        return MissionBoxForce.resolve(
            scenario: mission,
            ownedBoxIds: owned,
            preferred: dependencies.preferences.boxForces[mission.scenarioId]
        )
    }

    private func boxPicker(_ mission: GuidedScenarioDTO) -> some View {
        Picker("Your ’Mechs", selection: Binding(
            get: { force?.boxId ?? MissionBoxForce.alphaStrikeBox },
            set: { dependencies.preferences.boxForces[mission.scenarioId] = $0 }
        )) {
            Text(MissionBoxForce.shortTitle(MissionBoxForce.alphaStrikeBox)).tag(MissionBoxForce.alphaStrikeBox)
            Text(MissionBoxForce.shortTitle(MissionBoxForce.agoac)).tag(MissionBoxForce.agoac)
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("as.modeHome.boxForce")
    }

    private var metaLine: String? {
        guard let mission else { return nil }
        let size = "\(mission.sides.lanceA.count) vs \(mission.sides.lanceB.count)"
        var parts = [size]
        if let minutes = mission.estimatedMinutes { parts.append("about \(minutes) min") }
        if let turns = mission.ruleset.maxTurns { parts.append("\(turns) turns") }
        return parts.joined(separator: " · ")
    }

    /// Map names the player has, or `nil` before they've recorded a collection.
    private var ownedMapNames: [String]? {
        guard let owned = dependencies.preferences.collection else { return nil }
        return CollectionMath.ownedMaps(owned, boxes: dependencies.boxSets).map(\.name)
    }

    /// Only once the player has recorded a collection (onboarding or the Force tab).
    private func miniCheck(for mission: GuidedScenarioDTO) -> MiniCheck? {
        guard let owned = dependencies.preferences.collection else { return nil }
        let sides = force?.sides ?? mission.sides
        let forces = (sides.lanceA + sides.lanceB).map(\.name)
        return CollectionMath.miniCheck(
            forces: forces, collection: owned, boxes: dependencies.boxSets, standIns: dependencies.standIns
        )
    }

    private func minisLine(_ check: MiniCheck) -> some View {
        VStack(alignment: .leading, spacing: TMSpace.xs) {
            if showsDetails {
                sectionTitle("Your minis")
            }
            Label {
                Text(check.summary)
                    .font(TMFont.detail)
                    .foregroundStyle(check.hasAll ? Color.primary : Color.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: check.hasAll ? "checkmark.circle.fill" : "figure.stand")
                    .foregroundStyle(check.hasAll ? TMColor.success : Color.secondary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Your minis. \(check.summary)")
        .accessibilityIdentifier("as.modeHome.minis")
    }

    private var playTitle: String {
        if hasGameInProgress { return "Start new \(stop.title)" }
        switch stop.state {
        case .cleared: return "Play again"
        // Playable but not the one the path points at: starting it out of order is fine.
        case .open: return "Skip ahead to \(stop.title)"
        case .next, .locked: return "Play \(stop.title)"
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .accessibilityAddTraits(.isHeader)
    }

    private func objective(_ mission: GuidedScenarioDTO) -> some View {
        VStack(alignment: .leading, spacing: TMSpace.xs) {
            sectionTitle("Objective")
            if let summary = mission.winningSummary {
                Text(summary)
                    .font(TMFont.body)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Label(
                mission.ruleset.maxTurns.map { "Turn limit: \($0) turns" } ?? "No turn limit",
                systemImage: "hourglass"
            )
            .font(TMFont.detail)
            .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("as.modeHome.missionSheet.objective")
    }

    private func tips(_ notes: [String]) -> some View {
        VStack(alignment: .leading, spacing: TMSpace.xs) {
            sectionTitle("Tips")
            ForEach(notes, id: \.self) { note in
                HStack(alignment: .firstTextBaseline, spacing: TMSpace.sm) {
                    Image(systemName: "lightbulb")
                        .font(.caption)
                        .foregroundStyle(TMColor.signal)
                        .accessibilityHidden(true)
                    Text(note)
                        .font(TMFont.detail)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("as.modeHome.missionSheet.tips")
    }

    private var playIdentifier: String {
        stop.id == ScenarioId.ridgeLine.rawValue ? "as.modeHome.ridgeLine" : "as.modeHome.mission.\(stop.id)"
    }

    @ViewBuilder
    func playButton(_ action: @escaping () -> Void) -> some View {
        if prominent && !hasGameInProgress {
            PrimaryActionButton(
                title: playTitle,
                tint: TMColor.signal,
                accessibilityIdentifier: playIdentifier,
                action: action
            )
        } else {
            SecondaryActionButton(
                title: playTitle,
                accessibilityIdentifier: playIdentifier,
                action: action
            )
        }
    }

    private func roster(_ side: SideId, names: [String]) -> some View {
        VStack(alignment: .leading, spacing: TMSpace.xs) {
            SideTag(side: side)
            // Commas wrap cleanly; a " · " list could start its second line with a dot.
            Text(names.joined(separator: ", "))
                .font(TMFont.detail)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// The Up next card that hangs under the current node, with a small pointer up to it.
struct UpNextCard<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(TMSpace.lg)
            .background(TMColor.surfaceCard, in: RoundedRectangle(cornerRadius: TMRadius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: TMRadius.card, style: .continuous)
                    .strokeBorder(TMColor.signal.opacity(0.55), lineWidth: 1.5)
            }
            .overlay(alignment: .top) {
                Pointer()
                    .fill(TMColor.surfaceCard)
                    .overlay(Pointer().stroke(TMColor.signal.opacity(0.55), lineWidth: 1.5))
                    .frame(width: 22, height: 11)
                    .offset(y: -10)
                    .accessibilityHidden(true)
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("as.modeHome.upNext")
    }

    /// Open-bottomed triangle so the card's border doesn't cut across it.
    private struct Pointer: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            return path
        }
    }
}

/// Sheet for any node on the path: cleared (play again), open, or coming soon.
struct MissionDetailSheet: View {
    var stop: MissionStop
    var mission: GuidedScenarioDTO?
    var hasGameInProgress: Bool
    var onPlay: () -> Void

    @Environment(\.dismiss) private var dismiss

    @Environment(\.verticalSizeClass) private var verticalSizeClass

    /// Landscape (compact height): icon beside the title, Play pinned at the bottom.
    private var isLandscape: Bool { verticalSizeClass == .compact }

    private var play: (() -> Void)? {
        guard mission != nil, stop.state != .locked else { return nil }
        return {
            dismiss()
            onPlay()
        }
    }

    private var brief: MissionBrief {
        MissionBrief(
            stop: stop,
            mission: mission,
            showsDetails: true,
            hasGameInProgress: hasGameInProgress,
            onPlay: mission == nil ? nil : {
                dismiss()
                onPlay()
            },
            showsPlayInline: !isLandscape
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                if isLandscape {
                    HStack(alignment: .top, spacing: TMSpace.lg) {
                        MissionNode(stop: stop, isCompact: true)
                            .accessibilityHidden(true)
                        brief
                    }
                    .padding(TMSpace.lg)
                } else {
                    VStack(spacing: TMSpace.lg) {
                        MissionNode(stop: stop)
                            .accessibilityHidden(true)
                        brief
                    }
                    .padding(TMSpace.lg)
                }
            }
            .safeAreaInset(edge: .bottom) {
                if isLandscape, let play {
                    brief.playButton(play)
                        .padding(.horizontal, TMSpace.lg)
                        .padding(.vertical, TMSpace.xs)
                        .background(Color(.systemBackground).ignoresSafeArea(edges: .bottom))
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .accessibilityIdentifier("as.modeHome.missionSheet")
    }
}

enum MissionBriefCopy {
    static func mapSectionTitle(openTable: Bool) -> String {
        openTable ? "Table" : "Maps needed"
    }
}
