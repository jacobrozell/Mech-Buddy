import Foundation
import MechBuddyData
import Observation
import SwiftUI
import MechBuddyDomain
import UIKit

enum AppColorSchemePreference: String, CaseIterable, Identifiable, Sendable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

/// How much teaching text the battle screen shows. FUTURE-PLAN §1.1.
enum CoachingLevel: String, CaseIterable, Identifiable, Sendable {
    /// Full on the first mission (Ridge Line), Brief on every later one.
    case automatic
    case full
    case brief
    case off

    var id: String { rawValue }

    var title: String {
        switch self {
        case .automatic: "Automatic"
        case .full: "Full"
        case .brief: "Brief"
        case .off: "Off"
        }
    }

    /// What a mission shows. Mission 1 teaches the turn, so it keeps the full text by default.
    func resolved(for scenario: ScenarioId?) -> CoachingLevel {
        guard self == .automatic else { return self }
        return (scenario ?? .ridgeLine) == .ridgeLine ? .full : .brief
    }
}

@Observable
@MainActor
final class AppPreferences {
    static let hapticsKey = "settings.hapticsEnabled"
    static let themeKey = "settings.theme"
    static let keepScreenAwakeKey = "settings.keepScreenAwake"
    static let defaultDiceModeKey = "settings.defaultDiceMode"
    static let coachingKey = "settings.coaching"
    /// Ids from `as-getting-started.json` the player ticked on the onboarding "What do you have?" screen.
    static let gettingStartedChecksKey = "settings.gettingStartedChecks"
    static let completedMissionsKey = "missions.completed"
    /// The game last picked on the Rules tab's switch. Unset until the player changes it.
    static let rulesGameKey = "rules.lastGame"
    /// The root tab last shown, with Play mode on (PlayModeSpec § 3, Landing tab). Raw `AppTab` value.
    static let lastRootTabKey = "app.lastRootTab"
    /// Set once the player has opened How to play, or chosen to play Ridge Line without it.
    static let howToPlaySeenKey = "learn.howToPlaySeen"

    private let defaults: UserDefaults

    private var isReloading = false

    private static let ownedKeys = [
        hapticsKey, themeKey, keepScreenAwakeKey, defaultDiceModeKey, coachingKey, gettingStartedChecksKey,
        completedMissionsKey, rulesGameKey, lastRootTabKey, howToPlaySeenKey
    ] + OnboardingStore.ownedKeys + CollectionStore.ownedKeys + [MapSwap.key, MissionBoxForce.key] + PlaySetupStore.ownedKeys

    var hapticsEnabled: Bool {
        didSet { persist(hapticsEnabled, forKey: Self.hapticsKey) }
    }

    var theme: AppColorSchemePreference {
        didSet { persist(theme.rawValue, forKey: Self.themeKey) }
    }

    var keepScreenAwake: Bool {
        didSet { persist(keepScreenAwake, forKey: Self.keepScreenAwakeKey) }
    }

    var defaultDiceMode: DiceMode {
        didSet { persist(defaultDiceMode.rawValue, forKey: Self.defaultDiceModeKey) }
    }

    var coaching: CoachingLevel {
        didSet { persist(coaching.rawValue, forKey: Self.coachingKey) }
    }

    var gettingStartedChecks: Set<String> {
        didSet { persist(Array(gettingStartedChecks).sorted(), forKey: Self.gettingStartedChecksKey) }
    }

    /// The game picked in onboarding. `nil` until chosen; Play treats that as Alpha Strike.
    var learningTrack: LearningTrack? {
        didSet { persistOnboarding() }
    }

    /// The game last picked on the Rules tab. `nil` until changed there; the tab then follows `learningTrack`.
    var rulesGame: LearningTrack? {
        didSet {
            guard !isReloading else { return }
            if let rulesGame {
                defaults.set(rulesGame.rawValue, forKey: Self.rulesGameKey)
            } else {
                defaults.removeObject(forKey: Self.rulesGameKey)
            }
        }
    }

    /// The game the Rules tab shows: the last one picked there, else the onboarding game, else Alpha Strike.
    var rulesGameToShow: LearningTrack {
        RulesGameChoice.initial(lastViewed: rulesGame, onboarding: learningTrack)
    }

    /// True once the first-run flow was finished or skipped. Until then RootTabView shows it.
    var hasCompletedOnboarding: Bool {
        didSet { persistOnboarding() }
    }

    /// Scenario ids of missions played to the end (win, loss, or draw). Drives the "next mission" on Play.
    var completedMissions: Set<String> {
        didSet { persist(Array(completedMissions).sorted(), forKey: Self.completedMissionsKey) }
    }

    /// Boxes and minis the player owns. `nil` until they answer (onboarding or the Force tab);
    /// missions only show "Your minis" once it is set. "None yet" saves an empty collection.
    var collection: OwnedCollection? {
        didSet {
            guard !isReloading else { return }
            CollectionStore.save(collection, to: defaults)
        }
    }

    /// True after the player opens How to play, or starts Ridge Line from the prompt anyway.
    var hasSeenHowToPlay: Bool {
        didSet { persist(hasSeenHowToPlay, forKey: Self.howToPlaySeenKey) }
    }

    /// Box id chosen for a mission that can field more than one box. Scenario id → box id.
    var boxForces: [String: String] {
        didSet {
            guard !isReloading else { return }
            MissionBoxForce.save(boxForces, to: defaults)
        }
    }

