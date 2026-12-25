import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @Bindable var settings: AppSettings
    @Bindable var updater: UpdateController
    var onDismiss: () -> Void
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?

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
                .accessibilityLabel("Close Settings")
                .help("Close Settings (Esc)")
                .keyboardShortcut(.cancelAction)
            }

            Divider()

            // Polling interval
            HStack {
                Text("Refresh interval")
                    .font(.callout)
                Spacer()
                Picker("Refresh interval", selection: $settings.pollingInterval) {
                    Text("1s").tag(1.0)
                    Text("2s").tag(2.0)
                    Text("5s").tag(5.0)
                    Text("10s").tag(10.0)
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .frame(width: 160)
            }

            // Menu bar display
            HStack {
                Text("Menu bar")
                    .font(.callout)
                Spacer()
                Picker("Menu bar", selection: $settings.menuBarDisplay) {
                    ForEach(MenuBarDisplay.allCases) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                .labelsHidden()
                .frame(width: 130)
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

            Toggle("Launch at login", isOn: $launchAtLogin)
                .font(.callout)
                .onChange(of: launchAtLogin) { _, enabled in
                    updateLaunchAtLogin(enabled)
                }

            if let loginError {
                Text(loginError)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()

            SectionHeader(title: "Notifications")

            Toggle("Weak signal alert", isOn: $settings.notifyOnWeakSignal)
                .font(.callout)
            Toggle("Disconnect / reconnect", isOn: $settings.notifyOnDisconnect)
                .font(.callout)
            Toggle("AP roaming", isOn: $settings.notifyOnRoaming)
                .font(.callout)

            Divider()

            SectionHeader(title: "Updates")

            Toggle("Check for updates automatically", isOn: $updater.automaticallyChecksForUpdates)
                .font(.callout)

            HStack {
                Text("Version \(updater.versionString)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Check for Updates…") {
                    updater.checkForUpdates()
                }
                .controlSize(.small)
                .disabled(!updater.canCheckForUpdates)
            }
        }
        .onAppear {
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }

    private func updateLaunchAtLogin(_ enabled: Bool) {
        loginError = nil
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            loginError = "Could not update login item: \(error.localizedDescription)"
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }
}
