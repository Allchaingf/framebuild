//
//  PDFRenderer.swift
//  FrameFit
//
//  Builds real PDFs (Order Sheet & Measurement Report) via UIGraphicsPDFRenderer
//  + NSAttributedString drawing. No Swift AttributedString (iOS 15+). The result
//  URL is shared through a UIActivityViewController. iOS 14 safe.
//

import UIKit

enum PDFRenderer {

    private static let pageW: CGFloat = 595
    private static let pageH: CGFloat = 842
    private static let margin: CGFloat = 40

    private static var titleAttr: [NSAttributedString.Key: Any] {
        [.font: UIFont.boldSystemFont(ofSize: 24), .foregroundColor: UIColor(hex: 0xC2842E)]
    }
    private static var sectionAttr: [NSAttributedString.Key: Any] {
        [.font: UIFont.boldSystemFont(ofSize: 15), .foregroundColor: UIColor(hex: 0x2563EB)]
    }
    private static var bodyAttr: [NSAttributedString.Key: Any] {
        [.font: UIFont.systemFont(ofSize: 12), .foregroundColor: UIColor(hex: 0x2A2418)]
    }
    private static var metaAttr: [NSAttributedString.Key: Any] {
        [.font: UIFont.systemFont(ofSize: 11), .foregroundColor: UIColor(hex: 0x8A7B5E)]
    }

    private static func money(_ v: Double, _ s: AppSettings) -> String {
        Formatters.currency(v, code: s.currency.code, symbol: s.currency.symbol)
    }

    private static func sashSummary(_ o: Opening) -> String {
        guard !o.sashes.isEmpty else { return "—" }
        return o.sashes.sorted { $0.index < $1.index }
            .map { $0.summary }
            .joined(separator: " · ")
    }

    // MARK: - Order Sheet

