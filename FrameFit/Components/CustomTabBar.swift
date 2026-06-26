//
//  CustomTabBar.swift
//  FrameFit
//
//  Custom themed tab bar (not the system TabView chrome). iOS 14 safe.
//

import SwiftUI

enum AppTab: Int, CaseIterable, Identifiable {
    case openings, order, reminders, history, settings
    var id: Int { rawValue }

    var title: String {
        switch self {
        case .openings: return "Openings"
        case .order: return "Order"
        case .reminders: return "Reminders"
        case .history: return "History"
        case .settings: return "Settings"
        }
    }
    var icon: String {
        switch self {
        case .openings: return "rectangle.split.2x2.fill"
        case .order: return "doc.text.fill"
        case .reminders: return "bell.fill"
        case .history: return "clock.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct CustomTabBar: View {
    @Binding var selection: AppTab
    var reminderBadge: Int = 0

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                Button(action: {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { selection = tab }
                }) {
                    VStack(spacing: 4) {
                        ZStack {
                            Image(systemName: tab.icon)
                                .font(.system(size: 19, weight: .semibold))
                                .foregroundColor(selection == tab ? Theme.accent : Theme.textSecondary)
                                .scaleEffect(selection == tab ? 1.12 : 1.0)
                            if tab == .reminders && reminderBadge > 0 {
                                Text("\(reminderBadge)")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(4)
                                    .background(Circle().fill(Theme.danger))
                                    .offset(x: 12, y: -10)
                            }
                        }
                        Text(tab.title)
                            .font(.system(size: 10, weight: selection == tab ? .bold : .medium, design: .rounded))
                            .foregroundColor(selection == tab ? Theme.accent : Theme.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.top, 10)
        .padding(.bottom, 6)
        .padding(.horizontal, 4)
        .background(
            BlurView(style: .systemThinMaterial)
                .overlay(Theme.surface.opacity(0.6))
                .overlay(Rectangle().fill(Theme.stroke).frame(height: 1), alignment: .top)
                .edgesIgnoringSafeArea(.bottom)
        )
    }
}