    /// Maps the player lays down instead of a mission's suggested ones: mission id → one name per sheet.
    /// A mission with no entry uses the suggested maps.
    var mapSwaps: [String: [String]] {
        didSet {
            guard !isReloading else { return }
            MapSwap.save(mapSwaps, to: defaults)
        }
    }

    /// Raw value of the root tab last shown. `nil` until a tab is picked with Play mode on.
    var lastRootTab: String? {
        didSet {
            guard !isReloading else { return }
            if let lastRootTab {
                defaults.set(lastRootTab, forKey: Self.lastRootTabKey)
            } else {
                defaults.removeObject(forKey: Self.lastRootTabKey)
            }
        }
    }

    /// Play setup in progress (PlayModeSpec § 11). Saved on every change; cleared when the game starts.
    var playDraft: PlaySetup? {
        didSet {
            guard !isReloading else { return }
            PlaySetupStore.save(playDraft, key: PlaySetupStore.draftKey, to: defaults)
        }
    }

    /// The last setup a game was started from. Kept after the game ends.
    var playLastSetup: PlaySetup? {
        didSet {
            guard !isReloading else { return }
            PlaySetupStore.save(playLastSetup, key: PlaySetupStore.lastSetupKey, to: defaults)
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        isReloading = true
        hapticsEnabled = true
        theme = .system
        keepScreenAwake = true
        defaultDiceMode = .manual
        coaching = .automatic
        gettingStartedChecks = []
        learningTrack = nil
        rulesGame = nil
        hasCompletedOnboarding = false
        completedMissions = []
        hasSeenHowToPlay = false
        boxForces = [:]
        collection = nil
        mapSwaps = [:]
        lastRootTab = nil
        playDraft = nil
        playLastSetup = nil
        isReloading = false
        reload()
    }

    /// Removes every key this type owns, then reloads the built-in defaults.
    func reset() {
        for key in Self.ownedKeys {
            defaults.removeObject(forKey: key)
        }
        reload()
    }

    private func persist(_ value: Any, forKey key: String) {
        guard !isReloading else { return }
        defaults.set(value, forKey: key)
    }

    private func reload() {
        isReloading = true
        defer { isReloading = false }
        if defaults.object(forKey: Self.hapticsKey) == nil {
            hapticsEnabled = true
        } else {
            hapticsEnabled = defaults.bool(forKey: Self.hapticsKey)
        }
        theme = AppColorSchemePreference(rawValue: defaults.string(forKey: Self.themeKey) ?? "") ?? .system
        if defaults.object(forKey: Self.keepScreenAwakeKey) == nil {
            keepScreenAwake = true
        } else {
            keepScreenAwake = defaults.bool(forKey: Self.keepScreenAwakeKey)
        }
        defaultDiceMode = DiceMode(rawValue: defaults.string(forKey: Self.defaultDiceModeKey) ?? "") ?? .manual
        coaching = CoachingLevel(rawValue: defaults.string(forKey: Self.coachingKey) ?? "") ?? .automatic
        gettingStartedChecks = Set(defaults.stringArray(forKey: Self.gettingStartedChecksKey) ?? [])
        let onboarding = OnboardingStore.load(from: defaults)
        learningTrack = onboarding.track
        rulesGame = defaults.string(forKey: Self.rulesGameKey).flatMap(LearningTrack.init(rawValue:))
        lastRootTab = defaults.string(forKey: Self.lastRootTabKey)
        playDraft = PlaySetupStore.load(PlaySetupStore.draftKey, from: defaults)
        playLastSetup = PlaySetupStore.load(PlaySetupStore.lastSetupKey, from: defaults)
        hasCompletedOnboarding = onboarding.isComplete
        completedMissions = Set(defaults.stringArray(forKey: Self.completedMissionsKey) ?? [])
        hasSeenHowToPlay = defaults.bool(forKey: Self.howToPlaySeenKey)
        boxForces = MissionBoxForce.load(from: defaults)
        collection = CollectionStore.load(from: defaults)
        mapSwaps = MapSwap.load(from: defaults)
    }

    private func persistOnboarding() {
        guard !isReloading else { return }
        OnboardingStore.save(
            OnboardingRecord(track: learningTrack, isComplete: hasCompletedOnboarding),
            to: defaults
        )
    }

    /// Finish (or skip) the flow. A `nil` track keeps whatever was chosen before.
    func completeOnboarding(track: LearningTrack?) {
        if let track {
            learningTrack = track
        }
        hasCompletedOnboarding = true
    }

    func markMissionCompleted(_ id: ScenarioId) {
        guard !completedMissions.contains(id.rawValue) else { return }
        completedMissions.insert(id.rawValue)
    }

    func toggleGettingStarted(_ id: String) {
        var next = gettingStartedChecks
        if next.contains(id) {
            next.remove(id)
        } else {
            next.insert(id)
        }
        gettingStartedChecks = next
    }

    /// Saves the collection and ticks "minis" on the kit screen when anything is owned.
    func recordCollection(_ owned: OwnedCollection) {
        collection = owned
        gettingStartedChecks = OnboardingCollection.kitChecks(gettingStartedChecks, after: owned)
    }

    /// Lays `name` on sheet `index` of a mission instead of the suggested map.
    func swapMap(mission id: String, index: Int, to name: String, layout: MissionLayoutDTO) {
        mapSwaps[id] = MapSwap.setting(mapSwaps[id], index: index, to: name, in: layout)
    }

    /// "Use the suggested maps."
    func useSuggestedMaps(mission id: String) {
        mapSwaps[id] = nil
    }

    func applyKeepScreenAwake() {
        UIApplication.shared.isIdleTimerDisabled = keepScreenAwake
    }
}
