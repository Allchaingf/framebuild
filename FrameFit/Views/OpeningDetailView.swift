//
//  OpeningDetailView.swift
//  FrameFit
//
//  Hub for a single opening: live status + derived order size, status actions,
//  quick reminders, and links to the seven measure / spec sub-screens
//  (02–08). Edit details and delete (cascades reminders + photos). iOS 14 safe.
//

import SwiftUI

struct OpeningDetailView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) var presentationMode
    let openingID: UUID

    @State private var showEdit = false
    @State private var confirmDelete = false
    @State private var addedReminder = false

    private var opening: Opening? { store.opening(openingID) }

    var body: some View {
        Group {
            if let o = opening {
                content(o)
            } else {
                // opening was deleted — pop back
                Color.clear.onAppear { presentationMode.wrappedValue.dismiss() }
            }
        }
    }

    private func content(_ o: Opening) -> some View {
        let os = store.orderSize(o)
        let skew = store.skew(o)
        let u = store.units
        return ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                // summary
                CardView {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(o.name).font(Theme.title(20)).foregroundColor(Theme.textPrimary)
                                Text(o.room).font(Theme.caption()).foregroundColor(Theme.textSecondary)
                            }
                            Spacer()
                            TagChip(text: o.status.displayName, color: o.status.color, filled: true, systemImage: o.status.icon)
                        }
                        HStack(spacing: 8) {
                            chip(o.item.displayName, "rectangle")
                            chip(o.material.displayName, o.material.icon)
                            chip(o.installType.displayName, "square.righthalf.filled")
                        }
                        Divider().background(Theme.stroke)
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("ORDER SIZE (W × H)").font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
                                Text(os.isValid ? "\(u.value(os.width)) × \(u.value(os.height)) \(u.short)" : "— not measured —")
                                    .font(Theme.title(22)).foregroundColor(os.isValid ? Theme.accent : Theme.textDisabled)
                            }
                            Spacer()
                            if skew.hasData {
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text("SKEW").font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
                                    TagChip(text: skew.level.displayName, color: skew.level.color, filled: true, systemImage: skew.level.icon)
                                }
                            }
                        }
                    }
                }

                // status actions
                statusActions(o)

                // sub-screens
                SectionHeader(title: "Measure & Specify", systemImage: "ruler", tint: Theme.accent)
                NavRow(title: "Measure Opening", subtitle: "3 widths + 3 heights + diagonals",
                       systemImage: "pencil.and.ruler.fill", tint: Theme.accent) { MeasureOpeningView(openingID: o.id) }
                NavRow(title: "Skew Check", subtitle: skew.hasData ? skew.level.displayName : "Check rectangularity",
                       systemImage: "angle", tint: skew.hasData ? skew.level.color : Theme.warning) { SkewCheckView(openingID: o.id) }
                NavRow(title: "Order Size", subtitle: "Min sizes − gaps = order",
                       systemImage: "square.resize", tint: Theme.accent) { OrderSizeView(openingID: o.id) }
                NavRow(title: "Opening Direction", subtitle: sashSummary(o),
                       systemImage: "arrow.left.arrow.right", tint: Theme.wood) { OpeningDirectionView(openingID: o.id) }
                NavRow(title: "Glazing / Spec", subtitle: o.glazing.glass.displayName,
                       systemImage: "square.stack.3d.up.fill", tint: Theme.measuring) { GlazingSpecView(openingID: o.id) }
                NavRow(title: "Sill & Slope", subtitle: "Sill / drip overhang & length",
                       systemImage: "rectangle.bottomthird.inset.filled", tint: Theme.wood) { SillSlopeView(openingID: o.id) }
                NavRow(title: "Photo Markup", subtitle: "\(o.photos.count) photo(s)",
                       systemImage: "camera.viewfinder", tint: Theme.accent) { PhotoMarkupView(openingID: o.id) }

                // quick reminders
                SectionHeader(title: "Quick Reminder", systemImage: "bell", tint: Theme.wood)
                HStack(spacing: 10) {
                    reminderButton("Recheck skew", .recheckSkew, o)
                    reminderButton("Send order", .sendOrder, o)
                    reminderButton("Delivery", .delivery, o)
                }
                if addedReminder {
                    Text("Reminder added — see the Reminders tab.")
                        .font(Theme.caption()).foregroundColor(Theme.success)
                }

                ActionButton(title: "Delete Opening", systemImage: "trash", kind: .danger) { confirmDelete = true }
                    .padding(.top, 8)
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)
        }
        .draftingScreen(showFrame: false)
        .navigationBarTitle(o.name, displayMode: .inline)
        .navigationBarItems(trailing: Button(action: { showEdit = true }) {
            Image(systemName: "square.and.pencil").foregroundColor(Theme.accent)
        })
        .sheet(isPresented: $showEdit) { EditOpeningSheet(openingID: o.id).environmentObject(store) }
        .alert(isPresented: $confirmDelete) {
            Alert(title: Text("Delete opening?"),
                  message: Text("This removes \(o.name), its photos and linked reminders."),
                  primaryButton: .destructive(Text("Delete")) {
                      store.deleteOpening(o)
                      presentationMode.wrappedValue.dismiss()
                  },
                  secondaryButton: .cancel())
        }
    }

    @ViewBuilder
    private func statusActions(_ o: Opening) -> some View {
        if !o.measurement.isComplete {
            NavigationLink(destination: MeasureOpeningView(openingID: o.id)) {
                ActionLabel(title: "Measure Opening", systemImage: "pencil.and.ruler.fill")
            }.buttonStyle(PlainButtonStyle())
        } else {
            switch o.status {
            case .notMeasured, .measuring:
                ActionButton(title: "Mark Ready to Order", systemImage: "checkmark.seal.fill", kind: .primary) {
                    store.setStatus(.readyToOrder, for: o)
                }
            case .readyToOrder:
                HStack(spacing: 10) {
                    ActionButton(title: "Mark Ordered", systemImage: "shippingbox.fill", kind: .wood) {
                        store.setStatus(.ordered, for: o)
                    }
                    ActionButton(title: "Re-measure", systemImage: "arrow.uturn.backward", kind: .secondary) {
                        store.setStatus(.measuring, for: o)
                    }
                }
            case .ordered:
                ActionButton(title: "Mark Installed", systemImage: "checkmark.circle.fill", kind: .primary) {
                    store.setStatus(.installed, for: o)
                }
            case .installed:
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill").foregroundColor(o.status.color)
                    Text("Installed \(o.installedAt.map { Formatters.date($0) } ?? "")")
                        .font(Theme.body()).foregroundColor(Theme.textSecondary)
                    Spacer()
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(o.status.color.opacity(0.12)))
            }
        }
    }

    private func reminderButton(_ title: String, _ kind: ReminderKind, _ o: Opening) -> some View {
        Button(action: { addReminder(kind, o) }) {
            VStack(spacing: 5) {
                Image(systemName: kind.icon).font(.system(size: 16, weight: .semibold)).foregroundColor(kind.tint)
                Text(title).font(Theme.caption(11)).foregroundColor(Theme.textPrimary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surface))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.stroke, lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func addReminder(_ kind: ReminderKind, _ o: Opening) {
        let due = Calendar.current.date(byAdding: .day, value: kind.defaultLeadDays, to: Date()) ?? Date()
        let r = Reminder(openingID: o.id, kind: kind,
                         title: "\(kind.displayName) — \(o.name)",
                         note: "", dueDate: due, isDone: false,
                         notificationID: UUID().uuidString)
        NotificationManager.shared.requestAuthorization { _ in }
        store.saveReminder(r)
        withAnimation { addedReminder = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { addedReminder = false }
    }

    private func chip(_ text: String, _ icon: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 10, weight: .semibold))
            Text(text)
        }
        .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
        .padding(.horizontal, 9).padding(.vertical, 4)
        .background(Capsule().fill(Theme.surfaceAlt))
    }

    private func sashSummary(_ o: Opening) -> String {
        o.sashes.sorted { $0.index < $1.index }.map { $0.summary }.joined(separator: " · ")
    }
}

