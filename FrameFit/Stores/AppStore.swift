//
//  AppStore.swift
//  FrameFit
//
//  The single source of truth (@EnvironmentObject). Holds AppData, exposes
//  uniform CRUD, status transitions, the derived order-size / skew / cost
//  calculations and the backup helpers. iOS 14 safe.
//

import SwiftUI

final class AppStore: ObservableObject {
    @Published private(set) var data: AppData

    private let persistence = PersistenceManager.shared
    private let photos = PhotoStore.shared
    private let notifications = NotificationManager.shared

    init() {
        self.data = persistence.load()
    }

    // MARK: - Generic CRUD

    private func upsert<T: Identifiable>(_ item: T, _ keyPath: WritableKeyPath<AppData, [T]>) where T.ID == UUID {
        if let i = data[keyPath: keyPath].firstIndex(where: { $0.id == item.id }) {
            data[keyPath: keyPath][i] = item
        } else {
            data[keyPath: keyPath].append(item)
        }
        save()
    }

    private func remove<T: Identifiable>(_ item: T, _ keyPath: WritableKeyPath<AppData, [T]>) where T.ID == UUID {
        data[keyPath: keyPath].removeAll { $0.id == item.id }
        save()
    }

    // MARK: - Settings

    var settings: AppSettings { data.settings }
    func updateSettings(_ s: AppSettings) {
        data.settings = s
        save()
        objectWillChange.send()
    }
    var units: Units { data.settings.units }
    var currency: CurrencyCode { data.settings.currency }
    func money(_ value: Double) -> String {
        Formatters.currency(value, code: currency.code, symbol: currency.symbol)
    }

    // MARK: - Openings

    var openings: [Opening] { data.openings }

    func addOpening(_ o: Opening) { upsert(o, \.openings) }
    func updateOpening(_ o: Opening) { upsert(o, \.openings) }

    func deleteOpening(_ o: Opening) {
        // cascade: cancel + drop linked reminders, delete photo blobs
        let ids = data.reminders.filter { $0.openingID == o.id }.map { $0.notificationID }
        notifications.cancelMany(ids: ids)
        data.reminders.removeAll { $0.openingID == o.id }
        for p in o.photos { photos.delete(named: p.imageFileName) }
        remove(o, \.openings)
    }

    func opening(_ id: UUID) -> Opening? { data.openings.first { $0.id == id } }

    /// Saves a measurement and auto-advances the status from "not measured".
    func saveMeasurement(_ measurement: Measurement, for opening: Opening) {
        var o = opening
        var m = measurement
        if m.isComplete && m.measuredAt == nil { m.measuredAt = Date() }
        o.measurement = m
        if m.isComplete {
            if o.status == .notMeasured { o.status = .measuring }
            if o.measuredAt == nil { o.measuredAt = Date() }
        }
        updateOpening(o)
    }

    func setStatus(_ status: OpeningStatus, for opening: Opening) {
        var o = opening
        o.status = status
        switch status {
        case .measuring:    if o.measuredAt == nil { o.measuredAt = Date() }
        case .readyToOrder: if o.measuredAt == nil { o.measuredAt = Date() }
        case .ordered:      o.orderedAt = Date()
        case .installed:    o.installedAt = Date(); if o.orderedAt == nil { o.orderedAt = Date() }
        case .notMeasured:  break
        }
        updateOpening(o)
    }

    // MARK: - Grouping & lookups

    /// Distinct room names preserving first-seen order.
    var rooms: [String] {
        var seen = Set<String>(); var result: [String] = []
        for o in data.openings where !seen.contains(o.room) {
            seen.insert(o.room); result.append(o.room)
        }
        return result
    }
    func openings(inRoom room: String) -> [Opening] {
        data.openings.filter { $0.room == room }
    }

    // MARK: - Derived measurement results

    func orderSize(_ o: Opening) -> OrderSize { MeasureEngine.orderSize(for: o, settings: data.settings) }
    func skew(_ o: Opening) -> SkewResult { MeasureEngine.skew(o.measurement, settings: data.settings) }
    func orderSizeText(_ o: Opening) -> String {
        let s = orderSize(o)
        guard s.isValid else { return "—" }
        return "\(units.value(s.width)) × \(units.value(s.height)) \(units.short)"
    }

