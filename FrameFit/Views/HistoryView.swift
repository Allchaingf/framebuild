//
//  HistoryView.swift  (Screen 12 — History)
//  FrameFit
//
//  A chronological feed of measured / ordered / installed events derived from
//  each opening's timestamps. iOS 14 safe.
//

import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var store: AppStore

    private var events: [AppStore.HistoryEvent] { store.historyEvents }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                HStack(spacing: 12) {
                    StatTile(value: "\(count(for: "Measured"))", label: "Measured", systemImage: "pencil.and.ruler.fill", tint: Theme.measuring)
                    StatTile(value: "\(count(for: "Ordered"))", label: "Ordered", systemImage: "shippingbox.fill", tint: Theme.wood)
                    StatTile(value: "\(count(for: "Installed"))", label: "Installed", systemImage: "checkmark.circle.fill", tint: Theme.success)
                }

                if events.isEmpty {
                    CardView {
                        EmptyStateView(systemImage: "clock.arrow.circlepath",
                                       title: "No history yet",
                                       message: "Measure, order and install openings to build a timeline.")
                    }
                } else {
                    CardView {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(Array(events.enumerated()), id: \.element.id) { idx, e in
                                timelineRow(e, isLast: idx == events.count - 1)
                            }
                        }
                    }
                }
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)
        }
        .draftingScreen(showFrame: false)
        .navigationBarTitle("History", displayMode: .inline)
    }

    private func count(for title: String) -> Int { events.filter { $0.title == title }.count }

    private func timelineRow(_ e: AppStore.HistoryEvent, isLast: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                Circle().fill(e.status.color).frame(width: 14, height: 14)
                    .overlay(Circle().stroke(Theme.surface, lineWidth: 2))
                if !isLast {
                    Rectangle().fill(Theme.stroke).frame(width: 2, height: 40)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(e.title).font(Theme.heading(14)).foregroundColor(e.status.color)
                    Spacer()
                    Text(Formatters.date(e.date)).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                }
                Text(e.openingName).font(Theme.body()).foregroundColor(Theme.textPrimary)
            }
            .padding(.bottom, isLast ? 0 : 16)
        }
    }
}
