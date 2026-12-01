import SwiftUI
import MechBuddyData
import MechBuddyDomain

/// Pick a printed mapsheet to lay on the board (§ 9.2): your maps first, then the whole catalog, searchable.
struct BoardAddSheetView: View {
    var owned: [String]
    var onPick: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private static let catalog: [String] = (try? BundleContentCatalogRepository().mapCatalog().allMaps) ?? []

    private func matching(_ names: [String]) -> [String] {
        let q = query.trimmingCharacters(in: .whitespaces)
        return q.isEmpty ? names : names.filter { $0.localizedCaseInsensitiveContains(q) }
    }

    var body: some View {
        NavigationStack {
            List {
                let mine = matching(owned)
                let others = matching(Self.catalog.filter { name in !owned.contains { $0.caseInsensitiveCompare(name) == .orderedSame } })
                if !mine.isEmpty {
                    Section("Your maps") { ForEach(mine, id: \.self, content: row) }
                }
                Section(owned.isEmpty ? "Maps" : "Any map") { ForEach(others, id: \.self, content: row) }
                if mine.isEmpty && others.isEmpty {
                    Text("No map matches “\(query)”.")
                        .font(TMFont.detail)
                        .foregroundStyle(.secondary)
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search maps")
            .navigationTitle("Add mapsheet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .accessibilityIdentifier("as.board.addSheet.cancel")
                }
            }
        }
        .accessibilityIdentifier("as.board.addSheet.list")
    }

    private func row(_ name: String) -> some View {
        Button {
            onPick(name)
            dismiss()
        } label: {
            Text(name).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
        .accessibilityHint("Adds a 22 by 17 inch sheet")
        .accessibilityIdentifier("as.board.addSheet.map")
    }
}
