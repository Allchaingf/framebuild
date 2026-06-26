//
//  RemindersView.swift  (Screen 13 — Reminders)
//  FrameFit
//
//  Create / complete / delete reminders (recheck skew, send order, delivery).
//  Schedules REAL local notifications via UNUserNotificationCenter and cancels
//  them on delete / complete. iOS 14 safe.
//

import SwiftUI

struct RemindersView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var notifications: NotificationManager
    @State private var showAdd = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                if !notifications.isAuthorized {
                    CardView {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Image(systemName: "bell.slash.fill").foregroundColor(Theme.warning)
                                Text("Notifications are off").font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                            }
                            Text("Enable notifications so reminders actually alert you on time.")
                                .font(Theme.caption()).foregroundColor(Theme.textSecondary)
                            ActionButton(title: "Enable Notifications", systemImage: "bell.badge.fill", kind: .wood) {
                                notifications.requestAuthorization { granted in
                                    if granted { store.rescheduleAllReminders() }
                                }
                            }
                        }
                    }
                }

                HStack(spacing: 12) {
                    ActionButton(title: "Add Reminder", systemImage: "plus") { showAdd = true }
                    ActionButton(title: "Test", systemImage: "bell.and.waveform", kind: .secondary) {
                        notifications.requestAuthorization { granted in
                            if granted { notifications.sendTest(body: "This is how Frame Fit reminders look.") }
                        }
                    }
                }

                if store.reminders.isEmpty {
                    CardView {
                        EmptyStateView(systemImage: "bell",
                                       title: "No reminders",
                                       message: "Add a reminder to recheck a skewed opening, send an order or track a delivery.")
                    }
                } else {
                    ForEach(store.reminders) { r in reminderCard(r) }
                }
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)
        }
        .draftingScreen(showFrame: false)
        .navigationBarTitle("Reminders", displayMode: .inline)
        .navigationBarItems(trailing: Button(action: { showAdd = true }) {
            Image(systemName: "plus.circle.fill").font(.system(size: 18, weight: .semibold)).foregroundColor(Theme.accent)
        })
        .sheet(isPresented: $showAdd) { AddReminderView().environmentObject(store).environmentObject(notifications) }
        .onAppear { notifications.refreshStatus() }
    }

    private func reminderCard(_ r: Reminder) -> some View {
        let overdue = !r.isDone && r.dueDate < Date()
        return CardView {
            HStack(spacing: 12) {
                Button(action: { store.toggleReminderDone(r) }) {
                    Image(systemName: r.isDone ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 22)).foregroundColor(r.isDone ? Theme.success : Theme.textDisabled)
                }.buttonStyle(PlainButtonStyle())

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Image(systemName: r.kind.icon).font(.system(size: 12)).foregroundColor(r.kind.tint)
                        Text(r.title).font(Theme.heading(14))
                            .foregroundColor(r.isDone ? Theme.textDisabled : Theme.textPrimary)
                            .strikethrough(r.isDone)
                    }
                    if !r.note.isEmpty {
                        Text(r.note).font(Theme.caption(11)).foregroundColor(Theme.textSecondary).lineLimit(2)
                    }
                    HStack(spacing: 6) {
                        Image(systemName: "calendar").font(.system(size: 10)).foregroundColor(overdue ? Theme.danger : Theme.textSecondary)
                        Text("\(Formatters.dateTime(r.dueDate)) · \(Formatters.relativeDays(to: r.dueDate))")
                            .font(Theme.caption(11)).foregroundColor(overdue ? Theme.danger : Theme.textSecondary)
                    }
                }
                Spacer()
                Button(action: { store.deleteReminder(r) }) {
                    Image(systemName: "trash").foregroundColor(Theme.danger)
                }.buttonStyle(PlainButtonStyle())
            }
        }
    }
}

// MARK: - Add reminder

struct AddReminderView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var notifications: NotificationManager
    @Environment(\.presentationMode) var presentationMode

    @State private var title = ""
    @State private var note = ""
    @State private var kind: ReminderKind = .recheckSkew
    @State private var openingID: UUID? = nil
    @State private var due = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    CardView {
                        VStack(alignment: .leading, spacing: Theme.Space.m) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("TYPE").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                                Picker("", selection: $kind) {
                                    ForEach(ReminderKind.allCases) { Text($0.displayName).tag($0) }
                                }
                                .pickerStyle(MenuPickerStyle()).accentColor(Theme.accent)
                                .frame(maxWidth: .infinity, alignment: .leading).padding(10)
                                .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.stroke, lineWidth: 1))
                            }
                            LabeledField(label: "Title", text: $title, placeholder: "e.g. Recheck living room window")
                            LabeledField(label: "Note", text: $note, placeholder: "Optional")

                            VStack(alignment: .leading, spacing: 6) {
                                Text("LINK TO OPENING").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                                Picker("", selection: $openingID) {
                                    Text("None").tag(UUID?.none)
                                    ForEach(store.openings) { Text($0.name).tag(Optional($0.id)) }
                                }
                                .pickerStyle(MenuPickerStyle()).accentColor(Theme.accent)
                                .frame(maxWidth: .infinity, alignment: .leading).padding(10)
                                .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.stroke, lineWidth: 1))
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("DUE").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                                DatePicker("", selection: $due, displayedComponents: [.date, .hourAndMinute])
                                    .labelsHidden().accentColor(Theme.accent)
                            }
                        }
                    }

                    ActionButton(title: "Save Reminder", systemImage: "checkmark") { save() }
                }
                .padding(Theme.Space.m)
            }
            .draftingScreen(showFrame: false)
            .navigationBarTitle("New Reminder", displayMode: .inline)
            .navigationBarItems(trailing: Button("Cancel") { presentationMode.wrappedValue.dismiss() }.foregroundColor(Theme.textSecondary))
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            if title.isEmpty { title = kind.displayName }
        }
    }

    private func save() {
        let finalTitle = title.trimmingCharacters(in: .whitespaces).isEmpty ? kind.displayName : title
        let r = Reminder(openingID: openingID, kind: kind, title: finalTitle, note: note,
                         dueDate: due, isDone: false, notificationID: UUID().uuidString)
        notifications.requestAuthorization { _ in }
        store.saveReminder(r)
        UIApplication.shared.dismissKeyboard()
        presentationMode.wrappedValue.dismiss()
    }
}
