import SwiftUI
import UIKit
import MechBuddyData
import MechBuddyDomain

struct BattleFlowView: View {
    @Environment(AppDependencies.self) private var dependencies
    @Bindable var store: MatchStore
    @Environment(\.dismiss) private var dismiss
    /// Nil in previews. Play results hand "Edit and play again" back to Play home through it.
    @Environment(PlayMatchCoordinator.self) private var matches: PlayMatchCoordinator?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var showSATOR = false
    @State private var showCrit: MatchUnitState?
    @State private var focusUnit: MatchUnitState?
    @State private var prefillAttackerId: UUID?
    @State private var a1: Int?
    @State private var a2: Int?
    @State private var b1: Int?
    @State private var b2: Int?
    @State private var autoPreview: InitiativeDicePreview?
    /// Three or four sides: dice typed in by round, and the app's roll (§ 6.1).
    @State private var multiRounds: [[SideId: InitiativeEntry.Dice]] = []
    @State private var multiAuto: InitiativeEntry?
    /// Play objective Score step: what each side answered before the dock scores the turn (§ 7.1).
    @State private var objectiveAnswers: [SideId: [ObjectiveScoreEntry]] = [:]
    @State private var showConcede = false
    @State private var concedeCandidate: SideId?

    @State private var showAbandonConfirm = false
    @State private var showSkipConfirm = false
    @State private var showEventLog = false
    /// Clash of Steel: Battlefield Support, Formations and buildings (BoxRulesSheet).
    @State private var showBoxRules = false
    @State private var boxRulesAttackerId: UUID?
    @State private var showBackConfirm = false
    @State private var showDoneShootingConfirm = false
    @State private var focusFollowUp: FocusFollowUp?
    @State private var showBoard = false

    @State private var passSide: SideId?
    @State private var passToken = 0
    @State private var healthBefore: [UUID: Int] = [:]
    @State private var landingUnitID: UUID?
    @State private var wreckToken = 0
    /// Short-lived Undo after each recorded change (a mis-tap on a big tile was easy at the table).
    @State private var undoOffered = false
    @State private var undoOfferToken = 0

    var body: some View {
        screen
            .environment(\.sideNames, SideNames(store.session))
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { battleToolbar }
            .onAppear { openMatch() }
            .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
            .onChange(of: store.session?.status) { _, status in
                if status == .abandoned || store.session == nil {
                    dismiss()
                }
            }
            .onChange(of: store.session?.phase) { _, phase in
                if phase == .initiative {
                    clearDice()
                }
                if phase != .end { objectiveAnswers = [:] }
            }
            .onChange(of: store.session?.turn) { _, _ in
                objectiveAnswers = [:]
            }
            .onChange(of: cue) { previous, next in
                handleCue(previous: previous, next: next)
            }
            .onChange(of: showSATOR) { _, showing in
                handleSolver(showing)
            }
            .onChange(of: store.undoToken) { _, _ in
                offerUndo()
            }
            .tmHaptic(.phaseAdvance, trigger: passToken, when: { $0 > 0 })
            .tmHaptic(.criticalOwed, trigger: cue?.criticalID, when: { $0 != nil })
            .tmHaptic(.unitWrecked, trigger: wreckToken, when: { $0 > 0 })
            .confirmationDialog("Discard this game?", isPresented: $showAbandonConfirm, titleVisibility: .visible) {
                Button("Discard game", role: .destructive) {
                    store.abandon()
                }
                Button("Keep playing", role: .cancel) {}
            } message: {
                Text("You’ll lose this game’s progress. You can start this mission again from Play.")
            }
            .modifier(ConcedeDialogs(store: store, isPicking: $showConcede, candidate: $concedeCandidate))
            .confirmationDialog("Go back a step?", isPresented: $showBackConfirm, titleVisibility: .visible) {
                Button("Go back", role: .destructive) {
                    store.back()
                }
                Button("Stay here", role: .cancel) {}
            } message: {
                Text("This undoes shots, damage, or recorded moves from this step. The rest of the game stays saved.")
            }
            .confirmationDialog("Some ’Mechs have not shot", isPresented: $showDoneShootingConfirm, titleVisibility: .visible) {
                Button("Done shooting anyway") {
                    store.finishCombat()
                }
                Button("Keep shooting", role: .cancel) {}
            } message: {
                Text("They can still fire. Done shooting ends the phase for both sides.")
            }
            .confirmationDialog(
                "Some ’Mechs have no move recorded",
                isPresented: $showSkipConfirm,
                titleVisibility: .visible
            ) {
                Button("Start shooting anyway") {
                    store.skipMovesAndAdvance()
                }
                Button("Keep recording moves", role: .cancel) {}
            } message: {
                Text("A ’Mech with no move counts as walked when shots are worked out. For the right numbers, tap how each one moved.")
            }
            .sheet(isPresented: $showEventLog) {
                EventLogSheet(store: store)
            }
            .sheet(isPresented: $showBoard) {
                if let board = store.scenario.board {
                    BoardSheet(board: board, sideCount: store.session?.sides.count ?? 2)
                        .presentationDetents([.medium, .large])
                }
            }
            .sheet(isPresented: $showBoxRules, onDismiss: {
                // Combat Intuition: open the shot sheet for that 'Mech once this sheet has gone.
                if let id = boxRulesAttackerId {
                    boxRulesAttackerId = nil
                    prefillAttackerId = id
                    showSATOR = true
                }
            }) {
                BoxRulesSheet(store: store) { boxRulesAttackerId = $0 }
            }
            .sheet(isPresented: $showSATOR) {
                if let session = store.session {
                    CombatSolverSheet(
                        session: session,
                        store: store,
                        initialAttackerId: prefillAttackerId
                    )
                }
            }
            .sheet(item: $showCrit) { unit in
                CritSheet(unit: unit, store: store)
            }
            .sheet(item: $focusUnit, onDismiss: {
                switch focusFollowUp {
                case .shot(let id):
                    prefillAttackerId = id
                    showSATOR = true
                case .crit(let unit):
                    showCrit = unit
                case nil:
                    break
                }
                focusFollowUp = nil
            }) { unit in
                if let session = store.session {
                    UnitFocusSheet(
                        unit: unit,
                        session: session,
                        isReadOnly: false,
                        onResolveAttack: { focusFollowUp = .shot(unit.id) },
                        onRollCrit: { focusFollowUp = .crit(unit) },
                        onLeftTable: { store.leaveTable(unitId: unit.id) },
                        onSetInWater: { store.setInWater(unitId: unit.id, $0) }
                    )
                }
            }
            .alert(store.lastErrorTitle, isPresented: Binding(
                get: { store.lastError != nil },
                set: { if !$0 { store.lastError = nil } }
            )) {
                Button("OK", role: .cancel) { store.lastError = nil }
            } message: {
                Text(store.lastError ?? "")
            }
            .environment(\.forcedWithdrawal, store.session?.ruleset.forcedWithdrawal ?? false)
    }

