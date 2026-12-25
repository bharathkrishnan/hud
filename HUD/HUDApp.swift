import SwiftUI

enum BundleIDMigration {
    static let legacyBundleID = "com.bkrishnan.hud"
    static let completedKey = "migratedFromLegacyBundleID"
    static let keys = [
        "pollingInterval",
        "rssiThreshold",
        "notifyOnWeakSignal",
        "notifyOnDisconnect",
        "notifyOnRoaming",
        "menuBarDisplay",
        "groupRadios",
        "accessPointAliases",
        "radioDeviceNames",
    ]

    static func migrateIfNeeded(
        from legacySuite: String = legacyBundleID,
        to current: UserDefaults = .standard,
        currentSuite: String? = Bundle.main.bundleIdentifier
    ) {
        guard !current.bool(forKey: completedKey) else { return }
        defer { current.set(true, forKey: completedKey) }
        guard let legacyValues = UserDefaults.standard.persistentDomain(forName: legacySuite) else { return }
        let existing = currentSuite.flatMap { current.persistentDomain(forName: $0) } ?? [:]
        for key in keys where existing[key] == nil {
            if let value = legacyValues[key] {
                current.set(value, forKey: key)
            }
        }
    }
}

@main
struct HUDApp: App {
    @State private var monitor: WiFiMonitor
    @State private var updater: UpdateController

    init() {
        BundleIDMigration.migrateIfNeeded()
        _monitor = State(initialValue: WiFiMonitor())
        _updater = State(initialValue: UpdateController())
    }

    private var quality: SignalQuality {
        SignalQuality(rssi: monitor.data.rssi, connected: monitor.data.isConnected)
    }

    private var menuBarReadout: String? {
        guard monitor.data.isConnected else { return nil }
        switch monitor.settings.menuBarDisplay {
        case .iconOnly:
            return nil
        case .rssi:
            return "\(monitor.data.rssi) dBm"
        case .snr:
            return "\(monitor.data.snr) dB"
        case .txRate:
            guard monitor.data.transmitRate > 0 else { return nil }
            return String(format: "%.0f Mbps", monitor.data.transmitRate)
        }
    }

    var body: some Scene {
        MenuBarExtra {
            WiFiPopoverView(monitor: monitor, updater: updater)
        } label: {
            HStack(spacing: 4) {
                Image(nsImage: quality.menuImage)
                    .renderingMode(.template)
                if let readout = menuBarReadout {
                    Text(readout)
                        .monospacedDigit()
                }
            }
            .accessibilityLabel("HUD, Wi-Fi signal: \(quality.rawValue)")
        }
        .menuBarExtraStyle(.window)
    }
}
