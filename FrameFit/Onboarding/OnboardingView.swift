//
//  OnboardingView.swift
//  FrameFit
//
//  Four onboarding screens, first launch only. Each has a unique interactive
//  gesture: (1) tap-to-burst particles, (2) drag-to-set material knob,
//  (3) scroll-driven parallax, (4) press-and-hold tape preview. Choices are
//  persisted into AppSettings. iOS 14 safe (PageTabViewStyle, presentationMode).
//

import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var store: AppStore
    let onComplete: () -> Void

    @State private var page = 0
    @State private var item: ItemType = .window
    @State private var material: Material = .pvc
    @State private var install: InstallType = .inOpening
    @State private var units: Units = .mm

    var body: some View {
        ZStack {
            DraftingBackground(showFrame: true)

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button("Skip") { finish() }
                        .font(Theme.caption(14))
                        .foregroundColor(Theme.textSecondary)
                        .padding(.horizontal, Theme.Space.m)
                        .padding(.top, Theme.Space.m)
                }

                TabView(selection: $page) {
                    ItemPage(item: $item).tag(0)
                    MaterialPage(material: $material).tag(1)
                    InstallPage(install: $install).tag(2)
                    UnitsPage(units: $units).tag(3)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))

                // Dots
                HStack(spacing: 8) {
                    ForEach(0..<4) { i in
                        Capsule()
                            .fill(i == page ? Theme.accent : Theme.stroke)
                            .frame(width: i == page ? 22 : 8, height: 8)
                            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: page)
                    }
                }
                .padding(.vertical, 12)

                ActionButton(title: primaryTitle,
                             systemImage: page == 3 ? "ruler.fill" : "arrow.right") {
                    advance()
                }
                .padding(.horizontal, Theme.Space.l)
                .padding(.bottom, Theme.Space.l)
            }
        }
    }

    private var primaryTitle: String {
        switch page {
        case 0: return "Set Item"
        case 1: return "Set Material"
        case 2: return "Set Install"
        default: return "Start Measuring"
        }
    }

    private func advance() {
        if page < 3 {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { page += 1 }
        } else {
            finish()
        }
    }

    private func finish() {
        var s = store.settings
        s.defaultItem = item
        s.defaultMaterial = material
        s.defaultInstall = install
        s.units = units
        store.updateSettings(s)
        onComplete()
    }
}

// MARK: - Page 1: Item (tap-to-burst)

private struct ItemPage: View {
    @Binding var item: ItemType
    @State private var bursts: [Burst] = []
    @State private var pulse = false

    struct Burst: Identifiable { let id = UUID(); let angle: Double; var go = false }

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Space.l) {
                header("What are you measuring?",
                       "Tap to pick the item — it tunes the gap rules and fields.")

                ZStack {
                    ForEach(bursts) { b in
                        Circle().fill(Theme.wood)
                            .frame(width: 8, height: 8)
                            .offset(x: b.go ? CGFloat(cos(b.angle)) * 88 : 0,
                                    y: b.go ? CGFloat(sin(b.angle)) * 88 : 0)
                            .opacity(b.go ? 0 : 1)
                    }
                    Circle()
                        .fill(Theme.accentGradient)
                        .frame(width: 116, height: 116)
                        .scaleEffect(pulse ? 1.05 : 0.97)
                        .shadow(color: Theme.measureGlow, radius: 18)
                        .overlay(Image(systemName: item.icon)
                            .font(.system(size: 46, weight: .bold))
                            .foregroundColor(.white))
                }
                .onTapGesture { burst() }
                .frame(height: 132)

                VStack(spacing: 10) {
                    ForEach(ItemType.allCases) { it in
                        Button(action: {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { item = it }
                            burst()
                        }) {
                            HStack {
                                Image(systemName: it.icon)
                                    .foregroundColor(item == it ? .white : Theme.accent).frame(width: 28)
                                Text(it.displayName).font(Theme.heading(15))
                                    .foregroundColor(item == it ? .white : Theme.textPrimary)
                                Spacer()
                                if item == it { Image(systemName: "checkmark.circle.fill").foregroundColor(.white) }
                            }
                            .padding(13)
                            .background(RoundedRectangle(cornerRadius: Theme.Radius.m)
                                .fill(item == it ? Theme.accent : Theme.surface))
                            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m)
                                .stroke(Theme.stroke, lineWidth: item == it ? 0 : 1))
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal, Theme.Space.l)
                Spacer(minLength: 30)
            }
        }
        .onAppear { withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) { pulse = true } }
        .onDisappear { pulse = false; bursts.removeAll() }
    }

    private func burst() {
        bursts = (0..<12).map { Burst(angle: Double($0) / 12 * 2 * .pi) }
        DispatchQueue.main.async {
            withAnimation(.easeOut(duration: 0.6)) { for i in bursts.indices { bursts[i].go = true } }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { bursts.removeAll() }
    }
}

