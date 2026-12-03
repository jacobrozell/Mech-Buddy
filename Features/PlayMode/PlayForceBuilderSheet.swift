import SwiftUI
import MechBuddyData
import MechBuddyDomain

/// Build a force outside a game: a name, a PV budget, and units from your minis or the app's cards.
/// Saves as a saved force that any game can load.
struct PlayForceBuilderSheet: View {
    /// The force being edited; nil for a new one.
    var editing: SavedForce?
    var onSaved: () -> Void
    @Environment(AppDependencies.self) private var dependencies
    @Environment(\.dismiss) private var dismiss
    @State private var setup: PlaySetup
    @State private var name: String
    @State private var picking = false
    @State private var side: SideId = .lanceA
    @State private var failure: String?
    @State private var loaded = false

    init(editing: SavedForce? = nil, onSaved: @escaping () -> Void = {}) {
        self.editing = editing
        self.onSaved = onSaved
        _setup = State(initialValue: .pickup(budgetPV: editing?.budgetPV ?? 250))
        _name = State(initialValue: editing?.name ?? "")
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: TMSpace.xl) {
                    if let failure { ErrorBanner(message: failure) }
                    TextField("Force name, like Clan 500", text: $name)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .padding(.horizontal, TMSpace.md)
                        .frame(minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: TMRadius.chip, style: .continuous).fill(TMColor.readout))
                        .accessibilityLabel("Force name")
                        .accessibilityIdentifier("as.play.forces.builder.name")
                    PlayPVBudgetField(budget: $setup.budget, identifier: "as.play.forces.builder.budget")
                    PlayForcesStep(setup: $setup, side: $side, onAdd: { _ in picking = true }, isBuilder: true)
                }
                .padding(TMSpace.lg)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle(editing == nil ? "Build a force" : "Edit force")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .accessibilityIdentifier("as.play.forces.builder.cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(trimmedName.isEmpty || setup.force(.lanceA).isEmpty)
                        .accessibilityIdentifier("as.play.forces.builder.save")
                }
            }
            .sheet(isPresented: $picking) {
                PlayUnitPickerSheet(setup: $setup, side: .lanceA)
            }
            .onAppear(perform: loadOnce)
        }
        .presentationDetents([.large])
        .accessibilityIdentifier("as.play.forces.builder")
    }

    /// Owned minis first when the player has said what they own. Hand-entered cards come back into the library.
    private func loadOnce() {
        guard !loaded else { return }
        loaded = true
        let hasCollection = !(dependencies.preferences.collection?.isEmpty ?? true)
        if let editing {
            let known = Set(dependencies.cardLibrary.userFaces.map(\.id))
            for card in editing.cards where !known.contains(card.id) {
                try? dependencies.userContent.saveUserCard(card)
            }
            dependencies.reloadUserCards()
        }
        setup = SavedForces.builderSetup(for: editing, pool: hasCollection ? .owned : .anyCard, library: dependencies.cardLibrary)
    }

    private func save() {
        let force = SavedForces.make(
            name: trimmedName, setup: setup, side: .lanceA, library: dependencies.cardLibrary,
            id: editing?.id ?? UUID()
        )
        do {
            try dependencies.userContent.save(force)
            onSaved()
            dismiss()
        } catch {
            failure = "Couldn’t save that force. Try again."
            dependencies.logger.error("build force: \(error)", category: "persistence")
        }
    }
}
