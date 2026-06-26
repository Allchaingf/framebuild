//
//  ReportsView.swift  (Screen 11 — Reports)
//  FrameFit
//
//  A full read-out of every opening (clear size, order size, skew, spec) grouped
//  by room, with a real PDF export. iOS 14 safe.
//

import SwiftUI

private struct ShareURLR: Identifiable { let id = UUID(); let url: URL }

struct ReportsView: View {
    @EnvironmentObject var store: AppStore
    @State private var shareURL: ShareURLR?
    @State private var exportFailed = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                CardView {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Status summary", systemImage: "chart.pie.fill")
                        ForEach(OpeningStatus.allCases) { s in
                            let count = store.openings.filter { $0.status == s }.count
                            HStack {
                                Image(systemName: s.icon).foregroundColor(s.color).frame(width: 22)
                                Text(s.displayName).font(Theme.body()).foregroundColor(Theme.textPrimary)
                                Spacer()
                                Text("\(count)").font(Theme.heading(15)).foregroundColor(s.color)
                            }
                        }
                    }
                }

                ActionButton(title: "Export PDF", systemImage: "square.and.arrow.up") { exportPDF() }

                if store.openings.isEmpty {
                    CardView {
                        EmptyStateView(systemImage: "doc.text.magnifyingglass",
                                       title: "Nothing to report",
                                       message: "Add and measure openings to build a report.")
                    }
                } else {
                    ForEach(store.rooms, id: \.self) { room in
                        roomSection(room)
                    }
                }
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)
        }
        .draftingScreen(showFrame: false)
        .navigationBarTitle("Reports", displayMode: .inline)
        .sheet(item: $shareURL) { item in ShareSheet(items: [item.url]) }
        .alert(isPresented: $exportFailed) {
            Alert(title: Text("Export failed"), message: Text("Couldn't build the PDF. Try again."), dismissButton: .default(Text("OK")))
        }
    }

    private func roomSection(_ room: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: room, systemImage: "square.split.bottomrightquarter.fill", tint: Theme.wood)
            ForEach(store.openings(inRoom: room)) { o in reportRow(o) }
        }
    }

    private func reportRow(_ o: Opening) -> some View {
        let u = store.units
        let mW = MeasureEngine.measuredWidth(o.measurement)
        let mH = MeasureEngine.measuredHeight(o.measurement)
        let os = store.orderSize(o)
        let skew = store.skew(o)
        return CardView {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(o.name).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                    Spacer()
                    TagChip(text: o.status.displayName, color: o.status.color, filled: true)
                }
                line("Clear (min)", (mW > 0 && mH > 0) ? "\(u.value(mW)) × \(u.value(mH)) \(u.short)" : "—")
                line("Order size", os.isValid ? "\(u.value(os.width)) × \(u.value(os.height)) \(u.short)" : "—")
                line("Skew", skew.hasData ? "\(skew.level.displayName) (\(u.format(skew.worst)))" : "—")
                line("Spec", "\(o.material.displayName) · \(o.installType.displayName) · \(o.glazing.glass.displayName)")
                line("Opening", o.sashes.sorted { $0.index < $1.index }.map { $0.summary }.joined(separator: " · "))
            }
        }
    }

    private func line(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(label).font(Theme.caption(12)).foregroundColor(Theme.textSecondary).frame(width: 86, alignment: .leading)
            Text(value).font(Theme.caption(12)).foregroundColor(Theme.textPrimary)
            Spacer()
        }
    }

    private func exportPDF() {
        if let url = PDFRenderer.report(openings: store.openings, settings: store.settings) {
            shareURL = ShareURLR(url: url)
        } else { exportFailed = true }
    }
}