    static func orderSheet(openings: [Opening], settings: AppSettings) -> URL? {
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageW, height: pageH))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("FrameFit-OrderSheet.pdf")
        let u = settings.units

        do {
            try renderer.writePDF(to: url) { ctx in
                var y: CGFloat = margin
                ctx.beginPage()

                func ensure(_ h: CGFloat) { if y + h > pageH - margin { ctx.beginPage(); y = margin } }
                func draw(_ text: String, _ attr: [NSAttributedString.Key: Any], _ h: CGFloat) {
                    ensure(h)
                    (text as NSString).draw(in: CGRect(x: margin, y: y, width: pageW - margin * 2, height: h),
                                            withAttributes: attr)
                    y += h
                }
                func rule() {
                    ensure(10)
                    ctx.cgContext.setStrokeColor(UIColor(hex: 0xE7DCC9).cgColor)
                    ctx.cgContext.move(to: CGPoint(x: margin, y: y))
                    ctx.cgContext.addLine(to: CGPoint(x: pageW - margin, y: y))
                    ctx.cgContext.strokePath()
                    y += 10
                }

                draw("Frame Fit — Order Sheet", titleAttr, 32)
                let supplier = settings.supplierName.isEmpty ? "—" : settings.supplierName
                let measurer = settings.measurerName.isEmpty ? "—" : settings.measurerName
                draw("Generated \(Formatters.date(Date()))   ·   Supplier: \(supplier)   ·   Measurer: \(measurer)", metaAttr, 16)
                draw("\(openings.count) opening(s) ready to order.", metaAttr, 16)
                rule()

                if openings.isEmpty {
                    draw("No openings are ready to order yet. Measure and mark them ready first.", bodyAttr, 18)
                }

                for o in openings {
                    let os = MeasureEngine.orderSize(for: o, settings: settings)
                    draw("\(o.name)  —  \(o.room)", sectionAttr, 22)
                    draw("• \(o.item.displayName) · \(o.material.displayName) · \(o.installType.displayName)", bodyAttr, 17)
                    let sizeText = os.isValid ? "\(u.value(os.width)) × \(u.value(os.height)) \(u.short)" : "not measured"
                    draw("• Order size: \(sizeText)", bodyAttr, 17)
                    draw("• Opening: \(sashSummary(o))", bodyAttr, 17)
                    let g = o.glazing
                    draw("• Glazing: \(g.glass.displayName), \(g.profileSystem.isEmpty ? "profile —" : g.profileSystem), \(g.hardware.isEmpty ? "hardware —" : g.hardware)", bodyAttr, 17)
                    draw("• Colour: \(g.colorInside) / \(g.colorOutside)\(g.lowEmissivity ? " · low-E" : "")", bodyAttr, 17)
                    if o.sillSlope.hasSill || o.sillSlope.hasDrip {
                        let sill = o.sillSlope.hasSill ? "sill \(u.value(o.sillSlope.sillLength))×\(u.value(o.sillSlope.sillDepth))" : "no sill"
                        let drip = o.sillSlope.hasDrip ? "drip \(u.value(o.sillSlope.dripLength))×\(u.value(o.sillSlope.dripDepth))" : "no drip"
                        draw("• Sill/Drip (\(u.short)): \(sill) · \(drip)", bodyAttr, 17)
                    }
                    if !o.supplierNote.isEmpty { draw("• Note: \(o.supplierNote)", bodyAttr, 17) }
                    y += 6
                    rule()
                }

                draw("Created with Frame Fit — measure thrice, order once.", metaAttr, 16)
            }
            return url
        } catch { return nil }
    }

    // MARK: - Measurement Report

    static func report(openings: [Opening], settings: AppSettings) -> URL? {
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageW, height: pageH))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("FrameFit-Report.pdf")
        let u = settings.units

        // group by room (first-seen order)
        var roomOrder: [String] = []
        for o in openings where !roomOrder.contains(o.room) { roomOrder.append(o.room) }

        do {
            try renderer.writePDF(to: url) { ctx in
                var y: CGFloat = margin
                ctx.beginPage()

                func ensure(_ h: CGFloat) { if y + h > pageH - margin { ctx.beginPage(); y = margin } }
                func draw(_ text: String, _ attr: [NSAttributedString.Key: Any], _ h: CGFloat) {
                    ensure(h)
                    (text as NSString).draw(in: CGRect(x: margin, y: y, width: pageW - margin * 2, height: h),
                                            withAttributes: attr)
                    y += h
                }
                func rule() {
                    ensure(10)
                    ctx.cgContext.setStrokeColor(UIColor(hex: 0xE7DCC9).cgColor)
                    ctx.cgContext.move(to: CGPoint(x: margin, y: y))
                    ctx.cgContext.addLine(to: CGPoint(x: pageW - margin, y: y))
                    ctx.cgContext.strokePath()
                    y += 10
                }

                draw("Frame Fit — Measurement Report", titleAttr, 32)
                draw("Generated \(Formatters.date(Date()))   ·   \(openings.count) opening(s)", metaAttr, 16)
                rule()

                // status summary
                var counts: [OpeningStatus: Int] = [:]
                for s in OpeningStatus.allCases { counts[s] = openings.filter { $0.status == s }.count }
                draw("Summary", sectionAttr, 20)
                draw("Not measured: \(counts[.notMeasured] ?? 0) · Measuring: \(counts[.measuring] ?? 0) · Ready: \(counts[.readyToOrder] ?? 0) · Ordered: \(counts[.ordered] ?? 0) · Installed: \(counts[.installed] ?? 0)", bodyAttr, 18)
                y += 6
                rule()

                for room in roomOrder {
                    draw(room, sectionAttr, 22)
                    for o in openings where o.room == room {
                        let mW = MeasureEngine.measuredWidth(o.measurement)
                        let mH = MeasureEngine.measuredHeight(o.measurement)
                        let os = MeasureEngine.orderSize(for: o, settings: settings)
                        let skew = MeasureEngine.skew(o.measurement, settings: settings)
                        let measured = (mW > 0 && mH > 0) ? "\(u.value(mW)) × \(u.value(mH)) \(u.short)" : "—"
                        let order = os.isValid ? "\(u.value(os.width)) × \(u.value(os.height)) \(u.short)" : "—"
                        draw("\(o.name)  [\(o.status.displayName)]", bodyAttr, 18)
                        draw("    Clear: \(measured)   Order: \(order)   Skew: \(skew.hasData ? skew.level.displayName : "—")", bodyAttr, 16)
                        draw("    \(o.item.displayName) · \(o.material.displayName) · \(o.installType.displayName) · \(sashSummary(o))", bodyAttr, 16)
                        draw("    Glazing: \(o.glazing.glass.displayName) \(o.glazing.profileSystem)", bodyAttr, 16)
                    }
                    y += 6
                    rule()
                }

                draw("Created with Frame Fit — offline measuring assistant.", metaAttr, 16)
            }
            return url
        } catch { return nil }
    }
}
