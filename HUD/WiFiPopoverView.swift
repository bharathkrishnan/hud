import SwiftUI
import CoreLocation
import AppKit

enum PopoverTab: String, CaseIterable {
    case status = "Status"
    case networks = "Networks"
    case history = "History"
}

struct WiFiPopoverView: View {
    var monitor: WiFiMonitor
    var updater: UpdateController
    @State private var selectedTab: PopoverTab = .status
    @State private var showSettings = false
    @State private var copiedSummary = false

    private var accessPoint: String? {
        monitor.scanner.friendlyName(for: monitor.data.bssid)
    }

    private var quality: SignalQuality {
        SignalQuality(rssi: monitor.data.rssi, connected: monitor.data.isConnected)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if showSettings {
                SettingsView(settings: monitor.settings, updater: updater) {
                    showSettings = false
                }
            } else {
                // Tab picker
                Picker("View", selection: $selectedTab) {
                    ForEach(PopoverTab.allCases, id: \.self) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .labelsHidden()
                .pickerStyle(.segmented)

                if selectedTab != .history {
                    locationNotice
                }
                switch selectedTab {
                case .status:
                    statusContent
                case .networks:
                    NearbyNetworksView(
                        scanner: monitor.scanner,
                        currentBSSID: monitor.data.bssid,
                        currentChannel: monitor.data.channelNumber,
                        currentBand: monitor.data.channelBandRaw
                    )
                case .history:
                    SignalHistoryView(
                        history: monitor.signalHistory,
                        rssiThreshold: monitor.settings.rssiThreshold
                    )
                }
            }

            Divider()
            footerSection
        }
        .padding(16)
        .frame(width: 360)
        .onAppear { monitor.isPopoverVisible = true }
        .onDisappear { monitor.isPopoverVisible = false }
        .onChange(of: monitor.settings.pollingInterval) {
            monitor.restartPolling()
        }
    }

