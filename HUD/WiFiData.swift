import Foundation
import CoreWLAN

struct WiFiData {
    var mode: CWPHYMode = .modeNone
    var isConnected: Bool { mode != .modeNone || ssid != nil }
    var ssid: String?
    var bssid: String?
    var rssi: Int = 0
    var noise: Int = 0
    var transmitRate: Double = 0
    var channelNumber: Int = 0
    var channelBand: String = "—"
    var channelBandRaw: CWChannelBand = .bandUnknown
    var channelWidth: String = "—"
    var phyMode: String { mode.displayName }
    var security: String = "—"
    var localIP: String = "—"
    var gateway: String = "—"
    var latency: Double?

    var snr: Int {
        rssi - noise
    }

    static func read() -> WiFiData {
        var d = WiFiData()
        guard let iface = CWWiFiClient.shared().interface(), iface.powerOn() else { return d }
        d.mode = iface.activePHYMode()
        d.ssid = iface.ssid()
        // Location privacy can hide the network name while the radio remains associated.
        guard d.isConnected else { return d }
        d.bssid = iface.bssid()
        d.rssi = iface.rssiValue()
        d.noise = iface.noiseMeasurement()
        d.transmitRate = iface.transmitRate()

        if let channel = iface.wlanChannel() {
            d.channelNumber = channel.channelNumber
            d.channelBand = channel.channelBand.displayName
            d.channelBandRaw = channel.channelBand
            d.channelWidth = channel.channelWidth.displayName
        }

        d.security = iface.security().displayName
        if let name = iface.interfaceName {
            (d.localIP, d.gateway) = NetworkUtilities.ipv4(for: name)
        }
        return d
    }
}
