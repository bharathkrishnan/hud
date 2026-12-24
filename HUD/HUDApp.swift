import SwiftUI

@main
struct HUDApp: App {
    @State private var monitor = WiFiMonitor()

    private var quality: SignalQuality {
        SignalQuality(rssi: monitor.data.rssi, connected: monitor.data.isConnected)
    }

    var body: some Scene {
        MenuBarExtra {
            WiFiPopoverView(monitor: monitor)
        } label: {
            Image(systemName: quality.icon)
                .symbolRenderingMode(.palette)
                .foregroundStyle(quality.color)
        }
        .menuBarExtraStyle(.window)
    }
}