    @ViewBuilder private var locationNotice: some View {
        switch monitor.locationStatus {
        case .notDetermined:
            Button("Allow location access for Wi-Fi names and scans") {
                monitor.requestLocationPermission()
            }
            .buttonStyle(.link)
            .font(.caption)
        case .denied, .restricted:
            Button("Enable Location Services in System Settings to see Wi-Fi names and scans") {
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices") {
                    NSWorkspace.shared.open(url)
                }
            }
            .buttonStyle(.link)
            .font(.caption)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
        default:
            EmptyView()
        }
    }

    // MARK: - Status Tab Content

    private var statusContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            headerSection
            if monitor.data.isConnected {
                Divider()
                signalSection
                Divider()
                connectionSection
                Divider()
                networkSection
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(monitor.data.ssid ?? (monitor.data.isConnected ? "Connected (SSID unavailable)" : "Not Connected"))
                    .font(.headline)
                HStack(spacing: 5) {
                    if let accessPoint {
                        Text(accessPoint).lineLimit(1)
                        Text("·").foregroundStyle(.secondary)
                    }
                    Text(quality.rawValue).foregroundStyle(quality.color).fixedSize()
                }
                .font(.subheadline)
            }
            Spacer()
            SignalGauge(level: quality.fillLevel)
                .frame(width: 22, height: 22)
                .accessibilityHidden(true)
                .foregroundStyle(quality.color)
        }
    }

    // MARK: - Signal

    private var signalSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionHeader(title: "Signal")
            InfoRow(label: "RSSI", value: "\(monitor.data.rssi) dBm")
            InfoRow(label: "Noise", value: "\(monitor.data.noise) dBm")
            InfoRow(label: "SNR", value: "\(monitor.data.snr) dB")
            if let latency = monitor.data.latency {
                InfoRow(
                    label: "Latency",
                    value: String(format: "%.1f ms", latency),
                    valueColor: LatencyMonitor.color(for: latency)
                )
            }
        }
    }

    // MARK: - Connection

    private var connectionSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionHeader(title: "Connection")
            InfoRow(label: "Tx Rate", value: String(format: "%.0f Mbps", monitor.data.transmitRate))
            InfoRow(label: "Band", value: monitor.data.channelBand)
            InfoRow(label: "Channel", value: "\(monitor.data.channelNumber)")
            InfoRow(label: "Width", value: monitor.data.channelWidth)
            InfoRow(label: "Standard", value: monitor.data.phyMode)
            InfoRow(label: "Security", value: monitor.data.security)
        }
    }

    // MARK: - Network

    private var networkSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionHeader(title: "Network")
            if let accessPoint {
                InfoRow(label: "Access Point", value: accessPoint)
            }
            InfoRow(label: "BSSID", value: monitor.data.bssid ?? "N/A")
            InfoRow(label: "Local IP", value: monitor.data.localIP)
            InfoRow(label: "Gateway", value: monitor.data.gateway)
        }
    }

    // MARK: - Footer

    private var footerSection: some View {
        HStack(spacing: 12) {
            Button {
                showSettings.toggle()
            } label: {
                Image(systemName: "gear")
                    .foregroundStyle(showSettings ? Color.accentColor : .primary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Settings")
            .help("Settings (⌘,)")
            .keyboardShortcut(",", modifiers: .command)

            if monitor.data.isConnected && !showSettings {
                Button {
                    copyDiagnostics()
                } label: {
                    Image(systemName: copiedSummary ? "checkmark" : "doc.on.doc")
                        .foregroundStyle(copiedSummary ? .green : .secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Copy Diagnostics")
                .help(copiedSummary ? "Copied diagnostics" : "Copy diagnostics summary")
            }

            if !showSettings && selectedTab == .status {
                Button {
                    monitor.refresh()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Refresh")
                .help("Refresh (⌘R)")
                .keyboardShortcut("r", modifiers: .command)
            }

            Spacer()
            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .keyboardShortcut("q", modifiers: .command)
        }
    }

    private func copyDiagnostics() {
        let d = monitor.data
        var lines = [
            "SSID: \(d.ssid ?? "Unavailable")",
        ]
        if let accessPoint { lines.append("Access Point: \(accessPoint)") }
        lines.append(contentsOf: [
            "Quality: \(quality.rawValue)",
            "RSSI: \(d.rssi) dBm | Noise: \(d.noise) dBm | SNR: \(d.snr) dB",
        ])
        if let latency = d.latency {
            lines.append(String(format: "Latency: %.1f ms", latency))
        }
        lines.append(contentsOf: [
            "Tx Rate: \(String(format: "%.0f Mbps", d.transmitRate))",
            "Channel: \(d.channelNumber) (\(d.channelBand), \(d.channelWidth))",
            "Standard: \(d.phyMode) | Security: \(d.security)",
            "BSSID: \(d.bssid ?? "N/A")",
            "Local IP: \(d.localIP) | Gateway: \(d.gateway)",
        ])
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(lines.joined(separator: "\n"), forType: .string)
        copiedSummary = true
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            copiedSummary = false
        }
    }
}

// MARK: - Helper Views

struct SectionHeader: View {
    let title: String
    var body: some View {
        Text(title)
            .font(.caption)
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
    }
}

struct InfoRow: View {
    let label: String
    let value: String
    var valueColor: Color? = nil
    @State private var copied = false
    @State private var hovering = false

    private var canCopy: Bool {
        value != "—" && value != "N/A"
    }

    var body: some View {
        Button {
            guard canCopy else { return }
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(value, forType: .string)
            copied = true
            Task {
                try? await Task.sleep(for: .seconds(1.2))
                copied = false
            }
        } label: {
            HStack(spacing: 4) {
                Text(label)
                    .foregroundStyle(.secondary)
                Spacer()
                if copied {
                    Image(systemName: "checkmark")
                        .font(.caption2)
                        .foregroundStyle(.green)
                } else if hovering && canCopy {
                    Image(systemName: "doc.on.doc")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                Text(value)
                    .monospacedDigit()
                    .lineLimit(1)
                    .foregroundStyle(valueColor ?? .primary)
            }
            .font(.callout)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help(copied ? "Copied" : (canCopy ? "Click to copy \(label)" : value))
    }
}
