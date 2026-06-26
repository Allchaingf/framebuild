//
//  Components.swift
//  FrameFit
//
//  Reusable UI kit: action buttons, cards, chips, stat tiles, progress, styled
//  inputs (including a unit-aware measurement field), segmented selector and
//  empty state. iOS 14 safe (custom ButtonStyles, value-form overlays).
//

import SwiftUI

// MARK: - Button styles

struct ActionButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary, wood, danger }
    var kind: Kind = .primary
    var fullWidth: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.heading(15))
            .foregroundColor(foreground)
            .padding(.vertical, 13)
            .padding(.horizontal, 18)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .background(background)
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.m)
                    .stroke(kind == .secondary ? Theme.stroke : Color.clear, lineWidth: 1.4)
            )
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m))
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }

    private var foreground: Color {
        switch kind {
        case .primary: return Theme.textOnAccent
        case .secondary: return Theme.textSecondaryBtn
        case .wood: return Theme.textOnWood
        case .danger: return Theme.textOnAccent
        }
    }

    @ViewBuilder
    private var background: some View {
        switch kind {
        case .primary: Theme.accentGradient
        case .secondary: Theme.surfaceAlt
        case .wood: Theme.woodGradient
        case .danger: LinearGradient(colors: [Theme.danger, Theme.danger.opacity(0.82)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

/// Convenience button with optional SF Symbol.
struct ActionButton: View {
    let title: String
    var systemImage: String? = nil
    var kind: ActionButtonStyle.Kind = .primary
    var fullWidth: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let img = systemImage { Image(systemName: img) }
                Text(title)
            }
        }
        .buttonStyle(ActionButtonStyle(kind: kind, fullWidth: fullWidth))
    }
}

/// A label styled like an ActionButton, for use inside NavigationLink
/// (NavigationLink is not a Button, so ButtonStyle can't be applied).
struct ActionLabel: View {
    let title: String
    var systemImage: String? = nil
    var kind: ActionButtonStyle.Kind = .primary
    var fullWidth: Bool = true

    var body: some View {
        HStack(spacing: 8) {
            if let img = systemImage { Image(systemName: img) }
            Text(title)
        }
        .font(Theme.heading(15))
        .foregroundColor(kind == .secondary ? Theme.textSecondaryBtn : (kind == .wood ? Theme.textOnWood : Theme.textOnAccent))
        .padding(.vertical, 13).padding(.horizontal, 18)
        .frame(maxWidth: fullWidth ? .infinity : nil)
        .background(background)
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m)
            .stroke(kind == .secondary ? Theme.stroke : Color.clear, lineWidth: 1.4))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m))
    }

    @ViewBuilder
    private var background: some View {
        switch kind {
        case .primary: Theme.accentGradient
        case .secondary: Theme.surfaceAlt
        case .wood: Theme.woodGradient
        case .danger: LinearGradient(colors: [Theme.danger, Theme.danger.opacity(0.82)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

// MARK: - Card container

struct CardView<Content: View>: View {
    var padding: CGFloat = Theme.Space.m
    let content: () -> Content
    init(padding: CGFloat = Theme.Space.m, @ViewBuilder content: @escaping () -> Content) {
        self.padding = padding; self.content = content
    }
    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.surface))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.stroke, lineWidth: 1))
            .shadow(color: Theme.shadowColor, radius: 8, x: 0, y: 4)
    }
}

// MARK: - Section header

struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var systemImage: String? = nil
    var tint: Color = Theme.accent

    var body: some View {
        HStack(spacing: 8) {
            if let img = systemImage {
                Image(systemName: img).foregroundColor(tint)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(Theme.heading(17)).foregroundColor(Theme.textPrimary)
                if let s = subtitle {
                    Text(s).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                }
            }
            Spacer()
        }
    }
}

// MARK: - Status chip

struct TagChip: View {
    let text: String
    var color: Color = Theme.accent
    var filled: Bool = false
    var systemImage: String? = nil

    var body: some View {
        HStack(spacing: 4) {
            if let img = systemImage { Image(systemName: img).font(.system(size: 10, weight: .bold)) }
            Text(text)
        }
        .font(Theme.caption(11))
        .foregroundColor(filled ? Theme.textOnAccent : color)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(Capsule().fill(filled ? color : color.opacity(0.16)))
    }
}

// MARK: - Stat tile

struct StatTile: View {
    let value: String
    let label: String
    var systemImage: String
    var tint: Color = Theme.accent

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: systemImage).font(.system(size: 15, weight: .bold)).foregroundColor(tint)
                Spacer()
            }
            Text(value).font(Theme.title(22)).foregroundColor(Theme.textPrimary)
            Text(label).font(Theme.caption()).foregroundColor(Theme.textSecondary)
        }
        .padding(Theme.Space.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.surface))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(tint.opacity(0.25), lineWidth: 1))
    }
}

// MARK: - Progress ring & bar

