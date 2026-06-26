//
//  OpeningListView.swift  (Screen 01 — Opening List)
//  FrameFit
//
//  The primary screen: openings grouped by room with measure status, derived
//  order size and a ready-to-order flag. Add Opening / Order Sheet / Filter.
//  iOS 14 safe.
//

import SwiftUI

struct OpeningListView: View {
    @EnvironmentObject var store: AppStore
    @State private var showAdd = false
    @State private var filter: OpeningStatus? = nil

    private var rooms: [String] { store.rooms }

    private func filtered(_ list: [Opening]) -> [Opening] {
        guard let f = filter else { return list }
        return list.filter { $0.status == f }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                header

                HStack(spacing: 12) {
                    ActionButton(title: "Add Opening", systemImage: "plus") { showAdd = true }
                    NavigationLink(destination: OrderSheetView()) {
                        ActionLabel(title: "Order Sheet", systemImage: "doc.text.fill", kind: .secondary)
                    }
                    .buttonStyle(PlainButtonStyle())
                }

                if let f = filter {
                    HStack {
                        TagChip(text: "Filter: \(f.displayName)", color: f.color, filled: true)
                        Button(action: { withAnimation { filter = nil } }) {
                            Image(systemName: "xmark.circle.fill").foregroundColor(Theme.textSecondary)
                        }
                        Spacer()
                    }
                }

                if store.openings.isEmpty {
                    CardView {
                        EmptyStateView(systemImage: "rectangle.split.2x2",
                                       title: "No openings yet",
                                       message: "Add your first window or door opening to start measuring.")
                    }
                } else {
                    ForEach(rooms, id: \.self) { room in
                        let list = filtered(store.openings(inRoom: room))
                        if !list.isEmpty {
                            roomSection(room: room, list: list)
                        }
                    }
                    if rooms.allSatisfy({ filtered(store.openings(inRoom: $0)).isEmpty }) {
                        CardView {
                            EmptyStateView(systemImage: "line.3.horizontal.decrease.circle",
                                           title: "Nothing matches",
                                           message: "No openings with this status. Clear the filter to see all.")
                        }
                    }
                }
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)
        }
        .draftingScreen()
        .navigationBarTitle("Openings", displayMode: .inline)
        .navigationBarItems(
            leading: filterMenu,
            trailing: Button(action: { showAdd = true }) {
                Image(systemName: "plus.circle.fill").font(.system(size: 18, weight: .semibold)).foregroundColor(Theme.accent)
            }
        )
        .sheet(isPresented: $showAdd) {
            AddOpeningView().environmentObject(store)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Openings").font(Theme.title(27)).foregroundColor(Theme.textPrimary)
            Text("\(store.openings.count) total · \(store.readyToOrderCount) ready · \(store.measuredCount) measured")
                .font(Theme.caption()).foregroundColor(Theme.textSecondary)
        }
        .padding(.top, 4)
    }

    private var filterMenu: some View {
        Menu {
            Button(action: { withAnimation { filter = nil } }) {
                Label("All openings", systemImage: filter == nil ? "checkmark" : "tray.full")
            }
            ForEach(OpeningStatus.allCases) { s in
                Button(action: { withAnimation { filter = s } }) {
                    Label(s.displayName, systemImage: filter == s ? "checkmark" : s.icon)
                }
            }
        } label: {
            Image(systemName: "line.3.horizontal.decrease.circle")
                .font(.system(size: 18, weight: .semibold)).foregroundColor(Theme.accent)
        }
    }

    private func roomSection(room: String, list: [Opening]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "square.split.bottomrightquarter").foregroundColor(Theme.wood)
                Text(room).font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
                Spacer()
                Text("\(list.count)").font(Theme.caption()).foregroundColor(Theme.textSecondary)
            }
            ForEach(list) { opening in
                NavigationLink(destination: OpeningDetailView(openingID: opening.id)) {
                    OpeningRowCard(opening: opening)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }
}

// MARK: - Row card

struct OpeningRowCard: View {
    @EnvironmentObject var store: AppStore
    let opening: Opening

    var body: some View {
        let skew = store.skew(opening)
        return CardView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: opening.item.icon).foregroundColor(Theme.accent)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(opening.name.isEmpty ? "Untitled opening" : opening.name)
                            .font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                        Text("\(opening.item.displayName) · \(opening.material.displayName)")
                            .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    }
                    Spacer()
                    TagChip(text: opening.status.displayName, color: opening.status.color, filled: true,
                            systemImage: opening.status.icon)
                }

                HStack(spacing: 14) {
                    metric(icon: "ruler", label: "Order size", value: store.orderSizeText(opening), tint: Theme.accent)
                    if skew.hasData {
                        metric(icon: skew.level.icon, label: "Skew", value: skew.level.displayName, tint: skew.level.color)
                    }
                    Spacer()
                    if opening.status == .readyToOrder {
                        Image(systemName: "checkmark.seal.fill").foregroundColor(Theme.success)
                    }
                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundColor(Theme.textDisabled)
                }
            }
        }
    }

    private func metric(icon: String, label: String, value: String, tint: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 12, weight: .semibold)).foregroundColor(tint)
            VStack(alignment: .leading, spacing: 0) {
                Text(label).font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
                Text(value).font(Theme.caption(13)).foregroundColor(Theme.textPrimary)
            }
        }
    }
}

// MARK: - Add opening sheet

struct AddOpeningView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) var presentationMode

    @State private var name = ""
    @State private var room = ""
    @State private var item: ItemType = .window
    @State private var material: Material = .pvc
    @State private var install: InstallType = .inOpening
    @State private var primed = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    CardView {
                        VStack(alignment: .leading, spacing: Theme.Space.m) {
                            LabeledField(label: "Name", text: $name, placeholder: "e.g. Kitchen window")
                            LabeledField(label: "Room", text: $room, placeholder: "e.g. Kitchen")

                            VStack(alignment: .leading, spacing: 6) {
                                Text("ITEM").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                                Picker("", selection: $item) {
                                    ForEach(ItemType.allCases) { Text($0.displayName).tag($0) }
                                }
                                .pickerStyle(MenuPickerStyle())
                                .accentColor(Theme.accent)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(10)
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
                        }
                    }

                    ActionButton(title: "Add Opening", systemImage: "checkmark") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                        .opacity(name.trimmingCharacters(in: .whitespaces).isEmpty ? 0.5 : 1)
                }
                .padding(Theme.Space.m)
            }
            .draftingScreen(showFrame: false)
            .navigationBarTitle("New Opening", displayMode: .inline)
            .navigationBarItems(trailing: Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                .foregroundColor(Theme.textSecondary))
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            guard !primed else { return }
            item = store.settings.defaultItem
            material = store.settings.defaultMaterial
            install = store.settings.defaultInstall
            primed = true
        }
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        var o = Opening()
        o.name = trimmed
        o.room = room.trimmingCharacters(in: .whitespaces).isEmpty ? "Unassigned" : room.trimmingCharacters(in: .whitespaces)
        o.item = item
        o.material = material
        o.installType = install
        store.addOpening(o)
        presentationMode.wrappedValue.dismiss()
    }
}
