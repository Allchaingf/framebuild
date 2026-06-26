//
//  Theme.swift
//  FrameFit
//
//  Central design system: the warm wood / amber + measure-blue palette
//  (adaptive light/dark), gradients, typography, spacing tokens and cached
//  formatters. `preferredColorScheme` (from Settings) flips the dynamic colors
//  automatically. Every API used here is iOS 14.0 safe.
//

import SwiftUI
import UIKit

// MARK: - Dynamic color helper

extension Color {
    /// Builds a color that adapts to the active interface style.
    static func dynamic(light: UInt, dark: UInt) -> Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        })
    }

    init(hex: UInt, alpha: Double = 1.0) {
        self = Color(UIColor(hex: hex, alpha: alpha))
    }
}

extension UIColor {
    convenience init(hex: UInt, alpha: Double = 1.0) {
        let r = CGFloat((hex & 0xFF0000) >> 16) / 255.0
        let g = CGFloat((hex & 0x00FF00) >> 8) / 255.0
        let b = CGFloat(hex & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: CGFloat(alpha))
    }
}

// MARK: - Theme namespace (warm paper + wood frame + blue measuring tape)

enum Theme {

    // Backgrounds — warm paper light / warm-dark wood dark
    static let bgTop      = Color.dynamic(light: 0xFBF8F3, dark: 0x1A150E)
    static let bgBottom   = Color.dynamic(light: 0xF1EADF, dark: 0x120E08)
    static let surface    = Color.dynamic(light: 0xFFFFFF, dark: 0x241D12)
    static let surfaceAlt = Color.dynamic(light: 0xFAF6EF, dark: 0x2C2417)   // hover / depth
    static let stroke     = Color.dynamic(light: 0xE7DCC9, dark: 0x3D3320)   // card borders

    // Drafting grid line (the blue measuring tape on paper)
    static let gridLine   = Color.dynamic(light: 0x2563EB, dark: 0x60A5FA)

    // Text
    static let textPrimary   = Color.dynamic(light: 0x2A2418, dark: 0xF2EAD9)
    static let textSecondary = Color.dynamic(light: 0x6A5C44, dark: 0xB6A684)
    static let textDisabled  = Color.dynamic(light: 0xA8987A, dark: 0x7C6E52)
    static let textOnAccent  = Color(hex: 0xFFFFFF)
    static let textOnWood     = Color(hex: 0x2A1C06)       // fixed: dark wood-ink on amber
    static let textSecondaryBtn = Color.dynamic(light: 0x4A3A1E, dark: 0xE7D6B4)

    // Brand — measure blue (primary) + wood/amber (secondary accent)
    static let accent      = Color.dynamic(light: 0x2563EB, dark: 0x60A5FA)  // measure blue
    static let accentActive = Color.dynamic(light: 0x1D4ED8, dark: 0x3B82F6)
    static let accentHi    = Color.dynamic(light: 0x60A5FA, dark: 0x93C5FD)
    static let wood        = Color.dynamic(light: 0xC2842E, dark: 0xE0A94A)  // wood frame
    static let woodHi      = Color.dynamic(light: 0xE0A94A, dark: 0xF0C674)

    // Semantic / status
    static let success = Color.dynamic(light: 0x22C55E, dark: 0x4ADE80)  // ready to order
    static let measuring = Color.dynamic(light: 0x2563EB, dark: 0x60A5FA)  // measure in progress
    static let warning = Color.dynamic(light: 0xF59E0B, dark: 0xFBBF24)  // skew / attention (завал)
    static let danger  = Color.dynamic(light: 0xEF4444, dark: 0xF87171)  // error

    // Gradients
    static var background: LinearGradient {
        LinearGradient(colors: [bgTop, bgBottom],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var accentGradient: LinearGradient {
        LinearGradient(colors: [accent, accentHi],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var woodGradient: LinearGradient {
        LinearGradient(colors: [wood, woodHi],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    // Soft glows from the spec
    static let measureGlow = Color(hex: 0x2563EB, alpha: 0.18)
    static let woodGlow    = Color(hex: 0xC2842E, alpha: 0.18)
    static let shadowColor = Color(hex: 0x503C14, alpha: 0.10)

    // Spacing scale
    enum Space {
        static let xs: CGFloat = 6
        static let s: CGFloat = 10
        static let m: CGFloat = 16
        static let l: CGFloat = 22
        static let xl: CGFloat = 32
    }

    // Corner radii
    enum Radius {
        static let s: CGFloat = 10
        static let m: CGFloat = 16
        static let l: CGFloat = 22
        static let pill: CGFloat = 100
    }

    // Typography (system fonts, rounded/weighted)
    static func title(_ size: CGFloat = 26) -> Font { .system(size: size, weight: .bold, design: .rounded) }
    static func heading(_ size: CGFloat = 19) -> Font { .system(size: size, weight: .semibold, design: .rounded) }
    static func body(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .regular, design: .rounded) }
    static func mono(_ size: CGFloat = 13) -> Font { .system(size: size, weight: .semibold, design: .monospaced) }
    static func caption(_ size: CGFloat = 12) -> Font { .system(size: size, weight: .medium, design: .rounded) }
}

// MARK: - Formatters (cached; .formatted() is iOS 15+, so we use these everywhere)

enum Formatters {
    static func currency(_ value: Double, code: String, symbol: String) -> String {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = code
        f.currencySymbol = symbol
        f.maximumFractionDigits = value.rounded() == value ? 0 : 2
        return f.string(from: NSNumber(value: value)) ?? "\(symbol)\(Int(value))"
    }

    static func decimal(_ value: Double, digits: Int = 1, grouping: Bool = true) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.usesGroupingSeparator = grouping
        f.maximumFractionDigits = digits
        f.minimumFractionDigits = 0
        return f.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func percent(_ value: Double) -> String { "\(Int(value.rounded()))%" }

    private static let medium: DateFormatter = {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .none; return f
    }()
    private static let dayTime: DateFormatter = {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short; return f
    }()
    private static let shortDay: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "MMM d"; return f
    }()

    static func date(_ d: Date) -> String { medium.string(from: d) }
    static func dateTime(_ d: Date) -> String { dayTime.string(from: d) }
    static func dayMonth(_ d: Date) -> String { shortDay.string(from: d) }

    static func relativeDays(to date: Date) -> String {
        let days = Calendar.current.dateComponents([.day],
                    from: Calendar.current.startOfDay(for: Date()),
                    to: Calendar.current.startOfDay(for: date)).day ?? 0
        if days == 0 { return "Today" }
        if days > 0 { return "in \(days)d" }
        return "\(-days)d ago"
    }
}

// MARK: - Keyboard dismissal (no @FocusState on iOS 14)

extension UIApplication {
    func dismissKeyboard() {
        sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
