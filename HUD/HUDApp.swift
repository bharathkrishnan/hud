import SwiftUI

@main
struct HUDApp: App {
    @State private var monitor = WiFiMonitor()
    @State private var updater = UpdateController()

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