// MARK: - Page 2: Material (drag knob)

private struct MaterialPage: View {
    @Binding var material: Material
    private let options = Material.allCases

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Space.l) {
                header("Pick the material", "Drag the marker — it sets the default mounting gaps.")

                GeometryReader { geo in
                    let trackWidth = geo.size.width - 60
                    let segment = trackWidth / CGFloat(options.count - 1)
                    let index = options.firstIndex(of: material) ?? 0
                    let knobX = 30 + CGFloat(index) * segment

                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.surfaceAlt).frame(height: 10)
                            .overlay(Capsule().stroke(Theme.stroke, lineWidth: 1))
                        Capsule().fill(Theme.woodGradient).frame(width: knobX, height: 10)
                        Circle()
                            .fill(Theme.wood)
                            .frame(width: 36, height: 36)
                            .overlay(Image(systemName: material.icon).foregroundColor(Theme.textOnWood).font(.system(size: 14, weight: .bold)))
                            .shadow(color: Theme.woodGlow, radius: 8, y: 3)
                            .position(x: knobX, y: 5)
                            .gesture(
                                DragGesture(minimumDistance: 0)
                                    .onChanged { v in
                                        let clamped = min(max(v.location.x - 30, 0), trackWidth)
                                        let idx = Int((clamped / segment).rounded())
                                        let m = options[min(max(idx, 0), options.count - 1)]
                                        if m != material {
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { material = m }
                                        }
                                    }
                            )
                    }
                    .frame(height: 40)
                    .position(x: geo.size.width / 2, y: 30)
                }
                .frame(height: 60)
                .padding(.horizontal, Theme.Space.l)

                HStack {
                    ForEach(options) { m in
                        Text(m.displayName)
                            .font(Theme.caption(12))
                            .fontWeight(material == m ? .bold : .regular)
                            .foregroundColor(material == m ? Theme.wood : Theme.textSecondary)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, Theme.Space.l)

                CardView {
                    let g = material.defaultGaps()
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: material.icon).foregroundColor(Theme.wood)
                            Text("\(material.displayName) default gaps").font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
                        }
                        Text("Mounting gap per side, in millimetres:")
                            .font(Theme.caption()).foregroundColor(Theme.textSecondary)
                        HStack(spacing: 8) {
                            gapTile("L", g.left); gapTile("R", g.right)
                            gapTile("T", g.top); gapTile("B", g.bottom)
                            gapTile("¼", g.quarter)
                        }
                    }
                }
                .padding(.horizontal, Theme.Space.l)
                Spacer(minLength: 30)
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

// MARK: - Page 3: Install (scroll parallax)

private struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

private struct InstallPage: View {
    @Binding var install: InstallType
    @State private var offset: CGFloat = 0

    var body: some View {
        ScrollView {
            ZStack(alignment: .top) {
                FrameWatermark()
                    .stroke(Theme.wood.opacity(0.20), lineWidth: 1.6)
                    .frame(width: 130, height: 160)
                    .offset(x: 96, y: -offset * 0.5 + 16)
                Image(systemName: "ruler")
                    .font(.system(size: 120, weight: .thin))
                    .foregroundColor(Theme.accent.opacity(0.10))
                    .rotationEffect(.degrees(-30))
                    .offset(x: -104, y: -offset * 0.3 + 50)

                VStack(spacing: Theme.Space.l) {
                    GeometryReader { proxy in
                        Color.clear.preference(key: ScrollOffsetKey.self,
                                               value: proxy.frame(in: .named("scroll")).minY)
                    }
                    .frame(height: 0)

                    VStack(spacing: 6) {
                        Text("How is it installed?")
                            .font(Theme.title(26)).foregroundColor(Theme.textPrimary)
                            .offset(y: offset * 0.12)
                        Text("Scroll to compare — it sets the order-size formula.")
                            .font(Theme.caption(13)).foregroundColor(Theme.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, Theme.Space.xl)
                    .padding(.horizontal, Theme.Space.l)

                    ForEach(InstallType.allCases) { type in
                        Button(action: {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { install = type }
                        }) {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Image(systemName: type == .inOpening ? "square.dashed" : "square.righthalf.filled")
                                        .foregroundColor(install == type ? .white : Theme.accent)
                                    Text(type.displayName).font(Theme.heading(16))
                                        .foregroundColor(install == type ? .white : Theme.textPrimary)
                                    Spacer()
                                    if install == type { Image(systemName: "checkmark.circle.fill").foregroundColor(.white) }
                                }
                                Text(type.formulaNote)
                                    .font(Theme.caption(12))
                                    .foregroundColor(install == type ? .white.opacity(0.9) : Theme.textSecondary)
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: Theme.Radius.m)
                                .fill(install == type ? Theme.accent : Theme.surface))
                            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m)
                                .stroke(Theme.stroke, lineWidth: install == type ? 0 : 1))
                        }
                        .buttonStyle(PlainButtonStyle())
                        .padding(.horizontal, Theme.Space.l)
                    }
                    Spacer(minLength: 60)
                }
            }
        }
        .coordinateSpace(name: "scroll")
        .onPreferenceChange(ScrollOffsetKey.self) { offset = $0 }
    }
}

