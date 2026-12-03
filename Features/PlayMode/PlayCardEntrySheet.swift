import SwiftUI
import UIKit
import MechBuddyData
import MechBuddyDomain

/// Card entry by hand (PlayModeSpec § 5.3): the numbers printed on a card, validated, saved as a user card.
struct PlayCardEntrySheet: View {
    @State private var draft: UserCardDraft
    @State private var damage: String
    @State private var showIssues = false
    /// Fields the player has left; their problems show without waiting for Save.
    @State private var touched: Set<UserCardDraft.Field> = []
    @State private var copiedName = false
    @FocusState private var focus: UserCardDraft.Field?
    /// The id of the card being edited; nil for a new card.
    private let editingId: String?
    var onSave: (CardFaceDTO) -> Void
    @Environment(AppDependencies.self) private var dependencies
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var prefilledId: String?

    init(draft: UserCardDraft = UserCardDraft(), editingId: String? = nil, onSave: @escaping (CardFaceDTO) -> Void) {
        _draft = State(initialValue: draft)
        _damage = State(initialValue: draft.damageLine)
        self.editingId = editingId
        self.onSave = onSave
    }

    private var known: CardFaceDTO? {
        editingId == nil ? dependencies.cardLibrary.known(draft.name) : nil
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                Form {
                    if showIssues, !draft.issues().isEmpty {
                        Section {
                            Label(issueCount, systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(TMColor.warning)
                                .accessibilityIdentifier("as.card.entry.issueCount")
                        }
                        .id("top")
                    }
                    Section {
                        field("Name", "Name on the card", $draft.name, .name, keyboard: .default)
                        if let known { knownNote(known) }
                        Picker("Size", selection: $draft.size) {
                            Text("Pick Size").tag(Int?.none)
                            ForEach(1...4, id: \.self) { Text("Size \($0) · \(UserCardDraft.sizeName($0))").tag(Int?.some($0)) }
                        }
                        .accessibilityIdentifier("as.card.entry.size")
                        .id(UserCardDraft.Field.size)
                        issueText(.size)
                        Picker("Tech", selection: $draft.isClan) {
                            Text("Inner Sphere").tag(false)
                            Text("Clan").tag(true)
                        }
                        .pickerStyle(.segmented)
                        .accessibilityIdentifier("as.card.entry.clan")
                    } footer: {
                        Text("Clan units play at Skill 3 by default, and their PV goes up to match.")
                    }
                    Section {
                        field("PV", "28", $draft.pv, .pv)
                        field("Move", "10, 6j, 10/6j", $draft.move, .move, keyboard: .numbersAndPunctuation)
                        field("TMM", "0 to 8", $draft.tmm, .tmm)
                        field("Armor", "0 to 99", $draft.armor, .armor)
                        field("Structure", "1 to 99", $draft.structure, .structure)
                        field("Damage S/M/L", "3/2/0*", $damage, .short, keyboard: .numbersAndPunctuation, id: "damage")
                        field("Overheat (OV)", "0 to 4", $draft.overheat, .overheat)
                    } header: {
                        Text("Numbers")
                    } footer: {
                        Text("PV as printed, at Skill 4. Type 0* for minimal damage.")
                    }
                    Section("Specials") {
                        TextField("ECM, IF1, CASE …", text: $draft.specials, axis: .vertical)
                            .lineLimit(1...4)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .focused($focus, equals: .specials)
                            .accessibilityLabel("Specials")
                            .accessibilityIdentifier("as.card.entry.specials")
                            .id(UserCardDraft.Field.specials)
                        issueText(.specials)
                    }
                    Section {
                        Button {
                            copyName()
                            if let url = URL(string: "https://masterunitlist.battletech.com") { openURL(url) }
                        } label: {
                            Label(lookUpTitle, systemImage: "safari")
                                .frame(minHeight: 44)
                        }
                        .accessibilityIdentifier("as.card.entry.mul")
                    } footer: {
                        Text(lookUpFooter)
                    }
                }
                .accessibilityIdentifier("as.card.entry")
                .onChange(of: damage) { _, line in draft.damageLine = line }
                .onChange(of: focus) { old, _ in
                    if let old { touched.insert(old) }
                }
                .onChange(of: draft.name) { _, _ in prefillFromLibrary() }
                .navigationTitle(editingId == nil ? "Add a mini" : "Edit card")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                            .accessibilityIdentifier("as.card.entry.cancel")
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") { save(proxy) }
                            .accessibilityIdentifier("as.card.entry.save")
                    }
                }
            }
        }
        .presentationDetents([.large])
    }

    private var issueCount: String {
        let count = draft.issues().count
        return count == 1 ? "1 field to fix" : "\(count) fields to fix"
    }

    private var trimmedName: String { draft.name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var lookUpTitle: String {
        trimmedName.isEmpty ? "Look it up on the Master Unit List" : "Look up \(trimmedName) on the Master Unit List"
    }

    private var lookUpFooter: String {
        let saved = "Saved on this device and marked “Your numbers”. Never uploaded."
        if copiedName { return "Name copied. Paste it in Find a unit. " + saved }
        return trimmedName.isEmpty ? saved : "Copies the name for the site’s Find a unit box. " + saved
    }

    @ViewBuilder
    private func knownNote(_ face: CardFaceDTO) -> some View {
        let text = face.isChecked
            ? "\(face.name) is already in the app with its numbers. Add it from the unit picker, or save your own numbers here."
            : "\(face.name) is in the app without numbers yet. \(face.sz == nil ? "Tech is" : "Size and tech are") filled in. Type the rest from your card."
        Label(text, systemImage: "info.circle")
            .font(TMFont.detail)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("as.card.entry.known")
    }

    /// Size and tech from a library card of the same name, until the player sets them.
    private func prefillFromLibrary() {
        guard let known, known.id != prefilledId else { return }
        prefilledId = known.id
        if draft.size == nil, let size = known.sz { draft.size = size }
        draft.isClan = known.techBase == .clan
    }

    private func copyName() {
        guard !trimmedName.isEmpty else { return }
        UIPasteboard.general.string = trimmedName
        copiedName = true
    }

    private func field(
        _ label: String,
        _ prompt: String,
        _ text: Binding<String>,
        _ field: UserCardDraft.Field,
        keyboard: UIKeyboardType = .numberPad,
        id: String? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: TMSpace.xxs) {
            LabeledContent(label) {
                TextField(prompt, text: text)
                    .multilineTextAlignment(.trailing)
                    .keyboardType(keyboard)
                    .textInputAutocapitalization(field == .name ? .words : .never)
                    .autocorrectionDisabled()
                    .focused($focus, equals: field)
                    .accessibilityLabel(label)
                    .accessibilityIdentifier("as.card.entry.\(id ?? field.rawValue)")
            }
            .frame(minHeight: 44)
            if field == .short {
                issueText(.short, .medium, .long)
            } else {
                issueText(field)
            }
        }
        .id(field)
    }

    @ViewBuilder
    private func issueText(_ fields: UserCardDraft.Field...) -> some View {
        let visible = showIssues || fields.contains { touched.contains($0) }
        if visible, let issue = fields.lazy.compactMap({ draft.issue(for: $0) }).first {
            Label(issue.message, systemImage: "exclamationmark.triangle.fill")
                .font(TMFont.detail)
                .foregroundStyle(TMColor.warning)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("as.card.entry.error.\(issue.field.rawValue)")
        }
    }

    private func save(_ proxy: ScrollViewProxy) {
        guard let face = draft.makeFace(id: editingId) else {
            showIssues = true
            let first = draft.issues().first
            withAnimation { proxy.scrollTo(first.map(scrollTarget) ?? .name, anchor: .top) }
            UIAccessibility.post(notification: .announcement, argument: "\(issueCount). \(first?.message ?? "")")
            return
        }
        onSave(face)
        dismiss()
    }

    /// Damage errors sit under the one damage row.
    private func scrollTarget(_ issue: UserCardDraft.Issue) -> UserCardDraft.Field {
        [.medium, .long].contains(issue.field) ? .short : issue.field
    }
}
