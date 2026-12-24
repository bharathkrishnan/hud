import SwiftUI

struct SettingsView: View {
    @Bindable var settings: AppSettings
    var onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Settings")
                    .font(.headline)
                Spacer()
                Button {
                    onDismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }

            Divider()

            // Polling interval
            HStack {
                Text("Refresh interval")
                    .font(.callout)
                Spacer()
                Picker("", selection: $settings.pollingInterval) {
                    Text("1s").tag(1.0)
                    Text("2s").tag(2.0)
                    Text("5s").tag(5.0)
                    Text("10s").tag(10.0)
                }
                .pickerStyle(.segmented)
                .frame(width: 160)
            }

            // RSSI threshold
            HStack {
                Text("Weak signal threshold")
                    .font(.callout)
                Spacer()
                Stepper("\(settings.rssiThreshold) dBm", value: $settings.rssiThreshold, in: -90 ... -50)
                    .monospacedDigit()
                    .frame(width: 130)
            }

            Divider()

            SectionHeader(title: "Notifications")

            Toggle("Weak signal alert", isOn: $settings.notifyOnWeakSignal)
                .font(.callout)
            Toggle("Disconnect / reconnect", isOn: $settings.notifyOnDisconnect)
                .font(.callout)
            Toggle("AP roaming", isOn: $settings.notifyOnRoaming)
                .font(.callout)
        }
        .padding(16)
    }
}
