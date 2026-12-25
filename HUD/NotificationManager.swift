import Foundation
import UserNotifications

final class NotificationManager {
    static let weakSignalHysteresis = 4

    private var previousConnected: Bool?
    private var previousBSSID: String?
    private var previousSSID: String?
    private var wasWeakSignal = false
    private let deliver: (String, String) -> Void

    init(deliver: ((String, String) -> Void)? = nil) {
        self.deliver = deliver ?? Self.postNotification
    }

    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in
        }
    }

    func evaluate(data: WiFiData, settings: AppSettings, name: (String?) -> String?) {
        defer {
            previousConnected = data.isConnected
            previousBSSID = data.bssid
            previousSSID = data.ssid
        }

        // Weak signal notification with hysteresis to avoid flapping near threshold
        if !data.isConnected || !settings.notifyOnWeakSignal {
            wasWeakSignal = false
        } else {
            if !wasWeakSignal && data.rssi < settings.rssiThreshold {
                wasWeakSignal = true
                deliver(
                    "Weak WiFi Signal",
                    "\(data.ssid ?? "Network") signal dropped to \(data.rssi) dBm (threshold: \(settings.rssiThreshold) dBm)"
                )
            } else if wasWeakSignal && data.rssi >= settings.rssiThreshold + Self.weakSignalHysteresis {
                wasWeakSignal = false
            }
        }

        // Disconnect / reconnect notification
        if settings.notifyOnDisconnect, let prevConnected = previousConnected {
            if prevConnected && !data.isConnected {
                deliver(
                    "WiFi Disconnected",
                    "Lost connection to \(previousSSID ?? "network")"
                )
            } else if !prevConnected && data.isConnected {
                deliver(
                    "WiFi Connected",
                    "Connected to \(data.ssid ?? "network")"
                )
            }
        }

        // Roaming notification
        if settings.notifyOnRoaming && data.isConnected,
            let prevBSSID = previousBSSID,
            let prevSSID = previousSSID,
            let currentBSSID = data.bssid,
            prevSSID == data.ssid,
            prevBSSID.lowercased() != currentBSSID.lowercased()
        {
            deliver(
                "WiFi Roamed",
                Self.roamingMessage(from: prevBSSID, to: currentBSSID, name: name)
            )
        }
    }

    static func roamingMessage(from old: String, to new: String, name: (String?) -> String?) -> String {
        let source = name(old)
        let destination = name(new)
        if let source, source == destination {
            return "Switched radios on \(source)."
        }
        return "Roamed from \(source ?? old) to \(destination ?? new)."
    }

    private static func postNotification(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }
}