// MARK: - Edit details sheet

struct EditOpeningSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) var presentationMode
    let openingID: UUID

    @State private var name = ""
    @State private var room = ""
    @State private var item: ItemType = .window
    @State private var material: Material = .pvc
    @State private var install: InstallType = .inOpening
    @State private var price: Double = 0
    @State private var supplierNote = ""
    @State private var primed = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    CardView {
                        VStack(alignment: .leading, spacing: Theme.Space.m) {
                            LabeledField(label: "Name", text: $name)
                            LabeledField(label: "Room", text: $room)
                            VStack(alignment: .leading, spacing: 6) {
                                Text("ITEM").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                                Picker("", selection: $item) {
                                    ForEach(ItemType.allCases) { Text($0.displayName).tag($0) }
                                }
                                .pickerStyle(MenuPickerStyle()).accentColor(Theme.accent)
                                .frame(maxWidth: .infinity, alignment: .leading).padding(10)
                                .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.stroke, lineWidth: 1))
                            }
                            VStack(alignment: .leading, spacing: 6) {
                                Text("MATERIAL").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                                SegmentSelector(options: Material.allCases, label: { $0.displayName }, selection: $material, tint: Theme.wood)
                            }
                            VStack(alignment: .leading, spacing: 6) {
                                Text("INSTALL TYPE").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                                SegmentSelector(options: InstallType.allCases, label: { $0.displayName }, selection: $install)
                            }
                            LabeledNumberField(label: "Unit price (\(store.currency.code))", value: $price, decimals: 0)
                            LabeledField(label: "Supplier note", text: $supplierNote, placeholder: "Optional")
                        }
                    }
                    ActionButton(title: "Save", systemImage: "checkmark") { save() }
                }
                .padding(Theme.Space.m)
            }
            .draftingScreen(showFrame: false)
            .navigationBarTitle("Edit Opening", displayMode: .inline)
            .navigationBarItems(trailing: Button("Cancel") { presentationMode.wrappedValue.dismiss() }.foregroundColor(Theme.textSecondary))
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            guard !primed, let o = store.opening(openingID) else { return }
            name = o.name; room = o.room; item = o.item; material = o.material
            install = o.installType; price = o.unitPrice; supplierNote = o.supplierNote
            primed = true
        }
    }

    private func save() {
        guard var o = store.opening(openingID) else { presentationMode.wrappedValue.dismiss(); return }
        o.name = name.trimmingCharacters(in: .whitespaces).isEmpty ? o.name : name
        o.room = room.trimmingCharacters(in: .whitespaces).isEmpty ? "Unassigned" : room
        o.item = item; o.material = material; o.installType = install
        o.unitPrice = price; o.supplierNote = supplierNote
        store.updateOpening(o)
        presentationMode.wrappedValue.dismiss()
    }
}
