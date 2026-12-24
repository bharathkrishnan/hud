import SwiftUI
import CoreLocation

enum PopoverTab: String, CaseIterable {
    case status = "Status"
    case networks = "Networks"
    case history = "History"
}

struct WiFiPopoverView: View {
    var monitor: WiFiMonitor
    @State private var selectedTab: PopoverTab = .status
    @State private var showSettings = false

    private var accessPoint: String? {
        monitor.scanner.friendlyName(for: monitor.data.bssid)
    }

    private var quality: SignalQuality {
        SignalQuality(rssi: monitor.data.rssi, connected: monitor.data.isConnected)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Tab picker
            Picker("", selection: $selectedTab) {
                ForEach(PopoverTab.allCases, id: \.self) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)

            // Tab content
            if showSettings {
                SettingsView(settings: monitor.settings) {
                    showSettings = false
                    monitor.restartPolling()
                }
            } else {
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
                    SignalHistoryView(history: monitor.signalHistory)
                }
            }

            Divider()
            footerSection
        }
        .padding(16)
        .frame(width: 360)
        .onAppear { monitor.isPopoverVisible = true }
        .onDisappear { monitor.isPopoverVisible = false }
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
            Text("To see Wi-Fi names and nearby networks, enable HUD in System Settings → Privacy & Security → Location Services.")
                .font(.caption)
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
                HStack {
                    Text("Latency")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(String(format: "%.1f ms", latency))
                        .monospacedDigit()
                        .foregroundStyle(LatencyMonitor.color(for: latency))
                }
                .font(.callout)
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
                InfoRow(label: "Access Point", value: accessPoint).lineLimit(1).help(accessPoint)
            }
            InfoRow(label: "BSSID", value: monitor.data.bssid ?? "N/A")
            InfoRow(label: "Local IP", value: monitor.data.localIP)
            InfoRow(label: "Gateway", value: monitor.data.gateway)
        }
    }

    // MARK: - Footer

    private var footerSection: some View {
        HStack {
            Button {
                showSettings.toggle()
            } label: {
                Image(systemName: "gear")
            }
            .buttonStyle(.plain)
            Spacer()
            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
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
    var body: some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .monospacedDigit()
        }
        .font(.callout)
    }
}
