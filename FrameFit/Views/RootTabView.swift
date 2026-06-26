//
//  RootTabView.swift
//  FrameFit
//
//  The main app shell: a custom themed tab bar over five navigation stacks.
//  Tab 2 ("Order") is a hub linking the Order Sheet, Cost Estimate and Reports.
//  iOS 14 safe (NavigationView + StackNavigationViewStyle).
//

import SwiftUI

struct RootTabView: View {
    @EnvironmentObject var store: AppStore
    @State private var tab: AppTab = .openings

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case .openings:
                    NavigationView { OpeningListView() }.navigationViewStyle(StackNavigationViewStyle())
                case .order:
                    NavigationView { OrderHubView() }.navigationViewStyle(StackNavigationViewStyle())
                case .reminders:
                    NavigationView { RemindersView() }.navigationViewStyle(StackNavigationViewStyle())
                case .history:
                    NavigationView { HistoryView() }.navigationViewStyle(StackNavigationViewStyle())
                case .settings:
                    NavigationView { SettingsView() }.navigationViewStyle(StackNavigationViewStyle())
                }
            }

            CustomTabBar(selection: $tab, reminderBadge: store.dueReminderCount)
        }
        .edgesIgnoringSafeArea(.bottom)
    }
}

// MARK: - Order hub (Order Sheet / Cost Estimate / Reports)

struct OrderHubView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        ScreenScaffold("Order & Output", subtitle: "Sheets, costs and reports for the supplier") {
            HStack(spacing: 12) {
                StatTile(value: "\(store.readyToOrderCount)", label: "Ready to order",
                         systemImage: "checkmark.seal.fill", tint: Theme.success)
                StatTile(value: "\(store.openings.count)", label: "Total openings",
                         systemImage: "rectangle.split.2x2.fill", tint: Theme.accent)
            }

            NavRow(title: "Order Sheet", subtitle: "Sizes, openings & spec for the supplier — export PDF",
                   systemImage: "doc.text.fill", tint: Theme.accent) { OrderSheetView() }
            NavRow(title: "Cost Estimate", subtitle: "Products + install + extras (доборы)",
                   systemImage: "rublesign.circle.fill", tint: Theme.wood) { CostEstimateView() }
            NavRow(title: "Reports", subtitle: "All openings, sizes & spec — export PDF",
                   systemImage: "chart.bar.doc.horizontal.fill", tint: Theme.measuring) { ReportsView() }
        }
        .navigationBarTitle("Order", displayMode: .inline)
    }
}

// MARK: - Reusable card-style navigation link

struct NavRow<Destination: View>: View {
    let title: String
    var subtitle: String? = nil
    var systemImage: String
    var tint: Color = Theme.accent
    @ViewBuilder var destination: () -> Destination

    var body: some View {
        NavigationLink(destination: destination()) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12).fill(tint.opacity(0.16)).frame(width: 46, height: 46)
                    Image(systemName: systemImage).font(.system(size: 19, weight: .semibold)).foregroundColor(tint)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
                    if let s = subtitle {
                        Text(s).font(Theme.caption(12)).foregroundColor(Theme.textSecondary).lineLimit(2)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(Theme.textDisabled)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.surface))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.stroke, lineWidth: 1))
            .shadow(color: Theme.shadowColor, radius: 6, x: 0, y: 3)
        }
        .buttonStyle(PlainButtonStyle())
    }
}
