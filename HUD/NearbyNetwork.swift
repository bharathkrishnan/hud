import Foundation
import CoreWLAN

struct NearbyNetwork: Identifiable {
    let id = UUID()
    let seenAt = Date()
    let ssid: String?
    let bssid: String?
    let rssi: Int
    let channelNumber: Int
    let channelBand: CWChannelBand
    let channelWidth: CWChannelWidth
    let security: String
    var details: RadioDetails?

    init(ssid: String?, bssid: String?, rssi: Int, channelNumber: Int,
         channelBand: CWChannelBand, channelWidth: CWChannelWidth = .widthUnknown,
         security: String, details: RadioDetails? = nil) {
        self.ssid = ssid == "" ? nil : ssid
        self.bssid = Self.address(bssid)
        self.rssi = rssi
        self.channelNumber = channelNumber
        self.channelBand = channelBand
        self.channelWidth = channelWidth
        self.security = security
        self.details = details
    }

    init(from network: CWNetwork) {
        let channel = network.wlanChannel
        self.init(ssid: network.ssid, bssid: network.bssid, rssi: network.rssiValue,
                  channelNumber: channel?.channelNumber ?? 0,
                  channelBand: channel?.channelBand ?? .bandUnknown,
                  channelWidth: channel?.channelWidth ?? .widthUnknown,
                  security: Self.detectSecurity(network), details: RadioDetails(network))
    }

    static func address(_ value: String?) -> String? {
        guard let value else { return nil }
        let parts = value.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 6, parts.allSatisfy({ $0.count == 2 && $0.allSatisfy(\.isHexDigit) }),
              value != "00:00:00:00:00:00", value != "02:00:00:00:00:00" else { return nil }
        return value.lowercased()
    }

    private static func detectSecurity(_ network: CWNetwork) -> String {
        let checks: [(CWSecurity, String)] = [
            (.wpa3Enterprise, "WPA3 Enterprise"),
            (.wpa3Personal, "WPA3 Personal"),
            (.wpa3Transition, "WPA3 Transition"),
            (.wpa2Enterprise, "WPA2 Enterprise"),
            (.wpa2Personal, "WPA2 Personal"),
            (.wpaEnterpriseMixed, "WPA Enterprise Mixed"),
            (.wpaPersonalMixed, "WPA Personal Mixed"),
            (.wpaEnterprise, "WPA Enterprise"),
            (.wpaPersonal, "WPA Personal"),
            (.enterprise, "Enterprise"),
            (.personal, "Personal"),
            (.OWE, "OWE"),
            (.oweTransition, "OWE Transition"),
            (.dynamicWEP, "Dynamic WEP"),
            (.WEP, "WEP"),
        ]
        for (sec, name) in checks {
            if network.supportsSecurity(sec) {
                return name
            }
        }
        return "Open"
    }
}
