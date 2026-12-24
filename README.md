# HUD — macOS Menu Bar WiFi Monitor

A lightweight macOS menu bar utility that continuously monitors your WiFi connection and displays useful diagnostics at a glance.

[Website](https://bharathkrishnan.github.io/hud/) · [Download HUD for macOS](https://github.com/bharathkrishnan/hud/releases/latest)

## Install with Homebrew

```sh
brew tap bharathkrishnan/hud https://github.com/bharathkrishnan/hud.git
brew install --cask bharathkrishnan/hud/hud
```

The universal app supports Apple Silicon and Intel Macs running macOS 14 or later. It is signed with Developer ID and notarized by Apple. You can also build from source below.

Allow Location Services when prompted so HUD can read network names and scan for nearby access points. To change your choice, open System Settings → Privacy & Security → Location Services → HUD.

| History | Settings |
|---------|----------|
| ![History](assets/history-tab.png) | ![Settings](assets/settings.png) |

## Features

### Status Tab
- **Signal**: RSSI, Noise, SNR, Gateway Latency (color-coded)
- **Connection**: Tx Rate, Band, Channel, Width, WiFi Standard through Wi-Fi 7, Security
- **Network**: BSSID, Local IP, Gateway

### Networks Tab
- Scan for nearby access points with signal strength, channel, and security info
- Channel congestion bar chart (2.4 GHz in blue, 5 GHz in green, 6 GHz in purple)
- Smart channel recommendations accounting for 2.4 GHz overlap

### History Tab
- RSSI signal strength graph over time (rolling 5-minute window)
- Gateway latency samples while the popover is open. Background polling records signal every 30 seconds.
- Min / Avg / Max signal statistics

### Settings
- Configurable refresh interval (1s / 2s / 5s / 10s)
- Adjustable weak signal threshold (-90 to -50 dBm)
- macOS notification toggles: weak signal, disconnect/reconnect, AP roaming

### General
- Monochrome menu bar gauge that fills from the bottom as signal improves. An empty ring means disconnected.
- Lives entirely in the menu bar (no Dock icon)
- All settings persist across app restarts

## Requirements

- macOS 14+ (Sonoma)
- Location Services permission to display SSID and BSSID. Signal monitoring also works when the network name is hidden.

## Build

### Prerequisites

- Xcode 27 or newer
- [xcodegen](https://github.com/yonaskolb/XcodeGen) for generating the Xcode project

```bash
brew install xcodegen
```

### Test

Run `swift test` from the repository root. The Swift package builds the executable and tests without XcodeGen. Use the steps below for the macOS app bundle with its permission descriptions.

### Generate the Xcode project

```bash
xcodegen generate
```

This reads `project.yml` and produces `HUD.xcodeproj`.

### Build

```bash
xcodebuild -project HUD.xcodeproj -scheme HUD -configuration Debug build \
  -derivedDataPath build/DerivedData \
  CODE_SIGN_IDENTITY="-"
```

The app bundle is output to `build/DerivedData/Build/Products/Debug/HUD.app`.

### Run

```bash
open build/DerivedData/Build/Products/Debug/HUD.app
```

## Tech Stack

Swift 6, SwiftUI, CoreWLAN, CoreLocation, SystemConfiguration, Charts, UserNotifications
