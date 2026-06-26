//
//  GlazingSpecView.swift  (Screen 06 — Glazing / Spec)
//  FrameFit
//
//  Product specification: glass package, profile system, hardware, colours and
//  low-emissivity. iOS 14 safe.
//

import SwiftUI

struct GlazingSpecView: View {
    @EnvironmentObject var store: AppStore
    let openingID: UUID

    @State private var spec = GlazingSpec()
    @State private var primed = false
    @State private var savedFlash = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                CardView {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Glass package", systemImage: "square.stack.3d.up.fill", tint: Theme.measuring)
                        Picker("", selection: $spec.glass) {
                            ForEach(GlassPackage.allCases) { Text($0.displayName).tag($0) }
                        }
                        .pickerStyle(MenuPickerStyle()).accentColor(Theme.accent)
                        .frame(maxWidth: .infinity, alignment: .leading).padding(10)
                        .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.stroke, lineWidth: 1))

                        HStack(spacing: 6) {
                            ForEach(0..<3) { i in
                                Image(systemName: "rectangle.portrait.fill")
                                    .font(.system(size: 22))
                                    .foregroundColor(i < spec.glass.chambers + 1 ? Theme.accent : Theme.stroke)
                            }
                            Text("\(spec.glass.chambers) chamber(s)").font(Theme.caption()).foregroundColor(Theme.textSecondary)
                        }

                        Toggle(isOn: $spec.lowEmissivity) {
                            Label("Low-E / energy-saving glass", systemImage: "leaf.fill")
                                .font(Theme.body()).foregroundColor(Theme.textPrimary)
                        }.toggleStyle(SwitchToggleStyle(tint: Theme.success))
                    }
                }

                CardView {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Profile & hardware", systemImage: "gearshape.2.fill", tint: Theme.wood)
                        LabeledField(label: "Profile system", text: $spec.profileSystem, placeholder: "e.g. Rehau Blitz 60")
                        LabeledField(label: "Hardware", text: $spec.hardware, placeholder: "e.g. Roto NT")
                    }
                }

                CardView {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Colour", systemImage: "paintpalette.fill", tint: Theme.accent)
                        LabeledField(label: "Inside", text: $spec.colorInside, placeholder: "White")
                        LabeledField(label: "Outside", text: $spec.colorOutside, placeholder: "White")
                    }
                }

                CardView {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHeader(title: "Note", systemImage: "note.text")
                        LabeledField(label: "Spec note", text: $spec.note, placeholder: "Optional details")
                    }
                }

                ActionButton(title: savedFlash ? "Saved ✓" : "Save Spec",
                             systemImage: savedFlash ? "checkmark" : "square.and.arrow.down") { persist(flash: true) }
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)
        }
        .draftingScreen(showFrame: false)
        .navigationBarTitle("Glazing / Spec", displayMode: .inline)
        .onAppear {
            guard !primed, let o = store.opening(openingID) else { return }
            spec = o.glazing; primed = true
        }
        .onDisappear { persist(flash: false) }
    }

    private func persist(flash: Bool) {
        guard var o = store.opening(openingID) else { return }
        o.glazing = spec
        store.updateOpening(o)
        if flash {
            UIApplication.shared.dismissKeyboard()
            withAnimation { savedFlash = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { savedFlash = false }
        }
    }
}