    @ViewBuilder
    private var screen: some View {
        if let session = store.session {
            let coach = BattleCoach(session: session)
            if coach.step == .victory, session.isPlayGame {
                // Play result (PlayModeSpec § 7.4): standings, Play again, Edit and play again. No mission card.
                VictoryView(
                    session: session,
                    onRematch: { store.playAgain(library: dependencies.cardLibrary) },
                    onShowLog: { showEventLog = true },
                    onEditAndPlayAgain: {
                        matches?.editSetup = session.play
                        store.dismissCompleted()
                        dismiss()
                    },
                    onDone: {
                        store.dismissCompleted()
                        dismiss()
                    },
                    onBack: { attemptBack() }
                )
            } else if coach.step == .victory {
                VictoryView(
                    session: session,
                    progress: missionProgress(for: session),
                    onRematch: {
                        store.rematch(
                            from: dependencies.content,
                            force: MissionBoxForceSelection.current(
                                for: session.scenarioId ?? .ridgeLine,
                                dependencies: dependencies,
                                savedUnitNames: session.units.map(\.name)
                            )
                        )
                    },
                    onNextMission: nextMissionId(after: session).map { next in
                        { store.startFresh(next, from: dependencies.content, force: MissionBoxForceSelection.current(for: next, dependencies: dependencies)) }
                    },
                    onShowLog: { showEventLog = true },
                    onDone: {
                        store.dismissCompleted()
                        dismiss()
                    },
                    onBack: { attemptBack() }
                )
                .onAppear {
                    dependencies.preferences.markMissionCompleted(session.scenarioId ?? .ridgeLine)
                }
            } else {
                battle(session, coach: coach)
            }
        } else {
            loadingSkeleton
        }
    }

    /// Missions on the path, in order. Empty when the ladder is off.
    /// The section this mission belongs to: the training path (no stage) or a later stage such as the box
    /// scenarios. Counting the whole catalog made victory say "1 of 6" while Play said "1 of 5".
    private func ladderItems(for session: MatchSession) -> [ScenarioCatalogItemDTO] {
        guard dependencies.releaseSurface.isEnabled(.missionLadder),
              let items = try? dependencies.content.scenarios().scenarios else { return [] }
        let id = (session.scenarioId ?? .ridgeLine).rawValue
        let stage = items.first { $0.id == id }?.stage
        return items
            .filter { $0.stage == stage }
            .sorted { ($0.missionNumber ?? .max) < ($1.missionNumber ?? .max) }
    }

