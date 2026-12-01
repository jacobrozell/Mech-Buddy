import SwiftUI
import SwiftData
import MechBuddyDomain

@main
struct MechBuddyApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var dependencies = AppDependencies()
    /// The result of a `.mechboard` opened from another app, shown once.
    @State private var openedBoard: String?

    var body: some Scene {
        let preferences = dependencies.preferences
        WindowGroup {
            RootTabView()
                .environment(dependencies)
                .environment(preferences)
                .environment(\.hapticsEnabled, preferences.hapticsEnabled)
                .tint(TMColor.signalText)
                .preferredColorScheme(preferences.theme.colorScheme)
                .modelContainer(dependencies.modelContainer)
                .onAppear { preferences.applyKeepScreenAwake() }
                .onChange(of: preferences.keepScreenAwake) { _, _ in
                    preferences.applyKeepScreenAwake()
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        preferences.applyKeepScreenAwake()
                    }
                }
                .onOpenURL { url in
                    guard url.pathExtension.lowercased() == BoardFile.fileExtension else { return }
                    guard dependencies.releaseSurface.isEnabled(.playBoards) else {
                        openedBoard = "Boards aren’t in this version of Mech Buddy yet."
                        return
                    }
                    let names = dependencies.userContent.boardPresets().compactMap(\.name)
                    switch BoardFileImport.run(url, existingNames: names, store: dependencies.userContent) {
                    case .success(let text): openedBoard = text + " Find it under Play → Boards."
                    case .failure(let error): openedBoard = error.text
                    }
                }
                .alert("Board file", isPresented: Binding(get: { openedBoard != nil }, set: { if !$0 { openedBoard = nil } })) {
                    Button("OK") { openedBoard = nil }
                } message: {
                    Text(openedBoard ?? "")
                }
        }
    }
}
