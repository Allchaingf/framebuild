# Frame Fit

An offline measuring assistant for windows & doors. **Measure thrice, order once.**

Frame Fit captures each opening at three width points (top/centre/bottom) and three
height points (left/centre/right) plus two diagonals, takes the **minimum** width and
height, checks rectangularity, subtracts the mounting gaps for the chosen material &
install type, warns about a skewed opening ("завал"), and produces the final **product
order size** — then assembles a supplier order sheet with opening schematics and spec.

No account, no network, no SPM. Everything is stored locally as a single JSON document.

## Build & run

- **Xcode:** 15 or newer (built/verified with Xcode 16.1).
- **Minimum deployment target:** iOS 14.0 (set on the project and the `FrameFit` target).
- **Dependencies:** none. Pure SwiftUI + Foundation + UIKit interop. No CocoaPods, no Swift Package Manager.

Steps:
1. Open `FrameFit.xcodeproj` in Xcode.
2. Select the `FrameFit` scheme and any iOS 14+ simulator or device.
3. Build & Run (⌘R).

Command-line build check:
```
xcodebuild -project FrameFit.xcodeproj -scheme FrameFit \
  -sdk iphonesimulator -configuration Debug \
  -destination 'generic/platform=iOS Simulator' build
```

The project uses an Xcode **file-system-synchronized group**, so every `.swift` file under
`FrameFit/` is compiled automatically — no manual `project.pbxproj` membership needed.

## Capabilities used

- **Camera** (`NSCameraUsageDescription`, provided via build settings) — Photo Markup.
- **Photo library** via `PHPickerViewController` — needs no usage-description key.
- **Local notifications** via `UNUserNotificationCenter` — reminders. No remote push.

## Architecture (MVVM)

```
FrameFit/
├── FrameFitApp.swift        @main · injects AppStore + NotificationManager · applies theme
├── ContentView.swift        RootView phase machine: Splash → Onboarding (first launch) → Main
├── Theme/                   Theme.swift (palette/formatters), DraftingBackground.swift
├── Components/              Buttons, cards, fields, tab bar, pickers, drafting Shapes
├── Splash/                  SplashView.swift (tape unrolls along a frame, marks 3 points)
├── Onboarding/             OnboardingView.swift (4 interactive pages: tap/drag/scroll/hold)
├── Models/                  Models.swift (Codable domain), SampleData.swift (seed)
├── Stores/                  AppStore (single source of truth), MeasureEngine (the math),
│                            NotificationManager, PDFRenderer
├── Persistence/            PersistenceManager (JSON), PhotoStore (image blobs)
└── Views/                   The 14 functional screens
```

- **State:** one `AppStore: ObservableObject` injected via `@EnvironmentObject`; all settings
  in the persisted `AppData` (plus theme & onboarding flags in `@AppStorage`).
- **Order size is derived, never stored** — always recomputed by `MeasureEngine` from the
  measurement + material gaps + install type, so it can never go stale.

## The calculation (MeasureEngine)

- `measuredWidth/Height = min(non-zero readings)` — fit the tightest point.
- Skew = worst of width-spread / height-spread / diagonal-difference. Square ≤ 10 mm,
  Attention ≤ 20 mm, Warped above (thresholds editable in Settings).
- **In-opening:** `order = min − gaps` on each side.
- **In-quarter:** `orderW = minW + 2·quarter − gaps`, `orderH = minH + quarter − gaps`
  (the frame overlaps the rebate on jambs + head).
- Default gaps per side (mm), editable in Settings: PVC 15 · Aluminium 20 · Wood 10; quarter 20.
