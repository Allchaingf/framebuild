//
//  OpeningShapes.swift
//  FrameFit
//
//  Drafting primitives drawn with Shape/Path (no Canvas, iOS 14 safe):
//  the opening quadrilateral, dimension arrows, the diagonal cross, sash
//  opening symbols (casement / tilt / tilt-turn) and a sill+drip side profile.
//

import SwiftUI

// MARK: - Opening outline (a quadrilateral that can show skew)

/// Draws the opening as a quadrilateral. Corner offsets (0…1, fraction of the
/// frame) let the diagram lean to visualise a racked / out-of-square opening.
struct OpeningQuad: Shape {
    /// horizontal lean of the top edge (positive = top shifts right), 0…0.12
    var topLean: CGFloat = 0
    /// vertical lean of the right edge (positive = right edge drops), 0…0.12
    var sideLean: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        let tl = CGPoint(x: topLean * w,          y: 0)
        let tr = CGPoint(x: w,                     y: sideLean * h)
        let br = CGPoint(x: w - topLean * w,       y: h)
        let bl = CGPoint(x: 0,                     y: h - sideLean * h)
        var p = Path()
        p.move(to: tl)
        p.addLine(to: tr)
        p.addLine(to: br)
        p.addLine(to: bl)
        p.closeSubpath()
        return p
    }
}

// MARK: - Diagonal cross (rectangularity check)

struct DiagonalCross: Shape {
    var topLean: CGFloat = 0
    var sideLean: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        let tl = CGPoint(x: topLean * w,     y: 0)
        let tr = CGPoint(x: w,               y: sideLean * h)
        let br = CGPoint(x: w - topLean * w, y: h)
        let bl = CGPoint(x: 0,               y: h - sideLean * h)
        var p = Path()
        p.move(to: tl); p.addLine(to: br)
        p.move(to: tr); p.addLine(to: bl)
        return p
    }
}

// MARK: - Dimension arrow (a measuring line with arrowheads and end ticks)

struct DimensionArrow: Shape {
    var horizontal: Bool = true
    var headSize: CGFloat = 7

    func path(in rect: CGRect) -> Path {
        var p = Path()
        if horizontal {
            let y = rect.midY
            p.move(to: CGPoint(x: rect.minX, y: y))
            p.addLine(to: CGPoint(x: rect.maxX, y: y))
            // end ticks
            p.move(to: CGPoint(x: rect.minX, y: y - headSize)); p.addLine(to: CGPoint(x: rect.minX, y: y + headSize))
            p.move(to: CGPoint(x: rect.maxX, y: y - headSize)); p.addLine(to: CGPoint(x: rect.maxX, y: y + headSize))
            // arrowheads
            p.move(to: CGPoint(x: rect.minX + headSize, y: y - headSize * 0.7))
            p.addLine(to: CGPoint(x: rect.minX, y: y)); p.addLine(to: CGPoint(x: rect.minX + headSize, y: y + headSize * 0.7))
            p.move(to: CGPoint(x: rect.maxX - headSize, y: y - headSize * 0.7))
            p.addLine(to: CGPoint(x: rect.maxX, y: y)); p.addLine(to: CGPoint(x: rect.maxX - headSize, y: y + headSize * 0.7))
        } else {
            let x = rect.midX
            p.move(to: CGPoint(x: x, y: rect.minY))
            p.addLine(to: CGPoint(x: x, y: rect.maxY))
            p.move(to: CGPoint(x: x - headSize, y: rect.minY)); p.addLine(to: CGPoint(x: x + headSize, y: rect.minY))
            p.move(to: CGPoint(x: x - headSize, y: rect.maxY)); p.addLine(to: CGPoint(x: x + headSize, y: rect.maxY))
            p.move(to: CGPoint(x: x - headSize * 0.7, y: rect.minY + headSize))
            p.addLine(to: CGPoint(x: x, y: rect.minY)); p.addLine(to: CGPoint(x: x + headSize * 0.7, y: rect.minY + headSize))
            p.move(to: CGPoint(x: x - headSize * 0.7, y: rect.maxY - headSize))
            p.addLine(to: CGPoint(x: x, y: rect.maxY)); p.addLine(to: CGPoint(x: x + headSize * 0.7, y: rect.maxY - headSize))
        }
        return p
    }
}

// MARK: - Sash opening symbol (architectural convention)

struct SashOpeningLines: Shape {
    var mode: SashMode
    var hinge: HingeSide

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        let tl = CGPoint(x: 0, y: 0), tr = CGPoint(x: w, y: 0)
        let bl = CGPoint(x: 0, y: h), br = CGPoint(x: w, y: h)
        let midL = CGPoint(x: 0, y: h / 2), midR = CGPoint(x: w, y: h / 2)
        let midB = CGPoint(x: w / 2, y: h)

        func chevronToHinge() {
            if hinge == .right {
                p.move(to: tl); p.addLine(to: midR); p.addLine(to: bl)
            } else {
                p.move(to: tr); p.addLine(to: midL); p.addLine(to: br)
            }
        }
        func tiltChevron() {     // bottom-hung: apex at bottom centre
            p.move(to: tl); p.addLine(to: midB); p.addLine(to: tr)
        }

        switch mode {
        case .fixed:
            break                // no opening lines
        case .casement:
            chevronToHinge()
        case .tiltOnly:
            tiltChevron()
        case .tiltTurn:
            chevronToHinge(); tiltChevron()
        }
        return p
    }
}

// MARK: - Sill + drip side profile (подоконник / отлив cross-section)

struct SillSlopeProfile: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        // wall section (left block)
        let wallX = w * 0.42
        p.addRect(CGRect(x: w * 0.30, y: 0, width: wallX - w * 0.30, height: h))
        // frame sitting on the wall
        p.addRect(CGRect(x: wallX, y: h * 0.10, width: w * 0.06, height: h * 0.5))
        // interior sill (extends inward / left, a flat ledge)
        p.move(to: CGPoint(x: w * 0.05, y: h * 0.60))
        p.addLine(to: CGPoint(x: wallX + w * 0.06, y: h * 0.60))
        p.addLine(to: CGPoint(x: wallX + w * 0.06, y: h * 0.66))
        p.addLine(to: CGPoint(x: w * 0.05, y: h * 0.66))
        p.closeSubpath()
        // exterior drip / отлив (extends outward / right, sloped down)
        p.move(to: CGPoint(x: wallX, y: h * 0.62))
        p.addLine(to: CGPoint(x: w * 0.95, y: h * 0.78))
        p.addLine(to: CGPoint(x: w * 0.95, y: h * 0.84))
        p.addLine(to: CGPoint(x: wallX, y: h * 0.68))
        p.closeSubpath()
        return p
    }
}
