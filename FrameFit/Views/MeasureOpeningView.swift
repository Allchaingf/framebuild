//
//  MeasureOpeningView.swift  (Screen 02 — Measure Opening)
//  FrameFit
//
//  The drafting screen: 3 widths (top/centre/bottom) + 3 heights
//  (left/centre/right) + 2 diagonals, with a live opening diagram (blue tape,
//  diagonal cross) and a live rectangularity readout. iOS 14 safe.
//

import SwiftUI

struct MeasureOpeningView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) var presentationMode
    let openingID: UUID

    @State private var m = Measurement()
    @State private var primed = false
    @State private var savedFlash = false

    private var units: Units { store.units }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                let skew = MeasureEngine.skew(m, settings: store.settings)
                let mW = MeasureEngine.measuredWidth(m)
                let mH = MeasureEngine.measuredHeight(m)

                CardView {
                    VStack(spacing: 12) {
                        MeasureDiagram(measurement: m, skew: skew)
                            .frame(height: 190)
                        HStack {
                            liveStat("Min width", mW > 0 ? units.format(mW) : "—", Theme.accent)
                            Spacer()
                            liveStat("Min height", mH > 0 ? units.format(mH) : "—", Theme.accent)
                            Spacer()
                            liveStat("Skew", skew.hasData ? skew.level.displayName : "—", skew.level.color)
                        }
                    }
                }

                SectionHeader(title: "Width — 3 points", subtitle: "Top / centre / bottom", systemImage: "arrow.left.and.right")
                CardView {
                    VStack(spacing: 12) {
                        MeasureField(label: "Width top", mm: $m.widthTop, units: units)
                        MeasureField(label: "Width centre", mm: $m.widthCenter, units: units)
                        MeasureField(label: "Width bottom", mm: $m.widthBottom, units: units)
                    }
                }

                SectionHeader(title: "Height — 3 points", subtitle: "Left / centre / right", systemImage: "arrow.up.and.down")
                CardView {
                    VStack(spacing: 12) {
                        MeasureField(label: "Height left", mm: $m.heightLeft, units: units)
                        MeasureField(label: "Height centre", mm: $m.heightCenter, units: units)
                        MeasureField(label: "Height right", mm: $m.heightRight, units: units)
                    }
                }

                SectionHeader(title: "Diagonals", subtitle: "For the rectangularity check", systemImage: "line.diagonal")
                CardView {
                    VStack(spacing: 12) {
                        MeasureField(label: "Diagonal ↘ (TL→BR)", mm: $m.diagonal1, units: units)
                        MeasureField(label: "Diagonal ↙ (TR→BL)", mm: $m.diagonal2, units: units)
                        if m.hasDiagonals {
                            HStack {
                                Image(systemName: "info.circle").foregroundColor(skew.level.color)
                                Text("Diagonal difference: \(units.format(skew.diagonalDiff))")
                                    .font(Theme.caption()).foregroundColor(Theme.textSecondary)
                                Spacer()
                            }
                        }
                    }
                }

                HStack(spacing: 12) {
                    ActionButton(title: savedFlash ? "Saved ✓" : "Save Measurement",
                                 systemImage: savedFlash ? "checkmark" : "square.and.arrow.down") { persist(flash: true) }
                    ActionButton(title: "Clear", systemImage: "arrow.counterclockwise", kind: .secondary) {
                        withAnimation { m = Measurement() }
                    }
                }
                NavigationLink(destination: SkewCheckView(openingID: openingID)) {
                    ActionLabel(title: "Skew Check", systemImage: "angle", kind: .secondary)
                }.buttonStyle(PlainButtonStyle())
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)
        }
        .draftingScreen(showFrame: false)
        .navigationBarTitle("Measure Opening", displayMode: .inline)
        .onAppear {
            guard !primed, let o = store.opening(openingID) else { return }
            m = o.measurement; primed = true
        }
        .onDisappear { persist(flash: false) }
    }

    private func liveStat(_ label: String, _ value: String, _ tint: Color) -> some View {
        VStack(spacing: 2) {
            Text(label).font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
            Text(value).font(Theme.heading(15)).foregroundColor(tint)
        }
    }

    private func persist(flash: Bool) {
        guard let o = store.opening(openingID) else { return }
        store.saveMeasurement(m, for: o)
        if flash {
            UIApplication.shared.dismissKeyboard()
            withAnimation { savedFlash = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { savedFlash = false }
        }
    }
}

// MARK: - Live opening diagram

struct MeasureDiagram: View {
    let measurement: Measurement
    let skew: SkewResult

    var body: some View {
        GeometryReader { geo in
            let inset: CGFloat = 36
            let rect = CGRect(x: inset, y: inset, width: geo.size.width - inset * 2, height: geo.size.height - inset * 2)
            let mW = MeasureEngine.measuredWidth(measurement)
            let mH = MeasureEngine.measuredHeight(measurement)
            let topLean = leanFraction(spread: skew.widthSpread, base: mW)
            let sideLean = leanFraction(spread: skew.heightSpread, base: mH)

            ZStack {
                // frame quad (wood)
                OpeningQuad(topLean: topLean, sideLean: sideLean)
                    .stroke(Theme.wood, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                    .frame(width: rect.width, height: rect.height)
                    .position(x: rect.midX, y: rect.midY)

                // diagonal cross (blue, dashed)
                DiagonalCross(topLean: topLean, sideLean: sideLean)
                    .stroke(Theme.accent.opacity(0.55), style: StrokeStyle(lineWidth: 1.4, dash: [5, 4]))
                    .frame(width: rect.width, height: rect.height)
                    .position(x: rect.midX, y: rect.midY)

                // horizontal measuring tape across the centre
                DimensionArrow(horizontal: true)
                    .stroke(Theme.accent, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    .frame(width: rect.width, height: 14)
                    .position(x: rect.midX, y: rect.midY)

                // 3 width points on the left edge, 3 height points on the top edge
                ForEach(0..<3) { i in
                    let f = [0.16, 0.5, 0.84][i]
                    pointDot(filled: widthFilled(i))
                        .position(x: rect.minX, y: rect.minY + rect.height * CGFloat(f))
                    pointDot(filled: heightFilled(i))
                        .position(x: rect.minX + rect.width * CGFloat(f), y: rect.minY)
                }

                // labels
                Text(mW > 0 ? "\(Int(mW.rounded()))" : "W")
                    .font(Theme.mono(11)).foregroundColor(Theme.accent)
                    .position(x: rect.midX, y: rect.minY - 14)
                Text(mH > 0 ? "\(Int(mH.rounded()))" : "H")
                    .font(Theme.mono(11)).foregroundColor(Theme.accent)
                    .position(x: rect.maxX + 16, y: rect.midY)
            }
        }
    }

    private func widthFilled(_ i: Int) -> Bool { measurement.widths[i] > 0 }
    private func heightFilled(_ i: Int) -> Bool { measurement.heights[i] > 0 }

    private func pointDot(filled: Bool) -> some View {
        ZStack {
            Circle().fill(filled ? Theme.accent : Theme.surfaceAlt).frame(width: 12, height: 12)
            Circle().stroke(filled ? Color.white : Theme.stroke, lineWidth: 2).frame(width: 12, height: 12)
        }
    }

    private func leanFraction(spread: Double, base: Double) -> CGFloat {
        guard base > 0, spread > 0 else { return 0 }
        return CGFloat(min(0.10, spread / base * 1.5))
    }
}