struct ProgressRing: View {
    var progress: Double           // 0...100
    var size: CGFloat = 64
    var lineWidth: CGFloat = 8
    var tint: Color = Theme.accent

    var body: some View {
        ZStack {
            Circle().stroke(Theme.stroke, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(min(max(progress, 0), 100) / 100))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int(progress.rounded()))%")
                .font(.system(size: size * 0.26, weight: .bold, design: .rounded))
                .foregroundColor(Theme.textPrimary)
        }
        .frame(width: size, height: size)
    }
}

struct ProgressBar: View {
    var progress: Double           // 0...100
    var tint: Color = Theme.accent
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.stroke)
                Capsule().fill(tint)
                    .frame(width: geo.size.width * CGFloat(min(max(progress, 0), 100) / 100))
            }
        }
        .frame(height: height)
    }
}

// MARK: - Styled text input

struct LabeledField: View {
    let label: String
    @Binding var text: String
    var placeholder: String = ""
    var keyboard: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label.uppercased()).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
            TextField(placeholder, text: $text)
                .font(Theme.body())
                .foregroundColor(Theme.textPrimary)
                .keyboardType(keyboard)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.stroke, lineWidth: 1))
        }
    }
}

// MARK: - Number entry (string-backed so decimals type cleanly on iOS 14)

struct LabeledNumberField: View {
    let label: String
    @Binding var value: Double
    var suffix: String = ""
    var decimals: Int = 2
    @State private var text: String = ""
    @State private var primed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label.uppercased()).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
            HStack {
                TextField("0", text: $text)
                    .keyboardType(.decimalPad)
                    .font(Theme.body())
                    .foregroundColor(Theme.textPrimary)
                    .onChange(of: text) { newVal in
                        let cleaned = newVal.replacingOccurrences(of: ",", with: ".")
                        if cleaned.isEmpty { value = 0 }
                        else if let v = Double(cleaned) { value = v }
                    }
                if !suffix.isEmpty {
                    Text(suffix).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.stroke, lineWidth: 1))
        }
        .onAppear {
            guard !primed else { return }
            text = value == 0 ? "" : Formatters.decimal(value, digits: decimals)
            primed = true
        }
    }
}

// MARK: - Unit-aware measurement field (canonical storage in millimetres)

struct MeasureField: View {
    let label: String
    @Binding var mm: Double
    var units: Units
    var tint: Color = Theme.accent
    @State private var text: String = ""
    @State private var primed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label.uppercased()).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
            HStack {
                TextField("0", text: $text)
                    .keyboardType(.decimalPad)
                    .font(Theme.heading(16))
                    .foregroundColor(Theme.textPrimary)
                    .onChange(of: text) { newVal in
                        let cleaned = newVal.replacingOccurrences(of: ",", with: ".")
                        if cleaned.isEmpty { mm = 0 }
                        else if let v = Double(cleaned) { mm = v / units.factorFromMM }
                    }
                Text(units.short).font(Theme.caption()).foregroundColor(tint)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(tint.opacity(0.4), lineWidth: 1))
        }
        .onAppear {
            guard !primed else { return }
            text = mm == 0 ? "" : Formatters.decimal(mm * units.factorFromMM, digits: units.decimals)
            primed = true
        }
    }
}

// MARK: - Segmented selector for small enum sets (2–4 options)

struct SegmentSelector<T: Hashable>: View {
    let options: [T]
    let label: (T) -> String
    @Binding var selection: T
    var tint: Color = Theme.accent

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.self) { opt in
                Button(action: {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selection = opt }
                }) {
                    Text(label(opt))
                        .font(Theme.caption(13))
                        .fontWeight(selection == opt ? .bold : .medium)
                        .foregroundColor(selection == opt ? Theme.textOnAccent : Theme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: Theme.Radius.s - 2)
                                .fill(selection == opt ? tint : Color.clear)
                        )
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.stroke, lineWidth: 1))
    }
}

// MARK: - Empty state

struct EmptyStateView: View {
    var systemImage: String = "ruler"
    var title: String
    var message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.system(size: 40, weight: .light))
                .foregroundColor(Theme.accent.opacity(0.7))
            Text(title).font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
            Text(message).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
    }
}

// MARK: - Screen scaffold (title + scroll content on the drafting backdrop)

struct ScreenScaffold<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    var showFrame: Bool = true
    let content: () -> Content

    init(_ title: String, subtitle: String? = nil, showFrame: Bool = true,
         @ViewBuilder content: @escaping () -> Content) {
        self.title = title; self.subtitle = subtitle; self.showFrame = showFrame; self.content = content
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(Theme.title(27)).foregroundColor(Theme.textPrimary)
                    if let s = subtitle {
                        Text(s).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                    }
                }
                .padding(.top, 4)
                content()
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)   // clear the custom tab bar
        }
        .draftingScreen(showFrame: showFrame)
    }
}