    private func missionProgress(for session: MatchSession) -> VictoryView.MissionProgress? {
        let items = ladderItems(for: session)
        let id = (session.scenarioId ?? .ridgeLine).rawValue
        guard items.count > 1, let index = items.firstIndex(where: { $0.id == id }) else { return nil }
        let done = dependencies.preferences.completedMissions.union([id])
        let next = items.indices.contains(index + 1) ? items[index + 1] : nil
        return VictoryView.MissionProgress(
            number: items[index].missionNumber ?? index + 1,
            total: items.count,
            cleared: items.filter { done.contains($0.id) }.count,
            nextTitle: next?.title,
            nextUnlocks: next?.introduces ?? [],
            nextPlayable: next.map { !$0.gated && $0.bundle != nil } ?? false
        )
    }

    private func nextMissionId(after session: MatchSession) -> ScenarioId? {
        let items = ladderItems(for: session)
        let id = (session.scenarioId ?? .ridgeLine).rawValue
        guard let index = items.firstIndex(where: { $0.id == id }), items.indices.contains(index + 1) else { return nil }
        let next = items[index + 1]
        guard !next.gated, next.bundle != nil else { return nil }
        return ScenarioId(rawValue: next.id)
    }

    private func battle(_ session: MatchSession, coach: BattleCoach) -> some View {
        stage(session, coach: coach)
            .accessibilityIdentifier(coach.step == .tableSetup ? "as.ridge.tablePrep" : "as.battle.screen")
            .background {
                if coach.step == .tableSetup {
                    Color.clear
                        .frame(width: 1, height: 1)
                        .accessibilityElement()
                        .accessibilityIdentifier("as.mission.setup")
                        .accessibilityLabel("Mission setup")
                        .allowsHitTesting(false)
                }
            }
    }