    var readyOpenings: [Opening] {
        data.openings.filter { $0.status == .readyToOrder || $0.status == .ordered }
    }
    var readyToOrderCount: Int { data.openings.filter { $0.status == .readyToOrder }.count }
    var measuredCount: Int { data.openings.filter { $0.measurement.isComplete }.count }

    // MARK: - Cost

    func productCost(_ o: Opening) -> Double { o.unitPrice }
    func installCost(_ o: Opening) -> Double { o.costLines.filter { $0.isInstall }.reduce(0) { $0 + $1.amount } }
    func extrasCost(_ o: Opening) -> Double { o.costLines.filter { !$0.isInstall }.reduce(0) { $0 + $1.amount } }
    func totalCost(_ o: Opening) -> Double { o.unitPrice + o.costLines.reduce(0) { $0 + $1.amount } }

    var totalProducts: Double { data.openings.reduce(0) { $0 + productCost($1) } }
    var totalInstall: Double { data.openings.reduce(0) { $0 + installCost($1) } }
    var totalExtras: Double { data.openings.reduce(0) { $0 + extrasCost($1) } }
    var grandTotal: Double { totalProducts + totalInstall + totalExtras }

    // MARK: - Reminders

    var reminders: [Reminder] { data.reminders.sorted { $0.dueDate < $1.dueDate } }

    func saveReminder(_ r: Reminder) {
        upsert(r, \.reminders)
        notifications.schedule(r)
    }
    func deleteReminder(_ r: Reminder) {
        notifications.cancel(id: r.notificationID)
        remove(r, \.reminders)
    }
    func toggleReminderDone(_ r: Reminder) {
        var copy = r; copy.isDone.toggle()
        if copy.isDone { notifications.cancel(id: copy.notificationID) }
        else { notifications.schedule(copy) }
        upsert(copy, \.reminders)
    }
    func rescheduleAllReminders() {
        for r in data.reminders { notifications.schedule(r) }
    }

    var dueReminderCount: Int {
        let tomorrow = Calendar.current.startOfDay(for: Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date())
        return data.reminders.filter { !$0.isDone && $0.dueDate < tomorrow }.count
    }

    // MARK: - History feed (measured / ordered / installed events)

    struct HistoryEvent: Identifiable {
        let id = UUID()
        let date: Date
        let title: String
        let status: OpeningStatus
        let openingName: String
    }
    var historyEvents: [HistoryEvent] {
        var events: [HistoryEvent] = []
        for o in data.openings {
            if let d = o.measuredAt {
                events.append(HistoryEvent(date: d, title: "Measured", status: .measuring, openingName: o.name))
            }
            if let d = o.orderedAt {
                events.append(HistoryEvent(date: d, title: "Ordered", status: .ordered, openingName: o.name))
            }
            if let d = o.installedAt {
                events.append(HistoryEvent(date: d, title: "Installed", status: .installed, openingName: o.name))
            }
        }
        return events.sorted { $0.date > $1.date }
    }

    // MARK: - Backup / lifecycle

    private func save() { persistence.save(data) }
    func flush() { persistence.flush(data) }

    func exportBackup() -> URL? {
        guard let blob = persistence.exportData(data) else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("FrameFit-Backup.json")
        do { try blob.write(to: url, options: [.atomic]); return url } catch { return nil }
    }

    @discardableResult
    func importBackup(from blob: Data) -> Bool {
        guard let imported = persistence.importData(blob) else { return false }
        data = imported
        persistence.saveNow(data)
        rescheduleAllReminders()
        objectWillChange.send()
        return true
    }

    func resetToSampleData() {
        notifications.cancelAll()
        photos.clearAll()
        data = SampleData.make()
        persistence.saveNow(data)
        rescheduleAllReminders()
        objectWillChange.send()
    }

    func wipeAll() {
        notifications.cancelAll()
        photos.clearAll()
        data = AppData()
        persistence.saveNow(data)
        objectWillChange.send()
    }
}
