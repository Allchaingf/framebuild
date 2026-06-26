//
//  SplashView.swift
//  FrameFit
//
//  Thematic launch animation: a measuring tape unrolls along a window frame and
//  marks the three measurement points (top / centre / bottom). Three+
//  simultaneously animated layers — (1) warm paper gradient + drafting grid
//  shimmer, (2) the frame draws itself in + a blue tape extends and drops three
//  pulsing point markers, (3) the logo + title + "Measure thrice, order once."
//  spring in, then a designed scale-up/fade exit. A single coordinator timer
//  drives the staged sequence; every looping animation is torn down in
//  onDisappear. iOS 14 safe.
//

import SwiftUI

// MARK: - Window-frame outline (drawn via trim)

private struct FrameOutline: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        // outer frame
        p.addRect(CGRect(x: 0, y: 0, width: w, height: h))
        // inner sash
        let inset = w * 0.10
        p.addRect(CGRect(x: inset, y: inset, width: w - inset * 2, height: h - inset * 2))
        // central mullion
        p.move(to: CGPoint(x: w * 0.5, y: inset))
        p.addLine(to: CGPoint(x: w * 0.5, y: h - inset))
        return p
    }
}

struct SplashView: View {
    let onFinish: () -> Void

    // Loop teardown
    @State private var isVisible = true

    // Staged reveals
    @State private var showGrid = false
    @State private var drawFrame: CGFloat = 0
    @State private var tapeExtend: CGFloat = 0
    @State private var showPoints = false
    @State private var showLogo = false
    @State private var exiting = false

    // Looping layers
    @State private var shimmer = false
    @State private var pointPulse = false

    // Single coordinator timer
    @State private var timer: Timer?
    @State private var elapsed: Double = 0

    private let frameW: CGFloat = 188
    private let frameH: CGFloat = 156

    var body: some View {
        ZStack {
            // ---- Layer 1: warm paper gradient + drafting grid shimmer ----
            Theme.background.ignoresSafeArea()

            DraftingGrid(spacing: 30)
                .stroke(Theme.gridLine.opacity(showGrid ? 0.10 : 0), lineWidth: 0.7)
                .ignoresSafeArea()

            LinearGradient(colors: [.clear, Theme.wood.opacity(0.16), .clear],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .frame(width: 240)
                .rotationEffect(.degrees(22))
                .offset(x: shimmer ? 320 : -320, y: shimmer ? 180 : -180)
                .ignoresSafeArea()
                .opacity(showGrid ? 1 : 0)

            // ---- Layer 2: frame draws in + tape unrolls + 3 points ----
            ZStack {
                FrameOutline()
                    .trim(from: 0, to: drawFrame)
                    .stroke(Theme.wood, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                    .frame(width: frameW, height: frameH)

                // measuring tape along the left jamb (extends top -> bottom)
                tapeAndPoints
                    .frame(width: frameW, height: frameH)
            }
            .scaleEffect(exiting ? 1.5 : 1)
            .opacity(exiting ? 0 : 1)
            .offset(y: -36)

            // ---- Layer 3: logo + title ----
            VStack(spacing: 16) {
                logoMark
                    .scaleEffect(showLogo ? (exiting ? 1.5 : 1) : 0.4)
                    .opacity(showLogo ? (exiting ? 0 : 1) : 0)

                VStack(spacing: 5) {
                    Text("FRAME FIT")
                        .font(.system(size: 32, weight: .heavy, design: .rounded))
                        .foregroundColor(Theme.textPrimary)
                        .tracking(3)
                    Text("Measure thrice, order once.")
                        .font(Theme.caption(13))
                        .foregroundColor(Theme.textSecondary)
                }
                .opacity(showLogo ? (exiting ? 0 : 1) : 0)
                .offset(y: showLogo ? 0 : 18)
            }
            .offset(y: 150)
        }
        .onAppear { start() }
        .onDisappear { teardown() }
    }

    // MARK: - Tape + 3 measurement points

    private var tapeAndPoints: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let tapeX = w * 0.07
            let topY = h * 0.16, midY = h * 0.5, botY = h * 0.84
            ZStack(alignment: .top) {
                // tape line (vertical), grows downward
                Rectangle()
                    .fill(Theme.accent)
                    .frame(width: 3, height: h * 0.72 * tapeExtend)
                    .cornerRadius(2)
                    .position(x: tapeX, y: topY + (h * 0.72 * tapeExtend) / 2)

                // 3 point markers
                ForEach(Array([topY, midY, botY].enumerated()), id: \.offset) { _, py in
                    ZStack {
                        Circle().fill(Theme.measureGlow)
                            .frame(width: pointPulse ? 26 : 18, height: pointPulse ? 26 : 18)
                        Circle().fill(Theme.accent).frame(width: 11, height: 11)
                        Circle().stroke(Color.white, lineWidth: 2).frame(width: 11, height: 11)
                    }
                    .position(x: tapeX, y: py)
                    .scaleEffect(showPoints ? 1 : 0.1)
                    .opacity(showPoints ? 1 : 0)
                }
            }
        }
    }

    // MARK: - Logo

    private var logoMark: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .stroke(Theme.wood, lineWidth: 3)
                .frame(width: 86, height: 86)
            // blue measuring crosshair
            Path { p in
                p.move(to: CGPoint(x: 43, y: 10)); p.addLine(to: CGPoint(x: 43, y: 76))
                p.move(to: CGPoint(x: 10, y: 43)); p.addLine(to: CGPoint(x: 76, y: 43))
            }
            .stroke(Theme.accent, style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
            .frame(width: 86, height: 86)
            Image(systemName: "ruler")
                .font(.system(size: 30, weight: .bold))
                .foregroundColor(Theme.wood)
                .rotationEffect(.degrees(-45))
        }
    }

    // MARK: - Animation control

    private func start() {
        isVisible = true
        withAnimation(.linear(duration: 2.6).repeatForever(autoreverses: false)) { shimmer = true }
        withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { pointPulse = true }

        elapsed = 0
        let t = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
            elapsed += 0.05
            tick()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        guard isVisible else { return }
        if elapsed >= 0.1 && !showGrid {
            withAnimation(.easeOut(duration: 0.6)) { showGrid = true }
        }
        if elapsed >= 0.5 && drawFrame == 0 {
            withAnimation(.easeInOut(duration: 0.8)) { drawFrame = 1 }
        }
        if elapsed >= 1.0 && tapeExtend == 0 {
            withAnimation(.easeInOut(duration: 0.7)) { tapeExtend = 1 }
        }
        if elapsed >= 1.35 && !showPoints {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { showPoints = true }
        }
        if elapsed >= 1.7 && !showLogo {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) { showLogo = true }
        }
        if elapsed >= 2.45 && !exiting {
            withAnimation(.easeIn(duration: 0.45)) { exiting = true }
        }
        if elapsed >= 2.85 {
            timer?.invalidate(); timer = nil
            onFinish()
        }
    }

    private func teardown() {
        isVisible = false
        timer?.invalidate(); timer = nil
        // reset loop state so no animation leaks into the main app
        shimmer = false
        pointPulse = false
        showGrid = false
        drawFrame = 0
        tapeExtend = 0
        showPoints = false
        showLogo = false
    }
}
