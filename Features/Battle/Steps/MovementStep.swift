import SwiftUI
import MechBuddyDomain

struct MovementStep: View {
    var session: MatchSession
    var coach: BattleCoach
    var showsUnits: Bool = true
    var onSetMove: (UUID, MovementMode) -> Void
    var onReviseMove: (UUID, MovementMode) -> Void
    var onOpenUnit: (MatchUnitState) -> Void

    @State private var showTable = false
    @State private var lastChoice: String?
    /// The active side picks which of its ’Mechs moves next (Alpha Strike lets players choose).
    @State private var chosenUnitId: UUID?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private var candidates: [MatchUnitState] {
        AlphaStrikePhaseEngine.unitsNeedingMove(side: session.activeSide, units: session.units)
    }

    /// Three or four sides: one tight line per 'Mech in the move order and the table list, so a whole table fits one
    /// portrait screen (PlayModeSpec § 8.6, as the roster does). Accessibility sizes keep the roomy rows.
    private var isDense: Bool { session.sides.count > 2 && !dynamicTypeSize.isAccessibilitySize }

    private var current: MatchUnitState? {
        candidates.first { $0.id == chosenUnitId } ?? candidates.first
    }

    private var coachMessage: String {
        if coach.movementComplete { return "Every ’Mech’s move is set. Change any of them before you start shooting." }
        if let current, session.isBot(current.side) {
            return "Move the bot’s ’Mech as its order says, then tap Done. Pick a tile instead to overrule it."
        }
        return candidates.count > 1
            ? "Pick which ’Mech moves, measure on the table, then tap how it moved."
            : "Measure on the table, then tap how it moved."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: verticalSizeClass == .compact ? TMSpace.md : TMSpace.lg) {
            CoachPrompt(
                title: coach.movementComplete
                    ? "Moves locked in"
                    : coach.otherMechStillToMove
                        ? "\(session.displayName(of: session.activeSide))’s other ’Mech"
                        : "\(session.displayName(of: session.activeSide)) moves",
                // "Everyone has moved" read wrong when a ’Mech stood still.
                message: coachMessage,
                side: session.activeSide,
                accessibilityIdentifier: "as.battle.table"
            )
            wreckNotice
            if let current {
                moverCard(current)
                    .transition(reduceMotion ? .opacity : .move(edge: .trailing).combined(with: .opacity))
            }
            orderSection
            if showsUnits {
                tableSection
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .tmAnimation(TMMotion.state, value: current?.id)
        .tmHaptic(.dieFaceSelected, trigger: lastChoice, when: { $0 != nil })
        .onAppear {
            if sizeClass == .regular {
                showTable = true
            }
        }
    }

    @ViewBuilder
    private var wreckNotice: some View {
        let wrecks = session.units.filter { $0.combatStatus == .destroyedPendingEnd }
        if !wrecks.isEmpty {
            VStack(alignment: .leading, spacing: TMSpace.sm) {
                ForEach(wrecks) { unit in
                    HStack(spacing: TMSpace.sm) {
                        Text(unit.name)
                            .font(TMFont.cardTitle)
                        StatusChip(kind: .wrecked)
                    }
                }
            }
        }
    }

    private func moverCard(_ unit: MatchUnitState) -> some View {
        let move = PrintedMove(unit.effectiveMV)
        return TMCard(edgeColor: TMColor.side(unit.side), isRaised: true) {
            VStack(alignment: .leading, spacing: verticalSizeClass == .compact ? TMSpace.sm : TMSpace.md) {
                if verticalSizeClass != .compact {
                    Eyebrow("Now moving")
                }
                ViewThatFits(in: .horizontal) {
                    moverTitleRow(unit, move: move, stacked: false)
                    moverTitleRow(unit, move: move, stacked: true)
                }
                if let order = session.botMoveOrder(for: unit) {
                    botOrder(order, unit: unit)
                }
                if verticalSizeClass == .compact, !unit.isImmobile {
                    EmptyView()
                } else if unit.isShutdown {
                    Text("Shut down from heat. It can’t move or shoot this turn, and restarts in the End Phase.")
                        .font(TMFont.body)
                        .fixedSize(horizontal: false, vertical: true)
                    StatusChip(kind: .shutdown)
                } else if unit.isImmobile {
                    Text("Can’t move this turn")
                        .font(TMFont.body)
                    StatusChip(kind: .immobile)
                } else if let move {
                    Text(move.summary)
                        .font(TMFont.readoutM)
                        .accessibilityLabel(move.spokenSummary)
                }
                if session.mustWithdraw(unit), !unit.isImmobile {
                    withdrawNotice(unit)
                }
                if unit.heat > 0, !unit.isShutdown {
                    Label(
                        "Heat \(unit.heat): \(2 * unit.heat)″ less walking\(unit.heat >= 2 ? ", 1 easier to hit" : ""). Jumping isn’t affected.",
                        systemImage: "thermometer.medium"
                    )
                    .font(TMFont.detail)
                    .foregroundStyle(TMColor.warning)
                    .fixedSize(horizontal: false, vertical: true)
                }
                if !unit.isImmobile, !unit.isShutdown, verticalSizeClass != .compact {
                    Text(MoveChoiceMeaning.rule)
                        .font(TMFont.detail)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("as.battle.move.rule")
                }
                LazyVGrid(columns: columns, spacing: TMSpace.sm) {
                    ForEach(unit.legalMovementModes, id: \.self) { mode in
                        moveTile(mode: mode, unit: unit, move: unit.isImmobile ? nil : move)
                    }
                }
            }
        }
    }

    /// The bot's order and one tap to record it [HOUSE].
    private func botOrder(_ order: BotMoveOrder, unit: MatchUnitState) -> some View {
        VStack(alignment: .leading, spacing: TMSpace.sm) {
            Label(order.text, systemImage: "cpu")
                .font(TMFont.body.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            Text(order.reason)
                .font(TMFont.detail)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if let mode = BotMoveFallback.mode(for: order.mode, legal: unit.legalMovementModes) {
                if mode != order.mode {
                    Text("That move isn’t open to it this turn. Next best:")
                        .font(TMFont.detail)
                        .foregroundStyle(TMColor.warning)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button("Done: \(tileVerb(mode))") {
                    lastChoice = "\(unit.id.uuidString)-\(mode.rawValue)"
                    onSetMove(unit.id, mode)
                }
                .buttonStyle(.borderedProminent)
                .tint(TMColor.side(unit.side))
                .frame(minHeight: 44)
                .accessibilityIdentifier("as.battle.bot.move.done")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("as.battle.bot.order")
    }

    /// Name row. Landscape puts the move stats on it so the tiles stay above the fold; in the narrow
    /// table-view column they drop under the name instead of wrapping it.
    @ViewBuilder
    private func moverTitleRow(_ unit: MatchUnitState, move: PrintedMove?, stacked: Bool) -> some View {
        let showsStats = verticalSizeClass == .compact && !unit.isImmobile && move != nil
        let identity = HStack(spacing: TMSpace.sm) {
            SideBadge(side: unit.side)
            if let mini = unit.mini {
                MiniDot(marker: mini, size: 18)
            }
            Text(unit.name)
                .font(TMFont.stepTitle)
                .lineLimit(2)
        }
        if let move, showsStats {
            if stacked {
                VStack(alignment: .leading, spacing: TMSpace.xxs) {
                    identity
                    Text(move.summary)
                        .font(TMFont.cardTitle)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel(move.spokenSummary)
                }
            } else {
                HStack(spacing: TMSpace.sm) {
                    identity
                    Spacer(minLength: TMSpace.sm)
                    Text(move.summary)
                        .font(TMFont.cardTitle)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel(move.spokenSummary)
                }
            }
        } else {
            identity
        }
    }

    /// Forced Withdrawal. Leaving the table is recorded from the ’Mech's own sheet, which asks first.
    private func withdrawNotice(_ unit: MatchUnitState) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: TMSpace.sm) {
                withdrawLabel
                Spacer(minLength: TMSpace.sm)
                leaveTableButton(unit)
            }
            VStack(alignment: .leading, spacing: TMSpace.xs) {
                withdrawLabel
                leaveTableButton(unit)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("as.battle.withdraw")
    }

    private var withdrawLabel: some View {
        Label("Crippled: move toward your own edge. You can still shoot.", systemImage: "figure.walk.departure")
            .font(TMFont.detail.weight(.semibold))
            .foregroundStyle(TMColor.warning)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func leaveTableButton(_ unit: MatchUnitState) -> some View {
        Button("Left the table?") {
            onOpenUnit(unit)
        }
        .font(TMFont.detail.weight(.semibold))
        .frame(minHeight: 44)
        .accessibilityHint("Opens \(unit.name) to record that it left the table")
    }

    /// Move tiles across: one at accessibility sizes, four only where the step has the full width (iPad), otherwise two.
    /// Phone landscape puts the step in a ~300 pt column, where four across crushed the labels to one character a line.
    static func tileColumnCount(isAccessibilitySize: Bool, isRegularWidth: Bool, isCompactHeight: Bool) -> Int {
        if isAccessibilitySize { return 1 }
        if isRegularWidth && !isCompactHeight { return 4 }
        return 2
    }

    private var columns: [GridItem] {
        let count = Self.tileColumnCount(
            isAccessibilitySize: dynamicTypeSize.isAccessibilitySize,
            isRegularWidth: sizeClass == .regular,
            isCompactHeight: verticalSizeClass == .compact
        )
        // A minimum width keeps labels from wrapping a character at a time.
        return Array(repeating: GridItem(.flexible(minimum: count == 1 ? 0 : 110), spacing: TMSpace.sm), count: count)
    }

    private func moveTile(mode: MovementMode, unit: MatchUnitState, move: PrintedMove?) -> some View {
        let verb = unit.isImmobile && mode == .standstill ? "Stays put" : tileVerb(mode)
        return Button {
            lastChoice = "\(unit.id.uuidString)-\(mode.rawValue)"
            onSetMove(unit.id, mode)
        } label: {
            VStack(alignment: .leading, spacing: TMSpace.xs) {
                Image(systemName: icon(mode))
                    .font(.title3)
                    .accessibilityHidden(true)
                Text(verb)
                    .font(TMFont.cardTitle)
                if let detail = move?.detail(for: mode) {
                    Text(detail)
                        .font(TMFont.detail)
                        .foregroundStyle(.secondary)
                }
                if let note = combatNote(mode, unit: unit) {
                    Text(note)
                        .font(TMFont.detail)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .padding(TMSpace.sm)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.roundedRectangle)
        .tint(TMColor.side(unit.side))
        .accessibilityLabel(tileLabel(mode: mode, unit: unit, move: move))
        .accessibilityIdentifier("as.battle.move.\(mode.rawValue)")
    }

    private var orderSection: some View {
        VStack(alignment: .leading, spacing: isDense ? TMSpace.xs : TMSpace.md) {
            Eyebrow("Move order this turn")
            ForEach(moveOrder) { entry in
                orderRow(entry)
            }
        }
    }

    private func orderRow(_ entry: MoveOrderEntry) -> some View {
        HStack(spacing: TMSpace.sm) {
            SideBadge(side: entry.unit.side)
            if isDense {
                // One line: short name, then the marker or recorded move.
                HStack(alignment: .firstTextBaseline, spacing: TMSpace.sm) {
                    Text(StatusChip.Kind.short(entry.unit.name))
                        .font(TMFont.cardTitle)
                        .lineLimit(1)
                    Text(entry.marker.label(recordedMoveName(entry.unit.movementMode)))
                        .font(TMFont.detail)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            } else {
                VStack(alignment: .leading, spacing: TMSpace.xxs) {
                    Text(entry.unit.name)
                        .font(TMFont.cardTitle)
                    Text(entry.marker.label(recordedMoveName(entry.unit.movementMode)))
                        .font(TMFont.detail)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: TMSpace.sm)
            if entry.marker == .done {
                changeMenu(entry.unit)
            } else if entry.unit.side == session.activeSide, entry.unit.id != current?.id {
                Button("Move this one") {
                    chosenUnitId = entry.unit.id
                }
                .font(TMFont.detail.weight(.semibold))
                .frame(minHeight: 44)
                .accessibilityLabel("Move \(entry.unit.name) instead")
            }
        }
        .accessibilityElement(
            children: entry.marker == .done || (entry.unit.side == session.activeSide && entry.unit.id != current?.id)
                ? .contain : .combine
        )
        .accessibilityIdentifier("as.battle.moveOrder.\(entry.unit.id.uuidString)")
    }

    private func changeMenu(_ unit: MatchUnitState) -> some View {
        Menu {
            ForEach(unit.legalMovementModes, id: \.self) { mode in
                Button(menuTitle(mode)) {
                    onReviseMove(unit.id, mode)
                }
            }
        } label: {
            Text("Change")
                .font(TMFont.detail.weight(.semibold))
                .frame(minHeight: 44)
        }
        .accessibilityLabel("Change move for \(unit.name)")
    }

    private var tableSection: some View {
        VStack(alignment: .leading, spacing: TMSpace.md) {
            Button {
                showTable.toggle()
            } label: {
                HStack {
                    Eyebrow("On the table")
                    Image(systemName: showTable ? "chevron.up" : "chevron.down")
                        .font(TMFont.detail.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("On the table")
            .accessibilityValue(showTable ? "Expanded" : "Collapsed")
            if showTable {
                ForEach(session.units.filter { $0.combatStatus != .removed }) { unit in
                    UnitRowCard(
                        unit: unit,
                        isActiveSide: unit.side == session.activeSide && unit.id == current?.id,
                        accessibilityIdentifier: "as.battle.unit.\(unit.id.uuidString)",
                        isDense: session.sides.count > 2,
                        action: { onOpenUnit(unit) }
                    )
                }
            }
        }
    }

    private var moveOrder: [MoveOrderEntry] {
        let active = session.units.filter { $0.combatStatus == .active }
        var remaining: [SideId: [MatchUnitState]] = [:]
        for side in session.sideIds {
            remaining[side] = active.filter { $0.side == side && !$0.hasMovedThisTurn }
        }
        // The chosen ’Mech is "Now"; the rest of its side follows.
        if let current, var queue = remaining[current.side],
           let index = queue.firstIndex(where: { $0.id == current.id }) {
            queue.insert(queue.remove(at: index), at: 0)
            remaining[current.side] = queue
        }
        // Same order the reducer enforces, including uneven numbers moving in proportion.
        var upcoming: [MatchUnitState] = []
        let sequence = session.initiativeOrder.isEmpty
            ? AlphaStrikePhaseEngine.movementSequence(firstToMove: session.activeSide, units: session.units)
            : AlphaStrikePhaseEngine.movementSequence(order: session.initiativeOrder, units: session.units)
        let movedCount = AlphaStrikePhaseEngine.movesRecorded(units: session.units)
        for side in sequence.dropFirst(movedCount) {
            guard var queue = remaining[side], !queue.isEmpty else { continue }
            upcoming.append(queue.removeFirst())
            remaining[side] = queue
        }
        var entries = upcoming.enumerated().map { index, unit in
            MoveOrderEntry(unit: unit, marker: index == 0 ? .now : index == 1 ? .next : .later)
        }
        let done = active.filter(\.hasMovedThisTurn)
        entries.append(contentsOf: done.map { MoveOrderEntry(unit: $0, marker: .done) })
        return entries
    }

    private func tileVerb(_ mode: MovementMode) -> String {
        switch mode {
        case .standstill: "Stood still"
        case .ground: "Walk"
        case .sprint: "Sprint"
        case .jump: "Jump"
        case .unset: "Move"
        }
    }

    private func menuTitle(_ mode: MovementMode) -> String {
        switch mode {
        case .standstill: "Stood still"
        case .ground: "Walk"
        case .sprint: "Sprint"
        case .jump: "Jump"
        case .unset: "Not recorded"
        }
    }

    private func icon(_ mode: MovementMode) -> String {
        switch mode {
        case .standstill: "figure.stand"
        case .ground, .unset: "figure.walk"
        case .sprint: "figure.run"
        case .jump: "arrow.up.forward"
        }
    }

    private func combatNote(_ mode: MovementMode, unit: MatchUnitState) -> String? {
        guard !unit.isImmobile else { return nil }
        return MoveChoiceMeaning.note(
            mode: mode,
            ground: unit.toHitModifier(for: .ground),
            jump: unit.toHitModifier(for: .jump)
        )
    }

    private func tileLabel(mode: MovementMode, unit: MatchUnitState, move: PrintedMove?) -> String {
        if unit.isImmobile { return "Stays put" }
        let choice = move?.spokenChoice(mode) ?? tileVerb(mode)
        let spoken = MoveChoiceMeaning.spoken(
            mode: mode,
            ground: unit.toHitModifier(for: .ground),
            jump: unit.toHitModifier(for: .jump)
        )
        guard !spoken.isEmpty else { return choice }
        let joiner = choice.hasSuffix(".") ? " " : ". "
        return choice + joiner + spoken
    }
}

/// What each move does to this ’Mech’s shot and to shots against it. The number is its TMM for that choice.
enum MoveChoiceMeaning {
    static let rule = "Under 1″ counts as standing still. Enemies ignore its TMM, and its own shots are 1 easier. Walk stays on the ground. Jump, when the card has a j, is a straight hop that ignores woods and hills."
    static let tmmHelp = "Added to shots against this ’Mech when it moved at least 1″. Standing still drops it, and its own shots are 1 easier."

    static func note(mode: MovementMode, ground: Int, jump: Int) -> String? {
        switch mode {
        case .standstill:
            return ground > 0 ? "Easier to hit. Its shot is 1 easier." : "Its shot is 1 easier."
        case .ground:
            return ground > 0 ? "Along the ground. Harder to hit by \(ground)." : "Along the ground. Shoots normally."
        case .sprint:
            return ground > 0 ? "Along the ground, farther. Harder to hit by \(ground). Can’t shoot." : "Along the ground, farther. Can’t shoot."
        case .jump:
            return "Straight hop. Ignores woods and hills. Harder to hit by \(jump). Its shot is 2 harder."
        case .unset:
            return nil
        }
    }

    /// To-hit half for VoiceOver. Sprint’s distance line already says it can’t shoot.
    static func spoken(mode: MovementMode, ground: Int, jump: Int) -> String {
        switch mode {
        case .sprint:
            return ground > 0 ? "Harder to hit by \(ground)" : ""
        default:
            return note(mode: mode, ground: ground, jump: jump) ?? ""
        }
    }
}

private struct MoveOrderEntry: Identifiable {
    var unit: MatchUnitState
    var marker: Marker

    var id: UUID { unit.id }

    enum Marker {
        case now
        case next
        case later
        case done

        func label(_ recorded: String) -> String {
            switch self {
            case .now: "Now"
            case .next: "Next"
            case .later: "Later"
            case .done: recorded
            }
        }
    }
}

/// The bot's move, or the nearest legal one when its pick isn't open (no jump jets, can't sprint).
enum BotMoveFallback {
    static func mode(for wanted: MovementMode, legal: [MovementMode]) -> MovementMode? {
        let order: [MovementMode] = switch wanted {
        case .jump, .sprint: [wanted, .ground, .standstill]
        case .ground: [.ground, .standstill]
        case .standstill, .unset: [wanted, .standstill]
        }
        return order.first { legal.contains($0) } ?? legal.first { $0 != .unset }
    }
}

#if DEBUG
#Preview("Movement") {
    ScrollView {
        MovementStep(
            session: PreviewFixtures.session(phase: .movement),
            coach: BattleCoach(session: PreviewFixtures.session(phase: .movement)),
            onSetMove: { _, _ in },
            onReviseMove: { _, _ in },
            onOpenUnit: { _ in }
        )
        .padding()
    }
}
#endif
