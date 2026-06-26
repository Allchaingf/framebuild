//
//  Models.swift
//  FrameFit
//
//  The whole domain model: enums + Codable value structs + the AppData root
//  aggregate. Canonical storage for every length is MILLIMETRES (Double); the
//  Units setting only affects display + input formatting. iOS 14 safe.
//

import SwiftUI

// MARK: - Item / material / install enums

enum ItemType: String, Codable, CaseIterable, Identifiable {
    case window, doorInterior, doorEntrance, balcony
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .window: return "Window"
        case .doorInterior: return "Interior Door"
        case .doorEntrance: return "Entrance Door"
        case .balcony: return "Balcony Block"
        }
    }
    var icon: String {
        switch self {
        case .window: return "window.vertical.closed"
        case .doorInterior: return "door.left.hand.closed"
        case .doorEntrance: return "door.right.hand.closed"
        case .balcony: return "door.sliding.right.hand.closed"
        }
    }
    /// Doors sit on a threshold → no bottom mounting gap by default.
    var requiresThreshold: Bool { self == .doorInterior || self == .doorEntrance }
}

enum Material: String, Codable, CaseIterable, Identifiable {
    case pvc, aluminium, wood
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .pvc: return "PVC"
        case .aluminium: return "Aluminium"
        case .wood: return "Wood"
        }
    }
    var icon: String {
        switch self {
        case .pvc: return "square.grid.3x3.square"
        case .aluminium: return "rectangle.split.3x1"
        case .wood: return "tree"
        }
    }
    /// Realistic default mounting gaps (mm per side). Aluminium expands most,
    /// wood least. Editable later in Settings.
    func defaultGaps() -> GapSet {
        switch self {
        case .pvc:       return GapSet(left: 15, right: 15, top: 15, bottom: 15, quarter: 20)
        case .aluminium: return GapSet(left: 20, right: 20, top: 20, bottom: 20, quarter: 20)
        case .wood:      return GapSet(left: 10, right: 10, top: 10, bottom: 10, quarter: 20)
        }
    }
}

enum InstallType: String, Codable, CaseIterable, Identifiable {
    case inOpening, inQuarter
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .inOpening: return "In-opening"
        case .inQuarter: return "In-quarter"
        }
    }
    var formulaNote: String {
        switch self {
        case .inOpening: return "Frame sits inside the opening — subtract the gap on every side."
        case .inQuarter: return "Frame overlaps the quarter rebate — add the overlap on jambs & head, then subtract gaps."
        }
    }
}

enum Units: String, Codable, CaseIterable, Identifiable {
    case mm, cm
    var id: String { rawValue }

    var short: String { rawValue }
    var displayName: String { self == .mm ? "Millimetres" : "Centimetres" }
    var factorFromMM: Double { self == .mm ? 1.0 : 0.1 }
    var decimals: Int { self == .mm ? 0 : 1 }

    /// Format a millimetre value for display in the chosen unit, with suffix.
    /// Grouping is disabled so a raw value like 1460 mm never reads as "1.460".
    func format(_ mm: Double) -> String {
        Formatters.decimal(mm * factorFromMM, digits: decimals, grouping: false) + " " + short
    }
    /// Format without the unit suffix (for compact tables).
    func value(_ mm: Double) -> String {
        Formatters.decimal(mm * factorFromMM, digits: decimals, grouping: false)
    }
}

// MARK: - Opening direction

enum HingeSide: String, Codable, CaseIterable, Identifiable {
    case left, right, none
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .left: return "Left"
        case .right: return "Right"
        case .none: return "—"
        }
    }
    var short: String {
        switch self {
        case .left: return "L"
        case .right: return "R"
        case .none: return "·"
        }
    }
}

enum SashMode: String, Codable, CaseIterable, Identifiable {
    case fixed, casement, tiltTurn, tiltOnly
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .fixed: return "Fixed"
        case .casement: return "Casement"
        case .tiltTurn: return "Tilt-turn"
        case .tiltOnly: return "Tilt"
        }
    }
    var short: String {
        switch self {
        case .fixed: return "Fixed"
        case .casement: return "Turn"
        case .tiltTurn: return "Tilt-turn"
        case .tiltOnly: return "Tilt"
        }
    }
    var icon: String {
        switch self {
        case .fixed: return "square"
        case .casement: return "arrow.right.to.line"
        case .tiltTurn: return "arrow.up.and.down.and.arrow.left.and.right"
        case .tiltOnly: return "arrow.up"
        }
    }
    var usesHinge: Bool { self == .casement || self == .tiltTurn }
}

// MARK: - Status & skew

