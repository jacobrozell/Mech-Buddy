import SwiftUI
import MechBuddyData
import MechBuddyDomain

extension EnvironmentValues {
    @Entry var playZoomNamespace: Namespace.ID?
}

@Observable
@MainActor
final class PlayMatchCoordinator {
    var matchStore: MatchStore?
    var showReplaceConfirm = false
    var lastErrorTitle = "Couldn’t open the game"
    var lastError: String?
    var unreadableNotice: String?
    var resumeSession: MatchSession?
    var zoomSource = "mission"
    var prefersZoom = true
    /// The mission the player asked for. Kept across the replace-the-saved-game confirmation.
    private(set) var pendingScenario: ScenarioId = .ridgeLine
    private(set) var pendingTitle = "Ridge Line"
    /// A Play game waiting to start (PlayModeSpec § 5.6). Nil when the request is a mission.
    private(set) var pendingPlay: PlaySetup?
    /// "Edit and play again" on a Play result: Play home reopens setup at Review with this.
    var editSetup: PlaySetup?

    func refresh(using dependencies: AppDependencies) {
        do {
            resumeSession = try MatchStore.loadActive(from: dependencies.matchSessions)
        } catch {
            resumeSession = nil
            dependencies.logger.error("\(error)", category: "persistence")
        }
        let unreadable = dependencies.matchSessions.unreadableSessionIDs
        if unreadable.isEmpty {
            unreadableNotice = nil
        } else if unreadableNotice == nil {
            unreadableNotice = "A saved game couldn't be opened, so it was set aside. You can start a new game."
            for id in unreadable {
                dependencies.logger.error("unreadable saved game \(id.uuidString)", category: "persistence")
            }
        }
    }

    func requestNew(
        _ scenarioId: ScenarioId = .ridgeLine,
        title: String = "Ridge Line",
        using dependencies: AppDependencies,
        source: String = "mission",
        prefersZoom: Bool = true
    ) {
        pendingScenario = scenarioId
        pendingPlay = nil
        pendingTitle = title
        zoomSource = source
        self.prefersZoom = prefersZoom
        refresh(using: dependencies)
        if resumeSession != nil {
            showReplaceConfirm = true
        } else {
            startNew(using: dependencies, replaceActive: false)
        }
    }

    /// Start a Play game from Review. Asks first when a game is in progress (D15).
    func requestPlay(_ setup: PlaySetup, using dependencies: AppDependencies) {
        pendingPlay = setup
        pendingTitle = "a new game"
        zoomSource = "play"
        prefersZoom = false
        refresh(using: dependencies)
        if resumeSession != nil {
            showReplaceConfirm = true
        } else {
            startNew(using: dependencies, replaceActive: false)
        }
    }

    func confirmReplace(using dependencies: AppDependencies) {
        startNew(using: dependencies, replaceActive: true)
    }

    func resume(using dependencies: AppDependencies) {
        zoomSource = "resume"
        prefersZoom = true
        let store = MatchStore(repository: dependencies.matchSessions)
        do {
            guard try store.resumeActive() else {
                resumeSession = nil
                return
            }
            lastError = nil
            matchStore = store
        } catch {
            lastErrorTitle = "Couldn’t open the game"
            lastError = "Could not resume: \(error.localizedDescription)"
        }
    }

    private func startNew(using dependencies: AppDependencies, replaceActive: Bool) {
        let store = MatchStore(repository: dependencies.matchSessions)
        if let pending = pendingPlay {
            let setup = pending.limited(
                objectives: dependencies.releaseSurface.isEnabled(.playObjectives),
                boards: dependencies.releaseSurface.isEnabled(.playBoards),
                bots: dependencies.releaseSurface.isEnabled(.playSoloBot)
            )
            store.startPlay(setup, library: dependencies.cardLibrary, replaceActive: replaceActive)
            guard store.session != nil else {
                lastErrorTitle = store.lastErrorTitle
                lastError = store.lastError ?? "Could not start the game"
                return
            }
            dependencies.preferences.playLastSetup = setup
            dependencies.preferences.playDraft = nil
            pendingPlay = nil
            lastError = nil
            matchStore = store
            return
        }
        let force = MissionBoxForceSelection.current(for: pendingScenario, dependencies: dependencies)
        store.startMission(pendingScenario, from: dependencies.content, replaceActive: replaceActive, force: force)
        guard store.session != nil else {
            lastErrorTitle = store.lastErrorTitle
            lastError = store.lastError ?? "Could not start \(pendingTitle)"
            return
        }
        #if DEBUG
        if LaunchArguments.debugDamage {
            store.debugSeedDamage()
        }
        #endif
        if dependencies.preferences.defaultDiceMode != .manual {
            store.setDiceMode(dependencies.preferences.defaultDiceMode)
        }
        lastError = nil
        matchStore = store
    }
}

/// The roster a mission should field from the boxes the player said they own.
enum MissionBoxForceSelection {
    @MainActor
    static func current(
        for scenarioId: ScenarioId,
        dependencies: AppDependencies,
        savedUnitNames: [String] = []
    ) -> MissionBoxForce.Resolved? {
        guard let scenario = try? dependencies.content.scenario(id: scenarioId), scenario.boxForces != nil else {
            return nil
        }
        let owned = Set((dependencies.preferences.collection?.boxes ?? [:]).compactMap { $0.value > 0 ? $0.key : nil })
        return MissionBoxForce.resolve(
            scenario: scenario,
            ownedBoxIds: owned,
            preferred: dependencies.preferences.boxForces[scenarioId.rawValue],
            savedUnitNames: savedUnitNames
        )
    }
}

extension View {
    func playZoomSource(_ id: String) -> some View {
        modifier(PlayZoomSource(id: id))
    }
}

private struct PlayZoomSource: ViewModifier {
    var id: String
    @Environment(\.playZoomNamespace) private var namespace

    func body(content: Content) -> some View {
        if let namespace {
            content.matchedTransitionSource(id: id, in: namespace)
        } else {
            content
        }
    }
}
