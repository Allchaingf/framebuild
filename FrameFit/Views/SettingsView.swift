//
//  SettingsView.swift  (Screen 14 — Settings)
//  FrameFit
//
//  Units, editable gap presets per material, defaults, currency, theme (applied
//  immediately), supplier/measurer, skew thresholds and backup / export / wipe.
//  Every control is fully wired and persists. iOS 14 safe.
//

import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var notifications: NotificationManager
    @AppStorage("appearance") private var appearanceRaw = AppAppearance.system.rawValue
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = true

    @State private var gapMaterial: Material = .pvc
    // iOS 14 honours only ONE .sheet / .alert per view, so each is enum-driven.
    @State private var sheet: SettingsSheet?
    @State private var alert: SettingsAlert?

    enum SettingsSheet: Identifiable {
        case importer, share(URL)
        var id: String {
            switch self {
            case .importer: return "import"
            case .share(let u): return u.absoluteString
            }
        }
    }
    enum SettingsAlert: Identifiable {
        case reset, wipe, importDone(Bool)
        var id: String {
            switch self {
            case .reset: return "reset"
            case .wipe: return "wipe"
            case .importDone(let ok): return "import-\(ok)"
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                appearanceCard
                unitsCurrencyCard
                defaultsCard
                gapPresetCard
                skewCard
                teamCard
                backupCard
                aboutCard
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)
        }
        .draftingScreen(showFrame: false)
        .navigationBarTitle("Settings", displayMode: .inline)
        .sheet(item: $sheet) { which in
            switch which {
            case .importer:
                JSONDocumentPicker { data in
                    let ok = data.map { store.importBackup(from: $0) } ?? false
                    alert = .importDone(ok)
                }
            case .share(let url):
                ShareSheet(items: [url])
            }
        }
        .alert(item: $alert) { which in
            switch which {
            case .reset:
                return Alert(title: Text("Reset to sample data?"),
                             message: Text("Replaces all current openings and reminders with the demo set."),
                             primaryButton: .destructive(Text("Reset")) { store.resetToSampleData() },
                             secondaryButton: .cancel())
            case .wipe:
                return Alert(title: Text("Wipe all data?"),
                             message: Text("Deletes every opening, photo and reminder. This cannot be undone."),
                             primaryButton: .destructive(Text("Wipe")) { store.wipeAll() },
                             secondaryButton: .cancel())
            case .importDone(let ok):
                return Alert(title: Text(ok ? "Backup imported" : "Import failed"),
                             message: Text(ok ? "Your data has been restored." : "That file isn't a valid Frame Fit backup."),
                             dismissButton: .default(Text("OK")))
            }
        }
    }

    // MARK: - Appearance (theme)

    private var appearanceCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Theme", subtitle: "Applies instantly across the app", systemImage: "paintbrush.fill")
                SegmentSelector(options: AppAppearance.allCases, label: { $0.displayName },
                                selection: Binding(get: { AppAppearance(rawValue: appearanceRaw) ?? .system },
                                                   set: { appearanceRaw = $0.rawValue }))
                HStack(spacing: 16) {
                    ForEach(AppAppearance.allCases) { a in
                        HStack(spacing: 5) {
                            Image(systemName: a.icon).foregroundColor(appearanceRaw == a.rawValue ? Theme.accent : Theme.textSecondary)
                            Text(a.displayName).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Units & currency

    private var unitsCurrencyCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: "Units & currency", systemImage: "ruler.fill")
                VStack(alignment: .leading, spacing: 6) {
                    Text("MEASUREMENT UNITS").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    SegmentSelector(options: Units.allCases, label: { $0.short.uppercased() },
                                    selection: settingBinding(\.units))
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("CURRENCY").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    Picker("", selection: settingBinding(\.currency)) {
                        ForEach(CurrencyCode.allCases) { Text($0.displayName).tag($0) }
                    }
                    .pickerStyle(MenuPickerStyle()).accentColor(Theme.accent)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(10)
                    .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                    .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.stroke, lineWidth: 1))
                }
            }
        }
    }

    // MARK: - Defaults for new openings

    private var defaultsCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: "Defaults for new openings", systemImage: "plus.rectangle.on.rectangle")
                VStack(alignment: .leading, spacing: 6) {
                    Text("ITEM").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    Picker("", selection: settingBinding(\.defaultItem)) {
                        ForEach(ItemType.allCases) { Text($0.displayName).tag($0) }
                    }
                    .pickerStyle(MenuPickerStyle()).accentColor(Theme.accent)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(10)
                    .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                    .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.stroke, lineWidth: 1))
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("MATERIAL").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    SegmentSelector(options: Material.allCases, label: { $0.displayName }, selection: settingBinding(\.defaultMaterial), tint: Theme.wood)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("INSTALL TYPE").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    SegmentSelector(options: InstallType.allCases, label: { $0.displayName }, selection: settingBinding(\.defaultInstall))
                }
            }
        }
    }

    // MARK: - Gap presets (per material)

    private var gapPresetCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: "Mounting gap presets", subtitle: "Per side, in millimetres", systemImage: "arrow.left.and.right.square.fill", tint: Theme.wood)
                SegmentSelector(options: Material.allCases, label: { $0.displayName }, selection: $gapMaterial, tint: Theme.wood)

                VStack(spacing: 10) {
                    HStack(spacing: 10) {
                        LabeledNumberField(label: "Left", value: gapBinding(\.left), suffix: "mm", decimals: 0)
                        LabeledNumberField(label: "Right", value: gapBinding(\.right), suffix: "mm", decimals: 0)
                    }
                    HStack(spacing: 10) {
                        LabeledNumberField(label: "Top", value: gapBinding(\.top), suffix: "mm", decimals: 0)
                        LabeledNumberField(label: "Bottom", value: gapBinding(\.bottom), suffix: "mm", decimals: 0)
                    }
                    LabeledNumberField(label: "Quarter overlap (in-quarter)", value: gapBinding(\.quarter), suffix: "mm", decimals: 0)
                }
                .id(gapMaterial)   // re-prime fields when material changes

                ActionButton(title: "Reset \(gapMaterial.displayName) to defaults", systemImage: "arrow.counterclockwise", kind: .secondary) {
                    var s = store.settings
                    if let i = s.gapPresets.firstIndex(where: { $0.material == gapMaterial }) {
                        s.gapPresets[i].gaps = gapMaterial.defaultGaps()
                    }
                    store.updateSettings(s)
                }
            }
        }
    }

    // MARK: - Skew thresholds

    private var skewCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Skew thresholds", subtitle: "When an opening is flagged", systemImage: "angle", tint: Theme.warning)
                HStack(spacing: 10) {
                    LabeledNumberField(label: "Attention ≤ (mm)", value: settingBinding(\.skewAttention), suffix: "mm", decimals: 0)
                    LabeledNumberField(label: "Warped > (mm)", value: settingBinding(\.skewWarp), suffix: "mm", decimals: 0)
                }
                Text("Square ≤ Attention · Attention range up to Warped · above Warped = завал.")
                    .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
            }
        }
    }

    // MARK: - Team / supplier

    private var teamCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Supplier & measurer", systemImage: "person.2.fill")
                LabeledField(label: "Supplier", text: settingTextBinding(\.supplierName), placeholder: "Supplier name")
                LabeledField(label: "Measurer", text: settingTextBinding(\.measurerName), placeholder: "Your name / team")
            }
        }
    }

    // MARK: - Backup / export / data

    private var backupCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Backup & data", systemImage: "externaldrive.fill")
                ActionButton(title: "Export Backup (JSON)", systemImage: "square.and.arrow.up") {
                    if let url = store.exportBackup() { sheet = .share(url) }
                }
                ActionButton(title: "Import Backup", systemImage: "square.and.arrow.down", kind: .secondary) { sheet = .importer }
                ActionButton(title: "Replay Onboarding", systemImage: "sparkles", kind: .secondary) {
                    hasCompletedOnboarding = false
                }
                ActionButton(title: "Reset to Sample Data", systemImage: "arrow.triangle.2.circlepath", kind: .wood) { alert = .reset }
                ActionButton(title: "Wipe All Data", systemImage: "trash", kind: .danger) { alert = .wipe }
            }
        }
    }

    private var aboutCard: some View {
        CardView {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "ruler").foregroundColor(Theme.wood)
                    Text("Frame Fit").font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                    Spacer()
                    Text("v1.0").font(Theme.caption()).foregroundColor(Theme.textSecondary)
                }
                Text("Measure thrice, order once. Offline measuring assistant for windows & doors — no account needed.")
                    .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                Text("\(store.openings.count) openings · \(store.reminders.count) reminders stored locally.")
                    .font(Theme.caption(11)).foregroundColor(Theme.textDisabled)
            }
        }
    }

    // MARK: - Binding helpers

    private func settingBinding<T>(_ keyPath: WritableKeyPath<AppSettings, T>) -> Binding<T> {
        Binding(get: { store.settings[keyPath: keyPath] },
                set: { var s = store.settings; s[keyPath: keyPath] = $0; store.updateSettings(s) })
    }
    private func settingTextBinding(_ keyPath: WritableKeyPath<AppSettings, String>) -> Binding<String> {
        settingBinding(keyPath)
    }
    private func gapBinding(_ keyPath: WritableKeyPath<GapSet, Double>) -> Binding<Double> {
        Binding(
            get: { store.settings.gaps(for: gapMaterial)[keyPath: keyPath] },
            set: { newVal in
                var s = store.settings
                if let i = s.gapPresets.firstIndex(where: { $0.material == gapMaterial }) {
                    s.gapPresets[i].gaps[keyPath: keyPath] = newVal
                } else {
                    var preset = GapPreset(material: gapMaterial, gaps: gapMaterial.defaultGaps())
                    preset.gaps[keyPath: keyPath] = newVal
                    s.gapPresets.append(preset)
                }
                store.updateSettings(s)
            }
        )
    }
}

// MARK: - JSON document picker (import backup)

struct JSONDocumentPicker: UIViewControllerRepresentable {
    var onPick: (Data?) -> Void
    @Environment(\.presentationMode) private var presentationMode

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [UTType.json])
        picker.allowsMultipleSelection = false
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let parent: JSONDocumentPicker
        init(_ parent: JSONDocumentPicker) { self.parent = parent }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            defer { parent.presentationMode.wrappedValue.dismiss() }
            guard let url = urls.first else { parent.onPick(nil); return }
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            parent.onPick(try? Data(contentsOf: url))
        }
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}
