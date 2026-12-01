import SwiftUI
import MechBuddyDomain

/// iPhone portrait: the selected piece's common actions in the palette's place, so the canvas keeps its size.
/// Details opens the full inspector.
struct BoardSelectionBar: View {
    @Bindable var model: BoardEditorModel
    var pieceID: UUID
    var onDetails: () -> Void

    var body: some View {
        if let feature = model.board.features.first(where: { $0.id == pieceID }) {
            VStack(spacing: TMSpace.xxs) {
                HStack {
                    Text(title(feature))
                        .font(TMFont.detail.weight(.semibold))
                        .lineLimit(1)
                        .accessibilityIdentifier("as.board.selection.title")
                    Spacer(minLength: TMSpace.sm)
                    Button("Done") { model.clearSelection() }
                        .font(TMFont.detail)
                        .accessibilityHint("Clears the selection and shows the terrain again")
                        .accessibilityIdentifier("as.board.selection.done")
                }
                .padding(.horizontal, TMSpace.lg)
                HStack(spacing: 0) {
                    if feature.kind != .objectiveToken {
                        action("Turn back 15°", "rotate.left", "rotate.minus") { model.rotate(pieceID, by: -15) }
                        action("Turn 15°", "rotate.right", "rotate.plus") { model.rotate(pieceID, by: 15) }
                    }
                    action("Duplicate", "plus.square.on.square", "duplicate") { model.duplicate(pieceID) }
                    action("Bring to front", "square.3.layers.3d.top.filled", "front") { model.bringToFront(pieceID) }
                    action("Send to back", "square.3.layers.3d.bottom.filled", "back") { model.sendToBack(pieceID) }
                    action("Details", "slider.horizontal.3", "details", run: onDetails)
                    action("Delete", "trash", "delete", role: .destructive) { model.delete(pieceID) }
                }
                .padding(.horizontal, TMSpace.sm)
            }
            .padding(.vertical, TMSpace.xs)
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Selected piece")
            .accessibilityIdentifier("as.board.selection")
        }
    }

    private func title(_ f: BoardLayout.Feature) -> String {
        let name = f.name.flatMap { $0.isEmpty ? nil : $0 } ?? BoardRules.name(of: f.kind)
        return "\(name) · \(BoardRules.plain(f.area.width)) × \(BoardRules.plain(f.area.depth))″"
    }

    private func action(_ label: String, _ symbol: String, _ id: String, role: ButtonRole? = nil, run: @escaping () -> Void) -> some View {
        Button(role: role, action: run) {
            Image(systemName: symbol)
                .font(.title3)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .tint(role == .destructive ? .red : TMColor.signalText)
        .accessibilityLabel(label)
        .accessibilityIdentifier("as.board.selection.\(id)")
    }
}