    @ViewBuilder
    private func stage(_ session: MatchSession, coach: BattleCoach) -> some View {
        if BattleStageLayout.usesTable(stageLayout, step: coach.step) {
            // Landscape table (FUTURE-PLAN 1.7): sides in columns on the left, the step and dock on the right.
            HStack(alignment: .top, spacing: 0) {
                BattleRoster(
                    session: session,
                    coach: coach,
                    landingUnitID: landingUnitID,
                    onOpenUnit: { focusUnit = $0 },
                    onShoot: openShot
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                Divider()
                toolColumn(session, coach: coach, showsUnits: false)
                    .frame(width: BattleStageLayout.toolColumnWidth(idiom: UIDevice.current.userInterfaceIdiom))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        } else {
            toolColumn(session, coach: coach, showsUnits: true)
        }
    }

    private func toolColumn(_ session: MatchSession, coach: BattleCoach, showsUnits: Bool) -> some View {
        VStack(spacing: 0) {
            headerInset(session, coach: coach)
            ScrollView {
                ScrollViewReader { proxy in
                    LazyVStack(alignment: .leading, spacing: TMSpace.md) {
                        step(session, coach: coach, showsUnits: showsUnits)
                    }
                    .environment(\.coachDisplay, columnCoachDisplay(session, coach: coach, showsUnits: showsUnits))
                    .task(id: BattleChrome.coachKey(session: session, coach: coach)) {
                        store.noteCoachStep(BattleChrome.coachKey(session: session, coach: coach), turn: session.turn)
                    }
                    .padding(.horizontal, TMSpace.lg)
                    .padding(.vertical, TMSpace.md)
                    .onChange(of: landingUnitID) { _, id in
                        guard showsUnits, let id else { return }
                        if reduceMotion {
                            proxy.scrollTo(id, anchor: .center)
                        } else {
                            withAnimation(TMMotion.drain) {
                                proxy.scrollTo(id, anchor: .center)
                            }
                        }
                    }
                }
            }
            .id(scrollKey(session, coach: coach))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .overlay(alignment: .top) {
                // Overlay, not inset: the pass banner used to push the list ~50 pt and then pull it
                // back, so taps landed on the wrong card.
                if let passSide {
                    SidePassBanner(side: passSide, name: sideName(passSide), controller: store.session?.nextController(of: passSide))
                        .padding(.top, TMSpace.sm)
                        .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                        .allowsHitTesting(false)
                }
            }
            dockInset(session, coach: coach)
                // Sibling of the scroll view, not a safe-area inset. An inset let the next
                // die row, Shoot button, or move list draw under the glass and eat the tap.
                .background(Color(.systemBackground).ignoresSafeArea(edges: .bottom))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .animation(reduceMotion ? TMMotion.reduced : TMMotion.reveal, value: passSide)
    }

    @ViewBuilder
    private func headerInset(_ session: MatchSession, coach: BattleCoach) -> some View {
        if BattleChrome.showsHeader(coach.step) {
            VStack(spacing: 0) {
                BattleStepStrip(
                    turn: session.turn,
                    maxTurns: session.ruleset.maxTurns,
                    phase: session.phase,
                    activeSide: BattleChrome.showsActiveSide(coach.step) && !(coach.step == .movement && coach.movementComplete)
                        ? session.activeSide : nil,
                    activeSideName: session.displayName(of: session.activeSide)
                )
                if session.hasObjective {
                    ObjectiveVPStrip(session: session, objective: session.objective)
                }
            }
        }
    }

    /// Scroll identity per step and side, so each phase opens at its top instead of
    /// inheriting the previous phase's offset.
    private func scrollKey(_ session: MatchSession, coach: BattleCoach) -> String {
        "\(session.turn)-\(coach.step)-\(session.activeSide)-\(coach.pendingCritical?.unitId.uuidString ?? "")"
    }

    @ViewBuilder
    private func dockInset(_ session: MatchSession, coach: BattleCoach) -> some View {
        let primary = primaryButton(session, coach: coach)
        let secondary = secondaryButton(session, coach: coach)
        if primary != nil || secondary != nil {
            BattleDock(
                primary: primary,
                secondary: secondary,
                // Undo shows for a few seconds after each change, then lives only in the ⋯ menu
                // (FUTURE-PLAN §1.4). It rides in the dock row: as a pill above the dock it cost ~50 pt
                // and pushed the list, and floating over the list it hid the control under it.
                leading: undoOffered && store.canUndo
                    ? BattleDockButton(
                        title: "Undo",
                        identifier: "as.battle.undoToast",
                        hint: store.undoMenuTitle,
                        action: {
                            undoOffered = false
                            store.undo()
                        }
                    )
                    : nil,
                tint: BattleChrome.dockTint(session: session, coach: coach)
            )
            .animation(reduceMotion ? TMMotion.reduced : TMMotion.reveal, value: undoOffered)
        }
    }

    private var navigationTitle: String {
        guard let session = store.session else { return store.scenario.title }
        return BattleChrome.navigationTitle(
            scenarioTitle: store.scenario.title,
            session: session,
            coach: BattleCoach(session: session)
        )
    }

    private func coachDisplay(_ session: MatchSession, coach: BattleCoach) -> CoachDisplay {
        BattleChrome.coachDisplay(
            level: dependencies.preferences.coaching,
            scenario: session.scenarioId,
            firstSeenTurn: store.coachFirstSeen[BattleChrome.coachKey(session: session, coach: coach)],
            turn: session.turn
        )
    }

    /// The phone-landscape step column is about 300 pt wide and ~250 pt tall, so the first-time paragraph moves
    /// behind the "?" there and the step's controls stay above the fold.
    private func columnCoachDisplay(_ session: MatchSession, coach: BattleCoach, showsUnits: Bool) -> CoachDisplay {
        let display = coachDisplay(session, coach: coach)
        if !showsUnits, verticalSizeClass == .compact, display == .full { return .brief }
        return display
    }

    private var stageLayout: BattleStageLayout {
        BattleStageLayout.resolve(
            idiom: UIDevice.current.userInterfaceIdiom,
            horizontal: horizontalSizeClass,
            vertical: verticalSizeClass,
            isAccessibilitySize: dynamicTypeSize.isAccessibilitySize
        )
    }

    private func openShot(_ unit: MatchUnitState) {
        prefillAttackerId = unit.id
        showSATOR = true
    }

    @ViewBuilder
    private func step(_ session: MatchSession, coach: BattleCoach, showsUnits: Bool) -> some View {
        if coach.step == .tableSetup {
            TableSetupStep(
                session: session,
                scenario: store.scenario,
                canSwap: coach.canSwapSides,
                onSwap: { store.swapSides() },
                onSetMini: { store.setMini(unitId: $0, mini: $1) }
            )
        } else if let owed = coach.pendingCritical,
                  let unit = session.units.first(where: { $0.id == owed.unitId }) {
            CriticalPendingStep(
                unit: unit,
                rollingSide: session.sideThatHit(unit),
                count: owed.count,
                diceMode: session.diceMode,
                landingUnitID: landingUnitID,
                showsUnit: showsUnits,
                onOpenUnit: { focusUnit = unit }
            )
        } else {
            switch coach.step {
            case .placeMiniatures:
                PlaceMiniaturesStep(
                    session: session,
                    layout: store.scenario.layout,
                    onAssignEdge: { store.assignHomeEdge(side: $0, edge: $1) }
                )
            case .initiative where session.sides.count > 2:
                MultiSideInitiativeStep(
                    sides: session.sidesInGame,
                    rounds: $multiRounds,
                    autoEntry: multiAuto,
                    diceMode: diceModeBinding,
                    onChooseOrder: { order in
                        clearDice()
                        store.agreeInitiativeOrder(order)
                    }
                )
            case .initiative:
                InitiativeStep(
                    preview: autoPreview,
                    a1: $a1,
                    a2: $a2,
                    b1: $b1,
                    b2: $b2,
                    diceMode: diceModeBinding,
                    onClear: clearDice,
                    onAgree: { side in
                        clearDice()
                        store.agreeInitiative(firstToMove: side)
                    }
                )
            case .movement:
                MovementStep(
                    session: session,
                    coach: coach,
                    showsUnits: showsUnits,
                    onSetMove: { store.setMove(unitId: $0, mode: $1) },
                    onReviseMove: { store.reviseMove(unitId: $0, mode: $1) },
                    onOpenUnit: { focusUnit = $0 }
                )
            case .combat:
                CombatStep(
                    session: session,
                    landingUnitID: landingUnitID,
                    showsUnits: showsUnits,
                    onOpenUnit: { focusUnit = $0 },
                    onShoot: openShot
                )
            case .end:
                CleanUpStep(
                    session: session,
                    coach: coach,
                    showsUnits: showsUnits,
                    onOpenUnit: { focusUnit = $0 },
                    objectiveAnswers: $objectiveAnswers
                )
            case .tableSetup, .victory:
                EmptyView()
            }
        }
    }

    private var loadingSkeleton: some View {
        VStack(alignment: .leading, spacing: TMSpace.lg) {
            HStack {
                TurnCounter(turn: 1, maxTurns: 6)
                Spacer()
                PhaseTrack(current: .initiative, identifiesPhases: false)
            }
            TMCard(edgeColor: TMColor.sideA) {
                Text("First ’Mech")
                    .font(TMFont.cardTitle)
                Text("Armor and structure")
                    .font(TMFont.detail)
            }
            TMCard(edgeColor: TMColor.sideB) {
                Text("Second ’Mech")
                    .font(TMFont.cardTitle)
                Text("Armor and structure")
                    .font(TMFont.detail)
            }
        }
        .padding(TMSpace.lg)
        .redacted(reason: .placeholder)
        .accessibilityLabel("Loading the mission")
    }

    @ToolbarContentBuilder
    private var battleToolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Leave") {
                if store.session?.status == .completed {
                    store.dismissCompleted()
                } else {
                    store.leaveAndSave()
                }
                dismiss()
            }
            .accessibilityIdentifier("as.battle.leave")
        }
        ToolbarItemGroup(placement: .topBarTrailing) {
            if store.boxRules != nil {
                Button {
                    showBoxRules = true
                } label: {
                    Image(systemName: "shield.lefthalf.filled")
                }
                .accessibilityLabel("Scenario rules")
                .accessibilityIdentifier("cos.rules.open")
            }
            if store.scenario.board != nil {
                Button {
                    showBoard = true
                } label: {
                    Image(systemName: "map")
                }
                .accessibilityLabel("Board")
                .accessibilityIdentifier("as.battle.board")
            }
            Button {
                showEventLog = true
            } label: {
                Image(systemName: "list.bullet.rectangle")
            }
            .accessibilityLabel("What just happened")
            .accessibilityIdentifier("as.battle.eventLog")
            Menu {
                if store.canUndo {
                    Button(store.undoMenuTitle, systemImage: "arrow.uturn.backward") {
                        store.undo()
                    }
                }
                if store.canBack {
                    Button("Go back a step", systemImage: "chevron.backward") {
                        attemptBack()
                    }
                    .accessibilityIdentifier("as.battle.back")
                }
                if let session = store.session {
                    let coach = BattleCoach(session: session)
                    if coach.canSwapSides {
                        Button("Swap sides", systemImage: "arrow.left.arrow.right") {
                            store.swapSides()
                        }
                    }
                    if coach.step == .movement, !coach.movementComplete, coach.pendingCritical == nil {
                        Button("Skip remaining moves", systemImage: "forward.end") {
                            showSkipConfirm = true
                        }
                    }
                }
                if let session = store.session, session.sides.count > 2, session.status == .active,
                   session.sidesInGame.count > 1 {
                    Button("Concede…", systemImage: "flag") {
                        showConcede = true
                    }
                    .accessibilityIdentifier("as.battle.concede")
                }
                Divider()
                Button("Discard this game", role: .destructive) {
                    showAbandonConfirm = true
                }
            } label: {
                Image(systemName: "ellipsis")
            }
            .accessibilityIdentifier("as.battle.more")
            .accessibilityLabel("More")
        }
    }

