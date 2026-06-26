//
//  CostEstimateView.swift  (Screen 10 — Cost Estimate)
//  FrameFit
//
//  Per-opening unit price + install + extras (доборы) with live totals in the
//  chosen currency. iOS 14 safe.
//

import SwiftUI

private struct CostTarget: Identifiable { let id: UUID }

struct CostEstimateView: View {
    @EnvironmentObject var store: AppStore
    @State private var editTarget: CostTarget?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                CardView {
                    VStack(spacing: 12) {
                        SectionHeader(title: "Project total", subtitle: store.currency.displayName, systemImage: "sum")
                        totalRow("Products", store.totalProducts, Theme.accent)
                        totalRow("Install", store.totalInstall, Theme.wood)
                        totalRow("Extras (доборы)", store.totalExtras, Theme.measuring)
                        Divider().background(Theme.stroke)
                        HStack {
                            Text("Grand total").font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
                            Spacer()
                            Text(store.money(store.grandTotal)).font(Theme.title(20)).foregroundColor(Theme.success)
                        }
                    }
                }

                if store.openings.isEmpty {
                    CardView {
                        EmptyStateView(systemImage: "rublesign.circle",
                                       title: "No openings",
                                       message: "Add openings to estimate product, install and extras costs.")
                    }
                } else {
                    SectionHeader(title: "Per opening", systemImage: "list.bullet.rectangle")
                    ForEach(store.openings) { o in
                        Button(action: { editTarget = CostTarget(id: o.id) }) { costRow(o) }
                            .buttonStyle(PlainButtonStyle())
                    }
                }
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)
        }
        .draftingScreen(showFrame: false)
        .navigationBarTitle("Cost Estimate", displayMode: .inline)
        .sheet(item: $editTarget) { t in CostEditSheet(openingID: t.id).environmentObject(store) }
    }

    private func totalRow(_ label: String, _ value: Double, _ tint: Color) -> some View {
        HStack {
            Circle().fill(tint).frame(width: 8, height: 8)
            Text(label).font(Theme.body()).foregroundColor(Theme.textSecondary)
            Spacer()
            Text(store.money(value)).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
        }
    }

    private func costRow(_ o: Opening) -> some View {
        CardView {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(o.name).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                    Text("Product \(store.money(store.productCost(o))) · Install \(store.money(store.installCost(o))) · Extras \(store.money(store.extrasCost(o)))")
                        .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(store.money(store.totalCost(o))).font(Theme.heading(16)).foregroundColor(Theme.success)
                    Image(systemName: "pencil").font(.system(size: 12)).foregroundColor(Theme.accent)
                }
            }
        }
    }
}

// MARK: - Cost editor

struct CostEditSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) var presentationMode
    let openingID: UUID

    @State private var unitPrice: Double = 0
    @State private var lines: [CostLine] = []
    @State private var primed = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    CardView {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Product price", subtitle: store.currency.displayName, systemImage: "rectangle.portrait")
                            LabeledNumberField(label: "Unit price (\(store.currency.code))", value: $unitPrice, decimals: 0)
                        }
                    }

                    CardView {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Install & extras", systemImage: "wrench.and.screwdriver.fill", tint: Theme.wood)
                            if lines.isEmpty {
                                Text("No lines yet. Add install or extra (доборы) costs.")
                                    .font(Theme.caption()).foregroundColor(Theme.textSecondary)
                            }
                            ForEach(Array(lines.enumerated()), id: \.element.id) { idx, _ in
                                VStack(spacing: 8) {
                                    HStack {
                                        TextField("Title (e.g. Install, Sill)", text: Binding(
                                            get: { lines[idx].title }, set: { lines[idx].title = $0 }))
                                            .font(Theme.body()).foregroundColor(Theme.textPrimary)
                                            .padding(8)
                                            .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                                        Button(action: { lines.remove(at: idx) }) {
                                            Image(systemName: "trash").foregroundColor(Theme.danger)
                                        }
                                    }
                                    HStack {
                                        LabeledNumberField(label: "Amount", value: Binding(
                                            get: { lines[idx].amount }, set: { lines[idx].amount = $0 }), decimals: 0)
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text("INSTALL?").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                                            Toggle("", isOn: Binding(get: { lines[idx].isInstall }, set: { lines[idx].isInstall = $0 }))
                                                .labelsHidden().toggleStyle(SwitchToggleStyle(tint: Theme.wood))
                                        }
                                    }
                                }
                                Divider().background(Theme.stroke)
                            }
                            ActionButton(title: "Add Line", systemImage: "plus", kind: .secondary) {
                                lines.append(CostLine(title: "", amount: 0, isInstall: false))
                            }
                        }
                    }

                    ActionButton(title: "Save", systemImage: "checkmark") { save() }
                }
                .padding(Theme.Space.m)
            }
            .draftingScreen(showFrame: false)
            .navigationBarTitle("Edit Cost", displayMode: .inline)
            .navigationBarItems(trailing: Button("Cancel") { presentationMode.wrappedValue.dismiss() }.foregroundColor(Theme.textSecondary))
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            guard !primed, let o = store.opening(openingID) else { return }
            unitPrice = o.unitPrice; lines = o.costLines; primed = true
        }
    }

    private func save() {
        guard var o = store.opening(openingID) else { presentationMode.wrappedValue.dismiss(); return }
        o.unitPrice = unitPrice
        o.costLines = lines.filter { !($0.title.trimmingCharacters(in: .whitespaces).isEmpty && $0.amount == 0) }
        store.updateOpening(o)
        UIApplication.shared.dismissKeyboard()
        presentationMode.wrappedValue.dismiss()
    }
}
