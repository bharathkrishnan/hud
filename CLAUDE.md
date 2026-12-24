# HUD — Project Guide

## What is this?

A native macOS menu bar WiFi monitoring utility built with Swift and SwiftUI. It uses CoreWLAN for WiFi data, lives entirely in the menu bar (no Dock icon), and targets macOS 14+.

## Build & Run

```bash
# Generate Xcode project (only needed after changing project.yml)
xcodegen generate

# Build
xcodebuild -project HUD.xcodeproj -scheme HUD -configuration Debug build \
  -derivedDataPath build/DerivedData \
  CODE_SIGN_IDENTITY="-" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO

# Run
open build/DerivedData/Build/Products/Debug/HUD.app
```

The `CODE_SIGN_*` overrides are needed because the project uses manual signing with no provisioning profile. Ad-hoc signing via xcodebuild is sufficient for local development.

### Quick type-check (or run `swift test` for the full suite)

```bash
swiftc -swift-version 6 -typecheck -target arm64-apple-macosx14.0 \
  -framework CoreWLAN -framework SystemConfiguration \
  -framework UserNotifications -framework Charts -framework SwiftUI \
  HUD/*.swift
```

## Architecture

- **WiFiMonitor** — Central orchestrator. Owns all sub-monitors, coalesces refreshes in a polling task, gathers WiFi data on a background thread, and dispatches UI updates to the main thread.
- **LatencyMonitor** — Pings the gateway via `/sbin/ping` process in a detached task. Only pings when the popover is visible to avoid unnecessary process spawning.
- **NetworkScanner** — On-demand nearby network scanning via CWWiFiClient.
- **SignalHistory** — Rolling buffer of signal samples (five minutes).
- **NotificationManager** — Evaluates state transitions (weak signal, disconnect, roaming) and posts macOS notifications.
- **AppSettings** — User preferences persisted in UserDefaults.
- **NetworkUtilities** — Matches IPv4 service records to the CoreWLAN interface.

## Key patterns

- Observable UI models use Swift's `@Observable` macro for SwiftUI integration.
- Polling rate adapts to popover visibility: user-configured rate when open, 30s when closed.
- Heavy work (CoreWLAN queries, network utilities) runs off the main actor, with only `@Observable` state updates dispatched to main.
- Process-based ping reads stdout before `waitUntilExit()` and sends stderr to `/dev/null` to prevent pipe buffer deadlocks.

## Source layout

All Swift sources live in `HUD/`. Key files:

| File | Purpose |
|------|---------|
| `HUDApp.swift` | `@main` entry point, creates `MenuBarExtra` |
| `WiFiMonitor.swift` | Central polling orchestrator |
| `WiFiData.swift` | Data model for current connection state |
| `LatencyMonitor.swift` | Gateway ping measurement |
| `NetworkScanner.swift` | Nearby network scanning |
| `SignalHistory.swift` | Rolling signal sample buffer |
| `NotificationManager.swift` | macOS notification triggers |
| `AppSettings.swift` | UserDefaults-backed settings |
| `NetworkUtilities.swift` | IP/gateway lookup helpers |
| `WiFiPopoverView.swift` | Main UI container with tab navigation |
| `SignalHistoryView.swift` | Charts-based signal/latency graphs |
| `NearbyNetworksView.swift` | Scan results and channel analysis UI |
| `ChannelAnalysis.swift` | Channel congestion analysis logic |
| `ChannelChartView.swift` | Channel congestion bar chart |
| `SettingsView.swift` | Settings UI |
| `SignalQuality.swift` | Signal quality enum (Excellent/Good/Fair/Poor) |