    private func primaryButton(_ session: MatchSession, coach: BattleCoach) -> BattleDockButton? {
        if coach.step == .tableSetup {
            return BattleDockButton(
                title: "Start battle",
                identifier: "as.ridge.tableReady",
                specIdentifier: "as.mission.startBattle",
                hint: "Starts the battle.",
                action: { store.markTableReady() }
            )
        }
        if coach.step == .movement, !coach.movementComplete, coach.pendingCritical == nil {
            return nil
        }
        guard let primary = coach.primary else { return nil }
        switch primary {
        case .acknowledgeDeployment:
            return BattleDockButton(
                title: "Miniatures placed",
                identifier: "as.battle.primary",
                hint: "Records that the miniatures are placed.",
                action: { store.acknowledgeDeployment() }
            )
        case .useInitiativeRolls where session.sides.count > 2:
            return multiSidePrimary(session)
        case .rollInitiative where session.sides.count > 2:
            return multiSidePrimary(session)
        case .useInitiativeRolls:
            let winner = InitiativeDice.winner(a1: a1, a2: a2, b1: b1, b2: b2)
            let first = InitiativeDice.firstToMove(a1: a1, a2: a2, b1: b1, b2: b2)
            let allEntered = a1 != nil && a2 != nil && b1 != nil && b2 != nil
            if allEntered, winner == nil {
                return BattleDockButton(
                    title: "Tie — clear and roll again",
                    identifier: "as.battle.primary",
                    specIdentifier: "as.initiative.confirm",
                    hint: "Both sides rolled the same total. Clears the dice so both sides roll again.",
                    action: clearDice
                )
            }
            return BattleDockButton(
                // Lead with who moves: "Side B wins — start moving" read as if Side B moved.
                title: first.map { "\(sideName($0)) moves first — start" } ?? "Enter all four dice",
                identifier: "as.battle.primary",
                specIdentifier: "as.initiative.confirm",
                hint: winner.flatMap { w in first.map { "\(sideName(w)) won initiative. \(sideName($0)) moves first." } }
                    ?? "Enter all four dice. Higher total moves last.",
                disabled: winner == nil,
                action: applyManualInitiative
            )
        case .rollInitiative:
            if let autoPreview, let winner = autoPreview.winner, let first = autoPreview.firstToMove {
                return BattleDockButton(
                    title: "\(sideName(first)) moves first — start",
                    identifier: "as.battle.primary",
                    specIdentifier: "as.initiative.confirm",
                    hint: "\(sideName(winner)) won initiative. \(sideName(first)) moves first.",
                    action: applyAutoPreview
                )
            }
            return BattleDockButton(
                title: "Roll both sides",
                identifier: "as.battle.primary",
                specIdentifier: "as.initiative.confirm",
                hint: "Rolls both sides. The higher total moves last.",
                action: { autoPreview = store.previewAutoInitiative() }
            )
        case .startShooting:
            return BattleDockButton(
                title: "Start shooting",
                identifier: "as.battle.primary",
                hint: "Ends movement and starts shooting.",
                action: { store.skipMovesAndAdvance() }
            )
        case .solveShot:
            return BattleDockButton(
                title: "Solve a shot",
                identifier: "as.battle.primary",
                hint: "Opens the shot solver.",
                action: {
                    prefillAttackerId = nil
                    showSATOR = true
                }
            )
        case .rollCritical(let count):
            let title = count > 1 ? "Roll critical (1 of \(count))" : "Roll critical"
            let hint = count > 1
                ? "Opens the next critical roll. \(count) are waiting."
                : "Opens the critical roll."
            return BattleDockButton(
                title: title,
                identifier: "as.battle.primary",
                hint: hint,
                action: { openCritical(session, coach: coach) }
            )
        case .resolveEnd where !ObjectiveRules.sidesStillToScore(in: session).isEmpty:
            // Play objective: the Score step's answers and the end of the turn in one tap (§ 8.5).
            return BattleDockButton(
                title: "Score and next turn",
                identifier: "as.battle.primary",
                hint: "Adds the points you entered, checks for a winner, and starts the next turn.",
                action: { store.scoreObjectiveAndFinish(objectiveAnswers) }
            )
        case .resolveEnd:
            let finishes = coach.endWouldFinishMatch
            return BattleDockButton(
                title: finishes ? "See result" : "Next turn",
                identifier: "as.battle.primary",
                hint: finishes
                    ? "Ends the game and shows the result."
                    : "Finishes cleanup and starts the next turn.",
                action: { store.resolveEnd() }
            )
        }
    }

