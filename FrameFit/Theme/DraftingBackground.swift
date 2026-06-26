//
//  DraftingBackground.swift
//  FrameFit
//
//  The reusable drafting backdrop: warm paper gradient + a fine drawing grid +
//  a faint window-frame watermark in the corner. Drawn entirely with Shapes /
//  Paths (no assets). iOS 14 safe.
//

import SwiftUI

// MARK: - Drafting grid

struct DraftingGrid: Shape {
    var spacing: CGFloat = 26

    func path(in rect: CGRect) -> Path {
        var p = Path()
        var x: CGFloat = 0
        while x <= rect.width {
            p.move(to: CGPoint(x: x, y: 0))
            p.addLine(to: CGPoint(x: x, y: rect.height))
            x += spacing
        }
        var y: CGFloat = 0
        while y <= rect.height {
            p.move(to: CGPoint(x: 0, y: y))
            p.addLine(to: CGPoint(x: rect.width, y: y))
            y += spacing
        }
        return p
    }
}

// MARK: - Window-frame watermark (a casement window glyph drawn with lines)

struct FrameWatermark: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        // outer frame
        p.addRect(CGRect(x: 0, y: 0, width: w, height: h))
        // inner frame
        let inset = w * 0.07
        p.addRect(CGRect(x: inset, y: inset, width: w - inset * 2, height: h - inset * 2))
        // mullion (vertical divider)
        p.move(to: CGPoint(x: w * 0.5, y: inset))
        p.addLine(to: CGPoint(x: w * 0.5, y: h - inset))
        // transom (horizontal divider, upper third)
        p.move(to: CGPoint(x: inset, y: h * 0.36))
        p.addLine(to: CGPoint(x: w - inset, y: h * 0.36))
        // tilt-turn opening hint on the right sash
        p.move(to: CGPoint(x: w * 0.5, y: h - inset))
        p.addLine(to: CGPoint(x: w * 0.75, y: h * 0.36 + (h - inset - h * 0.36) / 2))
        p.addLine(to: CGPoint(x: w * 0.5, y: h * 0.36))
        return p
    }
}

// MARK: - Backdrop view

struct DraftingBackground: View {
    var showFrame: Bool = true

    var body: some View {
        ZStack {
            Theme.background
            DraftingGrid(spacing: 28)
                .stroke(Theme.gridLine.opacity(0.06), lineWidth: 0.6)
            DraftingGrid(spacing: 140)
                .stroke(Theme.gridLine.opacity(0.12), lineWidth: 1)

            if showFrame {
                FrameWatermark()
                    .stroke(Theme.wood.opacity(0.16),
                            style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                    .frame(width: 120, height: 150)
                    .position(x: UIScreen.main.bounds.width - 74, y: 128)
            }
        }
        .ignoresSafeArea()
    }
}

/// Convenience modifier so any screen can sit on the drafting backdrop.
extension View {
    func draftingScreen(showFrame: Bool = true) -> some View {
        ZStack {
            DraftingBackground(showFrame: showFrame)
            self
        }
    }
}
