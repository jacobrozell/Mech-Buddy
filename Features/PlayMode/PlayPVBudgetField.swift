import SwiftUI
import MechBuddyDomain

/// A typed PV budget plus a few common presets. Used by game setup and Build a force.
struct PlayPVBudgetField: View {
    @Binding var budget: ForceBudget
    /// Field id; each preset is `<identifier>.<pv>`.
    var identifier: String
    @State private var text = ""
    @FocusState private var focused: Bool

    private var pv: Int {
        if case .pointValue(let pv) = budget { return pv }
        return 250
    }

    private var typed: Int? { Int(text.trimmingCharacters(in: .whitespaces)) }
    private var isOutOfRange: Bool { typed.map { !ForceBudget.pvRange.contains($0) } ?? !text.isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: TMSpace.md) {
            HStack(spacing: TMSpace.sm) {
                TextField("PV", text: $text)
                    .keyboardType(.numberPad)
                    .focused($focused)
                    .font(TMFont.readoutM)
                    .monospacedDigit()
                    .padding(.horizontal, TMSpace.md)
                    .frame(width: 110, height: 44)
                    .background(RoundedRectangle(cornerRadius: TMRadius.chip, style: .continuous).fill(TMColor.readout))
                    .accessibilityLabel("Budget in PV")
                    .accessibilityIdentifier(identifier)
                Text("PV").font(TMFont.readoutM)
            }
            if isOutOfRange {
                Text("Pick \(ForceBudget.pvRange.lowerBound) to \(ForceBudget.pvRange.upperBound) PV.")
                    .font(TMFont.detail)
                    .foregroundStyle(TMColor.danger)
                    .accessibilityIdentifier("\(identifier).error")
            }
            HStack(spacing: TMSpace.sm) {
                ForEach(ForceBudget.pvPresets, id: \.self) { preset in
                    Button("\(preset)") {
                        focused = false
                        budget = .pointValue(preset)
                    }
                    .buttonStyle(.bordered)
                    .tint(preset == pv ? TMColor.signal : .secondary)
                    .accessibilityLabel("\(preset) PV")
                    .accessibilityAddTraits(preset == pv ? .isSelected : [])
                    .accessibilityIdentifier("\(identifier).\(preset)")
                }
            }
        }
        .onAppear { text = "\(pv)" }
        .onChange(of: pv) { _, new in if typed != new { text = "\(new)" } }
        .onChange(of: text) { _, _ in
            if let typed, ForceBudget.pvRange.contains(typed), typed != pv { budget = .pointValue(typed) }
        }
        .onChange(of: focused) { _, isFocused in
            if !isFocused { text = "\(pv)" }
        }
        .toolbar {
            if focused {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focused = false }
                        .accessibilityIdentifier("\(identifier).done")
                }
            }
        }
    }
}
