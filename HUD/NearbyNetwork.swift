import Foundation
import CoreWLAN

struct NearbyNetwork: Identifiable, Comparable {
    let id = UUID()
    let ssid: String
    let rssi: Int
    let channelNumber: Int
    let channelBand: CWChannelBand
    let security: String

    init(from network: CWNetwork) {
        ssid = network.ssid ?? "(Hidden)"
        rssi = network.rssiValue
        channelNumber = network.wlanChannel?.channelNumber ?? 0
        channelBand = network.wlanChannel?.channelBand ?? .bandUnknown
        security = NearbyNetwork.detectSecurity(network)
    }

    static func < (lhs: NearbyNetwork, rhs: NearbyNetwork) -> Bool {
        lhs.rssi > rhs.rssi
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
