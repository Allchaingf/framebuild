//
//  NotificationManager.swift
//  FrameFit
//
//  Real local-notification scheduling for reminders (recheck skew / send order
//  / delivery). Uses UNUserNotificationCenter (iOS 10+, fully iOS 14 safe).
//  Each Reminder owns a notificationID so it can be cancelled on delete.
//  No remote push.
//

import UserNotifications

final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    @Published var isAuthorized = false

    init() { refreshStatus() }

    func refreshStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.isAuthorized = (settings.authorizationStatus == .authorized
                                     || settings.authorizationStatus == .provisional)
            }
        }
    }

    /// Requests permission. Completion is delivered on the main queue.
    func requestAuthorization(_ completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.isAuthorized = granted
                completion(granted)
            }
        }
    }

    /// Schedules (or reschedules) a single reminder for its due date. Past or
    /// completed reminders are not scheduled. Safe to call repeatedly.
    func schedule(_ reminder: Reminder) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [reminder.notificationID])

        guard !reminder.isDone, reminder.dueDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = "Frame Fit — \(reminder.kind.displayName)"
        content.body = reminder.title + (reminder.note.isEmpty ? "" : " · \(reminder.note)")
        content.sound = .default

        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute],
                                                    from: reminder.dueDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(identifier: reminder.notificationID, content: content, trigger: trigger)
        center.add(request, withCompletionHandler: nil)
    }

    func cancel(id: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }

    func cancelMany(ids: [String]) {
        guard !ids.isEmpty else { return }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
    }

    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    /// Fires a one-off confirmation so the user immediately sees it working.
    func sendTest(body: String) {
        let content = UNMutableNotificationContent()
        content.title = "Frame Fit"
        content.body = body
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }
}