    /// Initiative with three or four sides: one dock button for real dice and for the app's roll (§ 6.1).
    private func multiSidePrimary(_ session: MatchSession) -> BattleDockButton {
        let manual = session.diceMode == .manual
        let entry = manual ? InitiativeEntry(sides: session.sidesInGame, rounds: multiRounds) : multiAuto
        if let entry, let order = entry.order, let rolls = entry.initiativeRolls {
            return BattleDockButton(
                title: "\(sideName(order[0])) moves first — start",
                identifier: "as.battle.primary",
                specIdentifier: "as.initiative.confirm",
                hint: "\(sideName(order[order.count - 1])) won initiative and moves last.",
                action: {
                    store.setInitiative(rolls: rolls)
                    if store.lastError == nil { clearDice() }
                }
            )
        }
        if manual {
            let tied = (entry?.pending?.round ?? 0) > 0
            return BattleDockButton(
                title: tied ? "Tie — enter the re-roll" : "Enter every side’s dice",
                identifier: "as.battle.primary",
                specIdentifier: "as.initiative.confirm",
                hint: "Lowest total moves first. Sides that tie roll again.",
                disabled: true,
                action: {}
            )
        }
        return BattleDockButton(
            title: "Roll all sides",
            identifier: "as.battle.primary",
            specIdentifier: "as.initiative.confirm",
            hint: "Rolls every side. The lowest total moves first.",
            action: { multiAuto = store.rollInitiativeEntry() }
        )
    }

