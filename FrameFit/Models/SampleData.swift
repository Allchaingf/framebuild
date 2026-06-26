//
//  SampleData.swift
//  FrameFit
//
//  First-launch seed so every screen opens populated and the unique
//  "rule of three" features are visible immediately (incl. a warped opening,
//  a ready-to-order one and an ordered one). iOS 14 safe.
//

import Foundation

enum SampleData {

    private static func daysFromNow(_ n: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: n, to: Date()) ?? Date()
    }

    static func make() -> AppData {
        var data = AppData()
        data.settings = AppSettings()
        data.settings.supplierName = "WinPro Supplier"
        data.settings.measurerName = "Field Team"

        var openings: [Opening] = []

        // 1) Kitchen — main window: square, fully measured, ready to order
        var kWin = Opening()
        kWin.name = "Kitchen window"
        kWin.room = "Kitchen"
        kWin.item = .window
        kWin.material = .pvc
        kWin.installType = .inQuarter
        kWin.measurement = Measurement(widthTop: 1452, widthCenter: 1450, widthBottom: 1451,
                                       heightLeft: 1418, heightCenter: 1420, heightRight: 1419,
                                       diagonal1: 2030, diagonal2: 2034, measuredAt: daysFromNow(-3))
        kWin.sashes = [Sash(index: 0, mode: .fixed, hinge: .none, widthShare: 1),
                       Sash(index: 1, mode: .tiltTurn, hinge: .right, widthShare: 1)]
        kWin.glazing = GlazingSpec(glass: .doubleChamber, profileSystem: "Rehau Blitz 60",
                                   hardware: "Roto NT", colorInside: "White", colorOutside: "White",
                                   lowEmissivity: true, note: "")
        kWin.sillSlope = SillSlope(hasSill: true, sillDepth: 300, sillLength: 1500,
                                   hasDrip: true, dripDepth: 150, dripLength: 1500, note: "")
        kWin.unitPrice = 18500
        kWin.costLines = [CostLine(title: "Install", amount: 3500, isInstall: true),
                          CostLine(title: "Sill + drip", amount: 2200, isInstall: false)]
        kWin.status = .readyToOrder
        kWin.measuredAt = daysFromNow(-3)
        kWin.supplierNote = "Energy-saving unit."
        openings.append(kWin)

        // 2) Kitchen — balcony block, measuring in progress (partial)
        var kBalc = Opening()
        kBalc.name = "Kitchen balcony block"
        kBalc.room = "Kitchen"
        kBalc.item = .balcony
        kBalc.material = .pvc
        kBalc.installType = .inOpening
        kBalc.measurement = Measurement(widthTop: 2100, widthCenter: 2098, widthBottom: 0,
                                        heightLeft: 2150, heightCenter: 0, heightRight: 0,
                                        diagonal1: 0, diagonal2: 0, measuredAt: daysFromNow(-1))
        kBalc.sashes = [Sash(index: 0, mode: .fixed, hinge: .none, widthShare: 2),
                        Sash(index: 1, mode: .tiltTurn, hinge: .left, widthShare: 1)]
        kBalc.glazing = GlazingSpec(glass: .doubleChamber, profileSystem: "Rehau Blitz 60", hardware: "Roto NT")
        kBalc.unitPrice = 26000
        kBalc.status = .measuring
        kBalc.measuredAt = daysFromNow(-1)
        openings.append(kBalc)

        // 3) Living room — large window, WARPED opening (big diagonal diff)
        var lWin = Opening()
        lWin.name = "Living room window"
        lWin.room = "Living room"
        lWin.item = .window
        lWin.material = .aluminium
        lWin.installType = .inQuarter
        lWin.measurement = Measurement(widthTop: 1805, widthCenter: 1798, widthBottom: 1810,
                                       heightLeft: 1502, heightCenter: 1495, heightRight: 1500,
                                       diagonal1: 2342, diagonal2: 2376, measuredAt: daysFromNow(-2))
        lWin.sashes = [Sash(index: 0, mode: .casement, hinge: .left, widthShare: 1),
                       Sash(index: 1, mode: .fixed, hinge: .none, widthShare: 1),
                       Sash(index: 2, mode: .tiltTurn, hinge: .right, widthShare: 1)]
        lWin.glazing = GlazingSpec(glass: .tripleChamber, profileSystem: "Provedal",
                                   hardware: "MACO", colorInside: "Anthracite", colorOutside: "Anthracite")
        lWin.unitPrice = 31000
        lWin.status = .measuring
        lWin.measuredAt = daysFromNow(-2)
        lWin.supplierNote = "Opening is racked — verify on site."
        openings.append(lWin)

        // 4) Living room — second window, already ordered
        var lWin2 = Opening()
        lWin2.name = "Living room side window"
        lWin2.room = "Living room"
        lWin2.item = .window
        lWin2.material = .pvc
        lWin2.installType = .inOpening
        lWin2.measurement = Measurement(widthTop: 900, widthCenter: 899, widthBottom: 901,
                                        heightLeft: 1400, heightCenter: 1399, heightRight: 1401,
                                        diagonal1: 1664, diagonal2: 1666, measuredAt: daysFromNow(-6))
        lWin2.sashes = [Sash(index: 0, mode: .tiltTurn, hinge: .left, widthShare: 1)]
        lWin2.glazing = GlazingSpec(glass: .doubleChamber, profileSystem: "KBE 70", hardware: "Siegenia")
        lWin2.unitPrice = 12500
        lWin2.costLines = [CostLine(title: "Install", amount: 2500, isInstall: true)]
        lWin2.status = .ordered
        lWin2.measuredAt = daysFromNow(-6)
        lWin2.orderedAt = daysFromNow(-2)
        openings.append(lWin2)

        // 5) Bedroom — window, installed (history)
        var bWin = Opening()
        bWin.name = "Bedroom window"
        bWin.room = "Bedroom"
        bWin.item = .window
        bWin.material = .wood
        bWin.installType = .inOpening
        bWin.measurement = Measurement(widthTop: 1200, widthCenter: 1200, widthBottom: 1199,
                                       heightLeft: 1500, heightCenter: 1500, heightRight: 1501,
                                       diagonal1: 1922, diagonal2: 1924, measuredAt: daysFromNow(-20))
        bWin.sashes = [Sash(index: 0, mode: .casement, hinge: .left, widthShare: 1),
                       Sash(index: 1, mode: .casement, hinge: .right, widthShare: 1)]
        bWin.glazing = GlazingSpec(glass: .doubleChamber, profileSystem: "Oak frame", hardware: "Maco",
                                   colorInside: "Natural oak", colorOutside: "Natural oak")
        bWin.unitPrice = 41000
        bWin.costLines = [CostLine(title: "Install", amount: 4000, isInstall: true)]
        bWin.status = .installed
        bWin.measuredAt = daysFromNow(-20)
        bWin.orderedAt = daysFromNow(-14)
        bWin.installedAt = daysFromNow(-3)
        openings.append(bWin)

        // 6) Hallway — entrance door, not measured yet
        var door = Opening()
        door.name = "Entrance door"
        door.room = "Hallway"
        door.item = .doorEntrance
        door.material = .aluminium
        door.installType = .inOpening
        door.sashes = [Sash(index: 0, mode: .casement, hinge: .right, widthShare: 1)]
        door.unitPrice = 0
        door.status = .notMeasured
        openings.append(door)

        data.openings = openings

        // Reminders
        data.reminders = [
            Reminder(openingID: lWin.id, kind: .recheckSkew,
                     title: "Recheck skew — Living room window",
                     note: "Diagonals differ by 34 mm. Verify before ordering.",
                     dueDate: daysFromNow(1), isDone: false,
                     notificationID: UUID().uuidString),
            Reminder(openingID: kWin.id, kind: .sendOrder,
                     title: "Send order — Kitchen window",
                     note: "Ready to order. Forward to WinPro.",
                     dueDate: daysFromNow(0), isDone: false,
                     notificationID: UUID().uuidString),
            Reminder(openingID: lWin2.id, kind: .delivery,
                     title: "Delivery — Living room side window",
                     note: "Expected delivery from supplier.",
                     dueDate: daysFromNow(5), isDone: false,
                     notificationID: UUID().uuidString)
        ]

        return data
    }
}
