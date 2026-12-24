import SwiftUI
import CoreWLAN

enum SignalQuality: String, CaseIterable {
    case excellent = "Excellent"
    case good = "Good"
    case fair = "Fair"
    case poor = "Poor"
    case disconnected = "Disconnected"

    init(rssi: Int, connected: Bool) {
        if !connected {
            self = .disconnected
        } else if rssi >= -50 {
            self = .excellent
        } else if rssi >= -60 {
            self = .good
        } else if rssi >= -70 {
            self = .fair
        } else {
            self = .poor
        }
    }

    var color: Color {
        switch self {
        case .excellent: return .green
        case .good: return .yellow
        case .fair: return .orange
        case .poor: return .red
        case .disconnected: return .gray
        }
    }

    var fillLevel: CGFloat {
        switch self {
        case .excellent: 1
        case .good: 0.75
        case .fair: 0.5
        case .poor: 0.25
        case .disconnected: 0
        }
    }
}

// MARK: - CWSecurity Display Name

extension CWSecurity {
    var displayName: String {
        switch self {
        case .none: return "Open"
        case .WEP: return "WEP"
        case .wpaPersonal: return "WPA Personal"
        case .wpaPersonalMixed: return "WPA Personal Mixed"
        case .wpaEnterprise: return "WPA Enterprise"
        case .wpaEnterpriseMixed: return "WPA Enterprise Mixed"
        case .wpa2Personal: return "WPA2 Personal"
        case .wpa2Enterprise: return "WPA2 Enterprise"
        case .wpa3Personal: return "WPA3 Personal"
        case .wpa3Enterprise: return "WPA3 Enterprise"
        case .wpa3Transition: return "WPA3 Transition"
        case .personal: return "Personal"
        case .enterprise: return "Enterprise"
        case .OWE: return "OWE"
        case .oweTransition: return "OWE Transition"
        case .dynamicWEP: return "Dynamic WEP"
        case .unknown: return "Unknown"
        @unknown default: return "Unknown"
        }
    }
}

// MARK: - CWPHYMode Display Name

extension CWPHYMode {
    var displayName: String {
        switch self {
        case .mode11a: return "802.11a"
        case .mode11b: return "802.11b"
        case .mode11g: return "802.11g"
        case .mode11n: return "802.11n (Wi-Fi 4)"
        case .mode11ac: return "802.11ac (Wi-Fi 5)"
        case .mode11ax: return "802.11ax (Wi-Fi 6)"
        case .mode11be: return "802.11be (Wi-Fi 7)"
        case .modeNone: return "None"
        @unknown default: return "Unknown"
        }
    }
}

// MARK: - CWChannelBand Display Name

extension CWChannelBand {
    var displayName: String {
        switch self {
        case .band2GHz: return "2.4 GHz"
        case .band5GHz: return "5 GHz"
        case .band6GHz: return "6 GHz"
        case .bandUnknown: return "Unknown"
        @unknown default: return "Unknown"
        }
    }
}

// MARK: - CWChannelWidth Display Name

extension CWChannelWidth {
    var displayName: String {
        switch self {
        case .width20MHz: return "20 MHz"
        case .width40MHz: return "40 MHz"
        case .width80MHz: return "80 MHz"
        case .width160MHz: return "160 MHz"
        case .widthUnknown: return "Unknown"
        @unknown default: return "Unknown"
        }
    }
}
