//
//  SkewCheckView.swift  (Screen 03 — Skew Check)
//  FrameFit
//
//  Deviation / "завал" check: width & height spreads, diagonal difference,
//  classification (square / attention / warped) and a recommendation. Can spin
//  off a recheck reminder. iOS 14 safe.
//

import SwiftUI

struct SkewCheckView: View {
    @EnvironmentObject var store: AppStore
    let openingID: UUID
    @State private var addedReminder = false

    private var opening: Opening? { store.opening(openingID) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                if let o = opening {
                    let skew = store.skew(o)
                    let u = store.units

                    if !skew.hasData {
                        CardView {
                            EmptyStateView(systemImage: "ruler",
                                           title: "Not measured yet",
                                           message: "Enter at least one width and one height to run the skew check.")
                        }
                        NavigationLink(destination: MeasureOpeningView(openingID: o.id)) {
                            ActionLabel(title: "Measure Opening", systemImage: "pencil.and.ruler.fill")
                        }.buttonStyle(PlainButtonStyle())
                    } else {
                        // level banner
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Image(systemName: skew.level.icon).font(.system(size: 26)).foregroundColor(skew.level.color)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(skew.level.displayName).font(Theme.title(22)).foregroundColor(skew.level.color)
                                    Text("Worst deviation: \(u.format(skew.worst)) · by \(skew.dominantAxis)")
                                        .font(Theme.caption()).foregroundColor(Theme.textSecondary)
                                }
                                Spacer()
                            }
                            Text(skew.advice).font(Theme.body()).foregroundColor(Theme.textPrimary)
                        }
                        .padding(Theme.Space.m)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(skew.level.color.opacity(0.12)))
                        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(skew.level.color.opacity(0.5), lineWidth: 1))

                        // diagram
                        CardView {
                            MeasureDiagram(measurement: o.measurement, skew: skew).frame(height: 180)
                        }

                        // numbers
                        CardView {
                            VStack(spacing: 12) {
                                skewRow("Width spread", skew.widthSpread, threshold: store.settings.skewWarp, u: u)
                                Divider().background(Theme.stroke)
                                skewRow("Height spread", skew.heightSpread, threshold: store.settings.skewWarp, u: u)
                                Divider().background(Theme.stroke)
                                skewRow("Diagonal difference", skew.diagonalDiff, threshold: store.settings.skewWarp, u: u,
                                        disabled: !o.measurement.hasDiagonals)
                            }
                        }

                        // thresholds note
                        CardView {
                            HStack(spacing: 10) {
                                Image(systemName: "slider.horizontal.3").foregroundColor(Theme.accent)
                                Text("Square ≤ \(Int(store.settings.skewAttention)) \(u.short) · Attention ≤ \(Int(store.settings.skewWarp)) \(u.short) · Warped above. Adjust in Settings.")
                                    .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                            }
                        }

                        if skew.level != .ok {
                            ActionButton(title: addedReminder ? "Reminder added ✓" : "Add recheck reminder",
                                         systemImage: addedReminder ? "checkmark" : "bell.badge", kind: .wood) {
                                addRecheck(o)
                            }
                        }
                    }
                }
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)
        }
        .draftingScreen(showFrame: false)
        .navigationBarTitle("Skew Check", displayMode: .inline)
    }

    private func skewRow(_ label: String, _ value: Double, threshold: Double, u: Units, disabled: Bool = false) -> some View {
        HStack {
            Text(label).font(Theme.body()).foregroundColor(disabled ? Theme.textDisabled : Theme.textPrimary)
            Spacer()
            if disabled {
                Text("—").font(Theme.heading(15)).foregroundColor(Theme.textDisabled)
            } else {
                let tint = value > store.settings.skewWarp ? Theme.danger : (value > store.settings.skewAttention ? Theme.warning : Theme.success)
                Text(u.format(value)).font(Theme.heading(15)).foregroundColor(tint)
            }
        }
    }

    private func addRecheck(_ o: Opening) {
        let due = Calendar.current.date(byAdding: .day, value: ReminderKind.recheckSkew.defaultLeadDays, to: Date()) ?? Date()
        let r = Reminder(openingID: o.id, kind: .recheckSkew,
                         title: "Recheck skew — \(o.name)",
                         note: "Worst deviation \(Int(store.skew(o).worst.rounded())) mm.",
                         dueDate: due, isDone: false, notificationID: UUID().uuidString)
        NotificationManager.shared.requestAuthorization { _ in }
        store.saveReminder(r)
        withAnimation { addedReminder = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { addedReminder = false }
    }
}
