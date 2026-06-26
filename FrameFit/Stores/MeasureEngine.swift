//
//  MeasureEngine.swift
//  FrameFit
//
//  The heart of the app: the "rule of three + mounting gaps". Pure static
//  functions, no state, everything in millimetres. Order size is DERIVED here
//  and never stored, so it can never go stale. iOS 14 safe.
//

import Foundation

struct OrderSize: Equatable {
    var width: Double = 0
    var height: Double = 0
    var widthSteps: [String] = []
    var heightSteps: [String] = []
    var isValid: Bool { width > 0 && height > 0 }
}

struct SkewResult: Equatable {
    var level: SkewLevel = .ok
    var widthSpread: Double = 0
    var heightSpread: Double = 0
    var diagonalDiff: Double = 0
    var worst: Double = 0
    var dominantAxis: String = "width points"
    var advice: String = ""
    var hasData: Bool = false
}

enum MeasureEngine {

    // MARK: - Measured dimensions (the min rule — fit the tightest point)

    static func nonZeroMin(_ vals: [Double]) -> Double {
        vals.filter { $0 > 0 }.min() ?? 0
    }

    static func measuredWidth(_ m: Measurement) -> Double { nonZeroMin(m.widths) }
    static func measuredHeight(_ m: Measurement) -> Double { nonZeroMin(m.heights) }

    // MARK: - Spreads & skew

    static func spread(_ vals: [Double]) -> Double {
        let nz = vals.filter { $0 > 0 }
        guard let mn = nz.min(), let mx = nz.max() else { return 0 }
        return mx - mn
    }

    static func skew(_ m: Measurement, settings: AppSettings) -> SkewResult {
        let ws = spread(m.widths)
        let hs = spread(m.heights)
        let dd = m.hasDiagonals ? abs(m.diagonal1 - m.diagonal2) : 0
        let worst = max(ws, max(hs, dd))

        let axis: String
        if m.hasDiagonals && dd >= ws && dd >= hs { axis = "diagonals" }
        else if ws >= hs { axis = "width points" }
        else { axis = "height points" }

        let level: SkewLevel
        if worst <= settings.skewAttention { level = .ok }
        else if worst <= settings.skewWarp { level = .attention }
        else { level = .warped }

        let mm = Int(worst.rounded())
        let advice: String
        switch level {
        case .ok:
            advice = "The opening is square (within \(Int(settings.skewAttention.rounded())) mm). Safe to order."
        case .attention:
            advice = "Minor skew of \(mm) mm by \(axis). Double-check the readings and allow for trims."
        case .warped:
            advice = "Warped opening — \(mm) mm by \(axis). Re-measure, set the frame to level on install and add extra gap / trims."
        }

        return SkewResult(level: level, widthSpread: ws, heightSpread: hs, diagonalDiff: dd,
                          worst: worst, dominantAxis: axis, advice: advice,
                          hasData: m.isComplete)
    }

    // MARK: - Order size formulas (both install types)

    /// Compute the product order size from clear measured width/height, the per
    /// side gaps and the install type. Steps are human-readable lines (in the
    /// chosen unit) so the UI can show the math transparently.
    static func orderSize(width W: Double, height H: Double,
                          gaps g: GapSet, install: InstallType, units: Units) -> OrderSize {
        guard W > 0 || H > 0 else { return OrderSize() }

        var ow: Double
        var oh: Double
        var wSteps: [String] = []
        var hSteps: [String] = []

        switch install {
        case .inOpening:
            ow = W - g.left - g.right
            oh = H - g.top - g.bottom
            wSteps = [
                "Min width  " + units.format(W),
                "− Left gap  " + units.format(g.left),
                "− Right gap  " + units.format(g.right)
            ]
            hSteps = [
                "Min height  " + units.format(H),
                "− Top gap  " + units.format(g.top),
                "− Bottom gap  " + units.format(g.bottom)
            ]
        case .inQuarter:
            ow = W + 2 * g.quarter - g.left - g.right
            oh = H + g.quarter - g.top - g.bottom
            wSteps = [
                "Min width  " + units.format(W),
                "+ Quarter ×2  " + units.format(2 * g.quarter),
                "− Left gap  " + units.format(g.left),
                "− Right gap  " + units.format(g.right)
            ]
            hSteps = [
                "Min height  " + units.format(H),
                "+ Quarter  " + units.format(g.quarter),
                "− Top gap  " + units.format(g.top),
                "− Bottom gap  " + units.format(g.bottom)
            ]
        }

        ow = max(0, ow.rounded())
        oh = max(0, oh.rounded())
        wSteps.append("= Order width  " + units.format(ow))
        hSteps.append("= Order height  " + units.format(oh))

        return OrderSize(width: W > 0 ? ow : 0, height: H > 0 ? oh : 0,
                         widthSteps: wSteps, heightSteps: hSteps)
    }

    /// Convenience that ties an Opening + Settings together.
    static func orderSize(for opening: Opening, settings: AppSettings) -> OrderSize {
        let W = measuredWidth(opening.measurement)
        let H = measuredHeight(opening.measurement)
        return orderSize(width: W, height: H,
                         gaps: settings.gaps(for: opening.material),
                         install: opening.installType,
                         units: settings.units)
    }
}