    private func secondaryButton(_ session: MatchSession, coach: BattleCoach) -> BattleDockButton? {
        guard coach.pendingCritical == nil else { return nil }
        if coach.step == .combat {
            return BattleDockButton(
                title: "Done shooting",
                identifier: "as.battle.doneShooting",
                specIdentifier: "as.battle.phaseDock.doneSide",
                hint: session.sides.count > 2 ? "All sides are done shooting. Ends the phase." : "Both sides are done shooting. Ends the phase.",
                action: { finishShooting(coach) }
            )
        }
        if coach.step == .movement, !coach.movementComplete {
            return BattleDockButton(
                title: "Skip remaining",
                identifier: "as.battle.skipRemaining",
                hint: "Unrecorded moves will count as Walk.",
                action: { showSkipConfirm = true }
            )
        }
        return nil
    }

    private var diceModeBinding: Binding<DiceMode> {
        Binding(
            get: { store.session?.diceMode ?? .manual },
            set: { newMode in
                clearDice()
                store.setDiceMode(newMode)
            }
        )
    }

    private var cue: BattleCue? {
        guard let session = store.session else { return nil }
        let coach = BattleCoach(session: session)
        return BattleCue(
            step: coach.step,
            side: session.activeSide,
            turn: session.turn,
            criticalID: coach.pendingCritical?.unitId,
            criticalCount: coach.pendingCritical?.count ?? 0
        )
    }

    private func openMatch() {
        UIApplication.shared.isIdleTimerDisabled = true
        let already = store.session != nil
        if store.session == nil {
            do {
                if try store.resumeActive() == false {
                    store.startMission(
                        .ridgeLine,
                        from: dependencies.content,
                        replaceActive: false,
                        force: MissionBoxForceSelection.current(for: .ridgeLine, dependencies: dependencies)
                    )
                }
            } catch {
                store.lastErrorTitle = "Couldn’t open the game"
                store.lastError = error.localizedDescription
            }
        }
        let saved = store.session?.units.map(\.name) ?? []
        let id = store.session?.scenarioId ?? .ridgeLine
        store.ensureScenario(
            from: dependencies.content,
            force: MissionBoxForceSelection.current(for: id, dependencies: dependencies, savedUnitNames: saved)
        )
        if already, let session = store.session {
            let coach = BattleCoach(session: session)
            AccessibilityNotification.Announcement(BattleChrome.announcement(session: session, coach: coach)).post()
        }
    }

    private func handleCue(previous: BattleCue?, next: BattleCue?) {
        guard let next, let session = store.session else { return }
        let coach = BattleCoach(session: session)
        let sideChanged = previous?.side != next.side
        let stepChanged = previous?.step != next.step
        // Shooting is simultaneous, so only movement hands the phone back and forth.
        let sideOwned = next.step == .movement
        if let previous, sideChanged, sideOwned, next.criticalID == nil {
            presentPassBanner(next.side)
            if !stepChanged && previous.criticalID == next.criticalID {
                AccessibilityNotification.Announcement(session.passLine(for: next.side)).post()
                return
            }
        }
        AccessibilityNotification.Announcement(BattleChrome.announcement(session: session, coach: coach)).post()
    }

