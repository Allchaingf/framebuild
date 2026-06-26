//
//  OrderSheetView.swift  (Screen 09 — Order Sheet)
//  FrameFit
//
//  Aggregates every ready-to-order opening into a supplier order sheet —
//  sizes, opening directions, spec and notes — and exports a real PDF.
//  iOS 14 safe.
//

import SwiftUI

private struct ShareURL: Identifiable { let id = UUID(); let url: URL }

struct OrderSheetView: View {
    @EnvironmentObject var store: AppStore
    @State private var shareURL: ShareURL?
    @State private var exportFailed = false

    private var ready: [Opening] { store.readyOpenings }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                HStack(spacing: 12) {
                    StatTile(value: "\(ready.count)", label: "On this sheet", systemImage: "doc.text.fill", tint: Theme.accent)
                    StatTile(value: store.money(ready.reduce(0) { $0 + store.totalCost($1) }),
                             label: "Sheet value", systemImage: "rublesign.circle.fill", tint: Theme.wood)
                }

                ActionButton(title: "Export PDF", systemImage: "square.and.arrow.up") { exportPDF() }

                CardView {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Supplier details", systemImage: "person.crop.square.fill", tint: Theme.wood)
                        LabeledField(label: "Supplier", text: supplierBinding, placeholder: "Supplier name")
                        LabeledField(label: "Measurer", text: measurerBinding, placeholder: "Your name / team")
                    }
                }

                if ready.isEmpty {
                    CardView {
                        EmptyStateView(systemImage: "tray",
                                       title: "Nothing ready yet",
                                       message: "Mark openings as ‘Ready to order’ on the Order Size screen to add them here.")
                    }
                } else {
                    SectionHeader(title: "Openings to order", subtitle: "\(ready.count) item(s)", systemImage: "shippingbox.fill")
                    ForEach(ready) { o in orderRow(o) }
                }
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)
        }
        .draftingScreen(showFrame: false)
        .navigationBarTitle("Order Sheet", displayMode: .inline)
        .sheet(item: $shareURL) { item in ShareSheet(items: [item.url]) }
        .alert(isPresented: $exportFailed) {
            Alert(title: Text("Export failed"), message: Text("Couldn't build the PDF. Try again."), dismissButton: .default(Text("OK")))
        }
    }

    private var supplierBinding: Binding<String> {
        Binding(get: { store.settings.supplierName }, set: { var s = store.settings; s.supplierName = $0; store.updateSettings(s) })
    }
    private var measurerBinding: Binding<String> {
        Binding(get: { store.settings.measurerName }, set: { var s = store.settings; s.measurerName = $0; store.updateSettings(s) })
    }

    private func orderRow(_ o: Opening) -> some View {
        let os = store.orderSize(o)
        let u = store.units
        return CardView {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(o.name).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                        Text("\(o.room) · \(o.item.displayName) · \(o.material.displayName)")
                            .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    }
                    Spacer()
                    TagChip(text: o.status.displayName, color: o.status.color, filled: true)
                }
                row("Order size", os.isValid ? "\(u.value(os.width)) × \(u.value(os.height)) \(u.short)" : "—", "ruler")
                row("Opening", o.sashes.sorted { $0.index < $1.index }.map { $0.summary }.joined(separator: " · "), "arrow.left.arrow.right")
                row("Glazing", "\(o.glazing.glass.displayName) \(o.glazing.profileSystem)", "square.stack.3d.up")
                row("Colour", "\(o.glazing.colorInside) / \(o.glazing.colorOutside)\(o.glazing.lowEmissivity ? " · low-E" : "")", "paintpalette")
                if !o.supplierNote.isEmpty { row("Note", o.supplierNote, "note.text") }
            }
        }
    }

    private func row(_ label: String, _ value: String, _ icon: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon).font(.system(size: 12, weight: .semibold)).foregroundColor(Theme.accent).frame(width: 18)
            Text(label).font(Theme.caption(12)).foregroundColor(Theme.textSecondary).frame(width: 78, alignment: .leading)
            Text(value).font(Theme.caption(12)).foregroundColor(Theme.textPrimary)
            Spacer()
        }
    }

    private func exportPDF() {
        if let url = PDFRenderer.orderSheet(openings: ready, settings: store.settings) {
            shareURL = ShareURL(url: url)
        } else { exportFailed = true }
    }
}
