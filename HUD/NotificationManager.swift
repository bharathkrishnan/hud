import Foundation
import UserNotifications

final class NotificationManager {
    private var previousConnected: Bool?
    private var previousBSSID: String?
    private var previousSSID: String?
    private var wasWeakSignal = false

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

        // Weak signal notification
        if !data.isConnected || !settings.notifyOnWeakSignal { wasWeakSignal = false }
        if settings.notifyOnWeakSignal && data.isConnected {
            let isWeak = data.rssi < settings.rssiThreshold
            if isWeak && !wasWeakSignal {
                sendNotification(
                    title: "Weak WiFi Signal",
                    body:
                        "\(data.ssid ?? "Network") signal dropped to \(data.rssi) dBm (threshold: \(settings.rssiThreshold) dBm)"
                )
            }
            wasWeakSignal = isWeak
        }

        // Disconnect / reconnect notification
        if settings.notifyOnDisconnect, let prevConnected = previousConnected {
            if prevConnected && !data.isConnected {
                sendNotification(
                    title: "WiFi Disconnected",
                    body: "Lost connection to \(previousSSID ?? "network")"
                )
            } else if !prevConnected && data.isConnected {
                sendNotification(
                    title: "WiFi Connected",
                    body: "Connected to \(data.ssid ?? "network")"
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
            sendNotification(
                title: "WiFi Roamed",
                body: Self.roamingMessage(from: prevBSSID, to: currentBSSID, name: name)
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

    private func sendNotification(title: String, body: String) {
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