enum OpeningStatus: String, Codable, CaseIterable, Identifiable {
    case notMeasured, measuring, readyToOrder, ordered, installed
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .notMeasured: return "Not measured"
        case .measuring: return "Measuring"
        case .readyToOrder: return "Ready to order"
        case .ordered: return "Ordered"
        case .installed: return "Installed"
        }
    }
    var icon: String {
        switch self {
        case .notMeasured: return "ruler"
        case .measuring: return "pencil.and.ruler"
        case .readyToOrder: return "checkmark.seal"
        case .ordered: return "shippingbox"
        case .installed: return "checkmark.circle.fill"
        }
    }
    var color: Color {
        switch self {
        case .notMeasured: return Theme.textDisabled
        case .measuring: return Theme.measuring
        case .readyToOrder: return Theme.success
        case .ordered: return Theme.wood
        case .installed: return Color.dynamic(light: 0x16A34A, dark: 0x35D399)
        }
    }
    var order: Int {
        switch self {
        case .notMeasured: return 0
        case .measuring: return 1
        case .readyToOrder: return 2
        case .ordered: return 3
        case .installed: return 4
        }
    }
}

enum SkewLevel: String, Codable {
    case ok, attention, warped
    var displayName: String {
        switch self {
        case .ok: return "Square"
        case .attention: return "Attention"
        case .warped: return "Warped"
        }
    }
    var color: Color {
        switch self {
        case .ok: return Theme.success
        case .attention: return Theme.warning
        case .warped: return Theme.danger
        }
    }
    var icon: String {
        switch self {
        case .ok: return "checkmark.seal.fill"
        case .attention: return "exclamationmark.triangle.fill"
        case .warped: return "xmark.octagon.fill"
        }
    }
}

enum GlassPackage: String, Codable, CaseIterable, Identifiable {
    case single, singleChamber, doubleChamber, tripleChamber
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .single: return "Single glass"
        case .singleChamber: return "Single-chamber unit"
        case .doubleChamber: return "Double-chamber unit"
        case .tripleChamber: return "Triple-chamber unit"
        }
    }
    var chambers: Int {
        switch self {
        case .single: return 0
        case .singleChamber: return 1
        case .doubleChamber: return 2
        case .tripleChamber: return 3
        }
    }
}

enum ReminderKind: String, Codable, CaseIterable, Identifiable {
    case recheckSkew, sendOrder, delivery, custom
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .recheckSkew: return "Recheck skew"
        case .sendOrder: return "Send order"
        case .delivery: return "Delivery"
        case .custom: return "Custom"
        }
    }
    var icon: String {
        switch self {
        case .recheckSkew: return "exclamationmark.triangle"
        case .sendOrder: return "paperplane"
        case .delivery: return "shippingbox"
        case .custom: return "bell"
        }
    }
    var defaultLeadDays: Int {
        switch self {
        case .recheckSkew: return 2
        case .sendOrder: return 1
        case .delivery: return 7
        case .custom: return 1
        }
    }
    var tint: Color {
        switch self {
        case .recheckSkew: return Theme.warning
        case .sendOrder: return Theme.accent
        case .delivery: return Theme.wood
        case .custom: return Theme.textSecondary
        }
    }
}

enum CurrencyCode: String, Codable, CaseIterable, Identifiable {
    case rub, usd, eur, byn, kzt
    var id: String { rawValue }
    var code: String { rawValue.uppercased() }
    var symbol: String {
        switch self {
        case .rub: return "₽"
        case .usd: return "$"
        case .eur: return "€"
        case .byn: return "Br"
        case .kzt: return "₸"
        }
    }
    var displayName: String {
        switch self {
        case .rub: return "Russian Ruble (₽)"
        case .usd: return "US Dollar ($)"
        case .eur: return "Euro (€)"
        case .byn: return "Belarusian Ruble (Br)"
        case .kzt: return "Kazakhstani Tenge (₸)"
        }
    }
}

// MARK: - Value structs

struct GapSet: Codable, Equatable {
    var left: Double = 15
    var right: Double = 15
    var top: Double = 15
    var bottom: Double = 15
    var quarter: Double = 20      // overlap onto the rebate (in-quarter installs)
}

struct GapPreset: Identifiable, Codable, Equatable {
    var id = UUID()
    var material: Material
    var gaps: GapSet
}

struct Measurement: Codable, Equatable {
    var widthTop: Double = 0
    var widthCenter: Double = 0
    var widthBottom: Double = 0
    var heightLeft: Double = 0
    var heightCenter: Double = 0
    var heightRight: Double = 0
    var diagonal1: Double = 0     // top-left → bottom-right
    var diagonal2: Double = 0     // top-right → bottom-left
    var measuredAt: Date? = nil

