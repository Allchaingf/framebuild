//
//  SillSlopeView.swift  (Screen 07 — Sill & Slope)
//  FrameFit
//
//  Interior sill (подоконник) and exterior drip / slope (отлив): overhang depth
//  and length, with a side-profile preview. iOS 14 safe.
//

import SwiftUI

struct SillSlopeView: View {
    @EnvironmentObject var store: AppStore
    let openingID: UUID

    @State private var s = SillSlope()
    @State private var primed = false
    @State private var savedFlash = false

    private var units: Units { store.units }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                CardView {
                    VStack(spacing: 6) {
                        SillSlopeProfile()
                            .fill(Theme.wood.opacity(0.28))
                            .overlay(SillSlopeProfile().stroke(Theme.wood, lineWidth: 1.6))
                            .frame(height: 130)
                        HStack {
                            Label("Interior sill", systemImage: "arrow.left").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                            Spacer()
                            Label("Exterior drip", systemImage: "arrow.right").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                        }
                    }
                }

                CardView {
                    VStack(alignment: .leading, spacing: 12) {
                        Toggle(isOn: $s.hasSill) {
                            Label("Interior sill (подоконник)", systemImage: "rectangle.bottomthird.inset.filled")
                                .font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                        }.toggleStyle(SwitchToggleStyle(tint: Theme.wood))
                        if s.hasSill {
                            MeasureField(label: "Sill overhang (depth)", mm: $s.sillDepth, units: units, tint: Theme.wood)
                            MeasureField(label: "Sill length", mm: $s.sillLength, units: units, tint: Theme.wood)
                        }
                    }
                }

                CardView {
                    VStack(alignment: .leading, spacing: 12) {
                        Toggle(isOn: $s.hasDrip) {
                            Label("Exterior drip / slope (отлив)", systemImage: "drop.fill")
                                .font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                        }.toggleStyle(SwitchToggleStyle(tint: Theme.accent))
                        if s.hasDrip {
                            MeasureField(label: "Drip overhang (depth)", mm: $s.dripDepth, units: units)
                            MeasureField(label: "Drip length", mm: $s.dripLength, units: units)
                        }
                    }
                }

                CardView {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHeader(title: "Note", systemImage: "note.text")
                        LabeledField(label: "Sill / drip note", text: $s.note, placeholder: "Optional")
                    }
                }

                ActionButton(title: savedFlash ? "Saved ✓" : "Save Sill & Drip",
                             systemImage: savedFlash ? "checkmark" : "square.and.arrow.down") { persist(flash: true) }
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)
        }
        .draftingScreen(showFrame: false)
        .navigationBarTitle("Sill & Slope", displayMode: .inline)
        .onAppear {
            guard !primed, let o = store.opening(openingID) else { return }
            s = o.sillSlope; primed = true
        }
        .onDisappear { persist(flash: false) }
    }

    private func persist(flash: Bool) {
        guard var o = store.opening(openingID) else { return }
        o.sillSlope = s
        store.updateOpening(o)
        if flash {
            UIApplication.shared.dismissKeyboard()
            withAnimation { savedFlash = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { savedFlash = false }
        }
    }
}
