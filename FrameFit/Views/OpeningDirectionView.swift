//
//  OpeningDirectionView.swift  (Screen 05 — Opening Direction)
//  FrameFit
//
//  Per-sash editor (hinge left/right, casement / tilt-turn / tilt / fixed) with
//  a drawn schematic using the architectural opening symbols. iOS 14 safe.
//

import SwiftUI

struct OpeningDirectionView: View {
    @EnvironmentObject var store: AppStore
    let openingID: UUID

    @State private var sashes: [Sash] = []
    @State private var primed = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                CardView {
                    VStack(spacing: 8) {
                        SashSchematic(sashes: sashes).frame(height: 170)
                        Text(summary).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                }

                ForEach(Array(sashes.enumerated()), id: \.element.id) { idx, sash in
                    sashCard(index: idx, sash: sash)
                }

                HStack(spacing: 12) {
                    ActionButton(title: "Add Sash", systemImage: "plus") { addSash() }
                    if sashes.count > 1 {
                        ActionButton(title: "Remove Last", systemImage: "minus", kind: .secondary) { removeLast() }
                    }
                }
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)
        }
        .draftingScreen(showFrame: false)
        .navigationBarTitle("Opening Direction", displayMode: .inline)
        .onAppear {
            guard !primed, let o = store.opening(openingID) else { return }
            sashes = o.sashes.isEmpty ? [Sash(index: 0)] : o.sashes.sorted { $0.index < $1.index }
            primed = true
        }
    }

    private var summary: String {
        sashes.sorted { $0.index < $1.index }.map { $0.summary }.joined(separator: " · ")
    }

    private func sashCard(index: Int, sash: Sash) -> some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    ZStack {
                        Circle().fill(Theme.wood.opacity(0.16)).frame(width: 30, height: 30)
                        Text("\(index + 1)").font(Theme.heading(14)).foregroundColor(Theme.wood)
                    }
                    Text("Sash \(index + 1)").font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                    Spacer()
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("MODE").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    Picker("", selection: Binding(get: { sash.mode }, set: { setMode($0, at: index) })) {
                        ForEach(SashMode.allCases) { Text($0.displayName).tag($0) }
                    }
                    .pickerStyle(MenuPickerStyle()).accentColor(Theme.accent)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(10)
                    .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                    .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.stroke, lineWidth: 1))
                }

                if sash.mode.usesHinge {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("HINGE SIDE").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                        SegmentSelector(options: [HingeSide.left, HingeSide.right], label: { $0.displayName },
                                        selection: Binding(get: { sash.hinge == .none ? .left : sash.hinge },
                                                           set: { setHinge($0, at: index) }), tint: Theme.wood)
                    }
                }
            }
        }
    }

    // MARK: - Mutations (persisted immediately)

    private func setMode(_ mode: SashMode, at index: Int) {
        guard sashes.indices.contains(index) else { return }
        sashes[index].mode = mode
        if !mode.usesHinge { sashes[index].hinge = .none }
        else if sashes[index].hinge == .none { sashes[index].hinge = .left }
        persist()
    }
    private func setHinge(_ hinge: HingeSide, at index: Int) {
        guard sashes.indices.contains(index) else { return }
        sashes[index].hinge = hinge
        persist()
    }
    private func addSash() {
        let next = (sashes.map { $0.index }.max() ?? -1) + 1
        withAnimation { sashes.append(Sash(index: next, mode: .casement, hinge: .left)) }
        persist()
    }
    private func removeLast() {
        guard sashes.count > 1 else { return }
        withAnimation { sashes.removeLast() }
        persist()
    }
    private func persist() {
        guard var o = store.opening(openingID) else { return }
        for i in sashes.indices { sashes[i].index = i }
        o.sashes = sashes
        store.updateOpening(o)
    }
}

// MARK: - Schematic

struct SashSchematic: View {
    let sashes: [Sash]

    var body: some View {
        GeometryReader { geo in
            let pad: CGFloat = 12
            let totalShare = max(1, sashes.reduce(0) { $0 + max(0.2, $1.widthShare) })
            let usableW = geo.size.width - pad * 2
            let h = geo.size.height - pad * 2
            HStack(spacing: 0) {
                ForEach(sashes.sorted { $0.index < $1.index }) { sash in
                    let w = usableW * CGFloat(max(0.2, sash.widthShare) / totalShare)
                    ZStack {
                        Rectangle().stroke(Theme.wood, lineWidth: 2.5)
                        SashOpeningLines(mode: sash.mode, hinge: sash.hinge)
                            .stroke(Theme.accent, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                            .padding(6)
                        if sash.mode == .fixed {
                            Text("Fixed").font(Theme.caption(10)).foregroundColor(Theme.textDisabled)
                        }
                    }
                    .frame(width: w, height: h)
                }
            }
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
    }
}
