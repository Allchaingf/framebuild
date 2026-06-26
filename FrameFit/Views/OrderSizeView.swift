//
//  OrderSizeView.swift  (Screen 04 — Order Size)
//  FrameFit
//
//  The unique calculation, shown transparently: min(width)/min(height) minus
//  mounting gaps (formula depends on install type) = the product order size.
//  iOS 14 safe.
//

import SwiftUI

struct OrderSizeView: View {
    @EnvironmentObject var store: AppStore
    let openingID: UUID

    private var opening: Opening? { store.opening(openingID) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                if let o = opening {
                    let os = store.orderSize(o)
                    let g = store.settings.gaps(for: o.material)
                    let u = store.units
                    let mW = MeasureEngine.measuredWidth(o.measurement)
                    let mH = MeasureEngine.measuredHeight(o.measurement)

                    // result
                    CardView {
                        VStack(spacing: 8) {
                            Text("ORDER THIS SIZE (W × H)").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                            if os.isValid {
                                Text("\(u.value(os.width)) × \(u.value(os.height))")
                                    .font(.system(size: 38, weight: .heavy, design: .rounded))
                                    .foregroundColor(Theme.accent)
                                Text(u.short).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                            } else {
                                Text("Not measured").font(Theme.title(22)).foregroundColor(Theme.textDisabled)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }

                    // install type (affects the formula)
                    CardView {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeader(title: "Install type", subtitle: "Changes the formula", systemImage: "square.righthalf.filled")
                            SegmentSelector(options: InstallType.allCases, label: { $0.displayName },
                                            selection: Binding(get: { o.installType },
                                                               set: { var c = o; c.installType = $0; store.updateOpening(c) }))
                            Text(o.installType.formulaNote).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                        }
                    }

                    if os.isValid {
                        // width math
                        mathCard(title: "Width", steps: os.widthSteps, icon: "arrow.left.and.right")
                        // height math
                        mathCard(title: "Height", steps: os.heightSteps, icon: "arrow.up.and.down")
                    } else {
                        CardView {
                            EmptyStateView(systemImage: "ruler",
                                           title: "Measure first",
                                           message: "Enter widths and heights to compute the order size.")
                        }
                        NavigationLink(destination: MeasureOpeningView(openingID: o.id)) {
                            ActionLabel(title: "Measure Opening", systemImage: "pencil.and.ruler.fill")
                        }.buttonStyle(PlainButtonStyle())
                    }

                    // gaps used
                    CardView {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionHeader(title: "\(o.material.displayName) gaps used", subtitle: "Per side, from Settings", systemImage: "ruler.fill", tint: Theme.wood)
                            HStack(spacing: 8) {
                                gapTile("L", g.left); gapTile("R", g.right)
                                gapTile("T", g.top); gapTile("B", g.bottom)
                                if o.installType == .inQuarter { gapTile("¼", g.quarter) }
                            }
                            HStack(spacing: 6) {
                                Image(systemName: "info.circle").foregroundColor(Theme.textSecondary)
                                Text("Clear opening (min): \(mW > 0 ? u.format(mW) : "—") × \(mH > 0 ? u.format(mH) : "—")")
                                    .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                            }
                        }
                    }

                    if os.isValid && o.status != .readyToOrder && o.status != .ordered && o.status != .installed {
                        ActionButton(title: "Mark Ready to Order", systemImage: "checkmark.seal.fill") {
                            store.setStatus(.readyToOrder, for: o)
                        }
                    } else if o.status == .readyToOrder {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.seal.fill").foregroundColor(Theme.success)
                            Text("Marked ready to order.").font(Theme.body()).foregroundColor(Theme.textPrimary)
                            Spacer()
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.success.opacity(0.12)))
                    }
                }
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)
        }
        .draftingScreen(showFrame: false)
        .navigationBarTitle("Order Size", displayMode: .inline)
    }

    private func mathCard(title: String, steps: [String], icon: String) -> some View {
        CardView {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(title: title, systemImage: icon)
                ForEach(Array(steps.enumerated()), id: \.offset) { idx, step in
                    let isResult = idx == steps.count - 1
                    HStack {
                        Text(step)
                            .font(isResult ? Theme.heading(15) : Theme.body())
                            .foregroundColor(isResult ? Theme.accent : Theme.textSecondary)
                        Spacer()
                    }
                    if !isResult { Divider().background(Theme.stroke.opacity(0.5)) }
                }
            }
        }
    }

    private func gapTile(_ label: String, _ value: Double) -> some View {
        VStack(spacing: 2) {
            Text(label).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
            Text("\(Int(value))").font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
    }
}