    var widths: [Double] { [widthTop, widthCenter, widthBottom] }
    var heights: [Double] { [heightLeft, heightCenter, heightRight] }

    var hasWidth: Bool { widths.contains { $0 > 0 } }
    var hasHeight: Bool { heights.contains { $0 > 0 } }
    var hasDiagonals: Bool { diagonal1 > 0 && diagonal2 > 0 }
    /// Considered "measured" once at least one width and one height are present.
    var isComplete: Bool { hasWidth && hasHeight }
    /// Fully detailed (all three of each + diagonals) — enables a confident order.
    var isThorough: Bool {
        widths.allSatisfy { $0 > 0 } && heights.allSatisfy { $0 > 0 } && hasDiagonals
    }
}

struct Sash: Identifiable, Codable, Equatable {
    var id = UUID()
    var index: Int = 0
    var mode: SashMode = .casement
    var hinge: HingeSide = .left
    var widthShare: Double = 1

    var summary: String {
        switch mode {
        case .fixed: return "Fixed"
        case .casement: return "\(hinge.displayName) casement"
        case .tiltTurn: return "\(hinge.displayName) tilt-turn"
        case .tiltOnly: return "Tilt"
        }
    }
}

struct GlazingSpec: Codable, Equatable {
    var glass: GlassPackage = .doubleChamber
    var profileSystem: String = ""
    var hardware: String = ""
    var colorInside: String = "White"
    var colorOutside: String = "White"
    var lowEmissivity: Bool = false
    var note: String = ""
}

struct SillSlope: Codable, Equatable {
    var hasSill: Bool = true
    var sillDepth: Double = 0     // вылет подоконника (mm)
    var sillLength: Double = 0    // mm
    var hasDrip: Bool = true      // отлив
    var dripDepth: Double = 0     // mm
    var dripLength: Double = 0    // mm
    var note: String = ""
}

struct PhotoAnnotation: Identifiable, Codable, Equatable {
    var id = UUID()
    var x: Double = 0.5           // normalised 0…1 on the image
    var y: Double = 0.5
    var text: String = ""
}

struct PhotoMarkup: Identifiable, Codable, Equatable {
    var id = UUID()
    var imageFileName: String? = nil
    var annotations: [PhotoAnnotation] = []
    var caption: String = ""
    var createdAt: Date = Date()
}

struct CostLine: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String = ""
    var amount: Double = 0
    var isInstall: Bool = false
}

struct Reminder: Identifiable, Codable, Equatable {
    var id = UUID()
    var openingID: UUID? = nil
    var kind: ReminderKind = .custom
    var title: String = ""
    var note: String = ""
    var dueDate: Date = Date()
    var isDone: Bool = false
    var notificationID: String = UUID().uuidString
    var createdAt: Date = Date()
}

struct Opening: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String = ""
    var room: String = "Unassigned"
    var item: ItemType = .window
    var material: Material = .pvc
    var installType: InstallType = .inOpening

    var measurement: Measurement = Measurement()
    var sashes: [Sash] = [Sash(index: 0)]
    var glazing: GlazingSpec = GlazingSpec()
    var sillSlope: SillSlope = SillSlope()
    var photos: [PhotoMarkup] = []
    var costLines: [CostLine] = []
    var unitPrice: Double = 0

    var status: OpeningStatus = .notMeasured
    var supplierNote: String = ""

    var createdAt: Date = Date()
    var measuredAt: Date? = nil
    var orderedAt: Date? = nil
    var installedAt: Date? = nil

    // NOTE: the order size is never stored — it is always derived from
    // measurement + gaps + installType (see MeasureEngine) so it can't go stale.
}

// MARK: - Settings & root aggregate

struct AppSettings: Codable, Equatable {
    var units: Units = .mm
    var defaultItem: ItemType = .window
    var defaultMaterial: Material = .pvc
    var defaultInstall: InstallType = .inOpening
    var currency: CurrencyCode = .rub
    var supplierName: String = ""
    var measurerName: String = ""
    var skewAttention: Double = 10    // mm threshold: ok ≤ this
    var skewWarp: Double = 20         // mm threshold: warped > this
    var gapPresets: [GapPreset] = Material.allCases.map { GapPreset(material: $0, gaps: $0.defaultGaps()) }

    func gaps(for m: Material) -> GapSet {
        gapPresets.first { $0.material == m }?.gaps ?? m.defaultGaps()
    }
}

struct AppData: Codable {
    var schemaVersion: Int = 1
    var settings: AppSettings = AppSettings()
    var openings: [Opening] = []
    var reminders: [Reminder] = []
}