    private func offerUndo() {
        undoOfferToken += 1
        let token = undoOfferToken
        undoOffered = true
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(5))
            guard token == undoOfferToken else { return }
            undoOffered = false
        }
    }

    private func sideName(_ side: SideId) -> String {
        store.session?.displayName(of: side) ?? side.displayName
    }

    private func presentPassBanner(_ side: SideId) {
        passToken += 1
        let token = passToken
        passSide = side
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.2))
            guard token == passToken else { return }
            passSide = nil
        }
    }

    private func handleSolver(_ showing: Bool) {
        guard let session = store.session else { return }
        if showing {
            healthBefore = Dictionary(uniqueKeysWithValues: session.units.map {
                ($0.id, $0.armorDamage + $0.structureDamage)
            })
            return
        }
        guard let hit = damagedUnit(in: session) else { return }
        landingUnitID = hit.id
        if hit.combatStatus == .destroyedPendingEnd || hit.combatStatus == .removed {
            wreckToken += 1
        }
        let hitID = hit.id
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(0.9))
            if landingUnitID == hitID {
                landingUnitID = nil
            }
        }
    }

    private func damagedUnit(in session: MatchSession) -> MatchUnitState? {
        session.units
            .map { unit -> (MatchUnitState, Int) in
                let before = healthBefore[unit.id] ?? 0
                return (unit, (unit.armorDamage + unit.structureDamage) - before)
            }
            .filter { $0.1 > 0 }
            .max { $0.1 < $1.1 }?
            .0
    }

    private func openCritical(_ session: MatchSession, coach: BattleCoach) {
        guard let pending = coach.pendingCritical,
              let unit = session.units.first(where: { $0.id == pending.unitId }) else { return }
        showCrit = unit
    }

    private func applyManualInitiative() {
        guard let a1, let a2, let b1, let b2 else { return }
        guard InitiativeDice.winner(a1: a1, a2: a2, b1: b1, b2: b2) != nil else { return }
        store.setInitiative(a1: a1, a2: a2, b1: b1, b2: b2)
        if store.lastError == nil {
            clearDice()
        }
    }

    private func applyAutoPreview() {
        guard let autoPreview else { return }
        store.setInitiative(a1: autoPreview.a1, a2: autoPreview.a2, b1: autoPreview.b1, b2: autoPreview.b2)
        if store.lastError == nil {
            clearDice()
        }
    }

    private func clearDice() {
        a1 = nil
        a2 = nil
        b1 = nil
        b2 = nil
        autoPreview = nil
        multiRounds = []
        multiAuto = nil
    }

    private func attemptBack() {
        if store.backNeedsConfirm {
            showBackConfirm = true
        } else {
            store.back()
        }
    }

    private func finishShooting(_ coach: BattleCoach) {
        if coach.finishCombatNeedsConfirm {
            showDoneShootingConfirm = true
        } else {
            store.finishCombat()
        }
    }
}

private struct BattleCue: Equatable {
    var step: BattleCoach.Step
    var side: SideId
    var turn: Int
    var criticalID: UUID?
    var criticalCount: Int
}

private enum FocusFollowUp {
    case shot(UUID)
    case crit(MatchUnitState)
}

/// Concede for three or four sides: pick the side, then confirm (PlayModeSpec § 6.5). Undo brings the 'Mechs back.
private struct ConcedeDialogs: ViewModifier {
    var store: MatchStore
    @Binding var isPicking: Bool
    @Binding var candidate: SideId?

    private func name(_ side: SideId) -> String { store.session?.displayName(of: side) ?? side.displayName }

    func body(content: Content) -> some View {
        content
            .confirmationDialog("Which side concedes?", isPresented: $isPicking, titleVisibility: .visible) {
                ForEach(store.session?.sidesInGame ?? [], id: \.self) { side in
                    Button(name(side), role: .destructive) { candidate = side }
                        .accessibilityIdentifier("as.battle.concede.\(side.rawValue)")
                }
                Button("Keep playing", role: .cancel) {}
            } message: {
                Text("[HOUSE] Its ’Mechs leave the table at once and the side is out. Undo brings them back.")
            }
            .confirmationDialog(
                candidate.map { "\(name($0)) concedes?" } ?? "Concede?",
                isPresented: Binding(get: { candidate != nil }, set: { if !$0 { candidate = nil } }),
                titleVisibility: .visible
            ) {
                Button("Concede", role: .destructive) {
                    if let side = candidate { store.concede(side: side) }
                    candidate = nil
                }
                .accessibilityIdentifier("as.battle.concede.confirm")
                Button("Keep playing", role: .cancel) { candidate = nil }
            }
    }
}