// MARK: - Page 4: Units (press-and-hold tape preview)

private struct UnitsPage: View {
    @Binding var units: Units
    @State private var holding = false

    private var sampleMM: Double { 1450 }

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Space.l) {
                header("Measurement units", "Choose mm or cm — then press & hold the tape to preview a reading.")

                // press-and-hold tape preview (unique gesture: long press / drag-hold)
                ZStack {
                    RoundedRectangle(cornerRadius: Theme.Radius.m)
                        .fill(Theme.surface)
                        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.stroke, lineWidth: 1))
                    VStack(spacing: 12) {
                        // ruler with ticks
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                ForEach(0..<21) { i in
                                    Rectangle()
                                        .fill(Theme.gridLine.opacity(0.5))
                                        .frame(width: 1, height: i % 5 == 0 ? 18 : 10)
                                        .offset(x: CGFloat(i) * (geo.size.width / 20), y: i % 5 == 0 ? 0 : 4)
                                }
                                Capsule().fill(Theme.accent)
                                    .frame(width: holding ? geo.size.width : 0, height: 4)
                                    .offset(y: 22)
                            }
                        }
                        .frame(height: 44)
                        Text(holding ? units.format(sampleMM) : "Hold to measure")
                            .font(Theme.title(22))
                            .foregroundColor(holding ? Theme.accent : Theme.textSecondary)
                    }
                    .padding(Theme.Space.l)
                }
                .frame(height: 150)
                .padding(.horizontal, Theme.Space.l)
                .gesture(
                    LongPressGesture(minimumDuration: 0.0)
                        .sequenced(before: DragGesture(minimumDistance: 0))
                        .onChanged { _ in
                            if !holding { withAnimation(.easeOut(duration: 0.5)) { holding = true } }
                        }
                        .onEnded { _ in withAnimation(.easeIn(duration: 0.3)) { holding = false } }
                )

                HStack(spacing: 12) {
                    ForEach(Units.allCases) { u in
                        Button(action: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { units = u }
                        }) {
                            VStack(spacing: 4) {
                                Text(u.short.uppercased()).font(Theme.title(24))
                                    .foregroundColor(units == u ? .white : Theme.textPrimary)
                                Text(u.displayName).font(Theme.caption(11))
                                    .foregroundColor(units == u ? .white.opacity(0.9) : Theme.textSecondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background(RoundedRectangle(cornerRadius: Theme.Radius.m)
                                .fill(units == u ? Theme.accent : Theme.surface))
                            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m)
                                .stroke(Theme.stroke, lineWidth: units == u ? 0 : 1))
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal, Theme.Space.l)
                Spacer(minLength: 30)
            }
        }
        .onDisappear { holding = false }
    }
}

// MARK: - Shared header

private func header(_ title: String, _ subtitle: String) -> some View {
    VStack(spacing: 6) {
        Text(title)
            .font(Theme.title(28)).multilineTextAlignment(.center)
            .foregroundColor(Theme.textPrimary)
        Text(subtitle)
            .font(Theme.caption(13)).foregroundColor(Theme.textSecondary)
            .multilineTextAlignment(.center)
    }
    .padding(.horizontal, Theme.Space.l)
    .padding(.top, Theme.Space.l)
}
