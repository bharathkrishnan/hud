import SwiftUI
import CoreWLAN

struct NearbyNetworksView: View {
    var scanner: NetworkScanner
    var currentChannel: Int
    var currentBand: CWChannelBand

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header with scan button
            HStack {
                Text("Nearby Networks")
                    .font(.headline)
                Spacer()
                if scanner.scanState == .scanning {
                    Text("Scanning…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Button("Scan") {
                        scanner.scan(currentChannel: currentChannel, currentBand: currentBand)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
            }

            // Error state
            if case .error(let message) = scanner.scanState {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            // Network list + chart in a single scrollable area
            if !scanner.networks.isEmpty {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(scanner.networks) { network in
                            NetworkRow(network: network)
                        }

                        Divider()
                            .padding(.vertical, 4)

                        // Channel chart
                        if let analysis = scanner.analysis {
                            ChannelChartView(analysis: analysis)
                        }
                    }
                }
                .frame(height: 360)
            } else if scanner.scanState == .completed {
                Text("No networks found. Check Wi-Fi and Location Services, then scan again.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if scanner.scanState == .idle {
                Text("Tap Scan to discover nearby networks")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
            }

            // Last scan timestamp
            if let time = scanner.lastScanTime {
                Text("\(scanner.networks.count) found · Last scan \(time.formatted(date: .omitted, time: .standard))")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
    }
}

// MARK: - Network Row

private struct NetworkRow: View {
    let network: NearbyNetwork

    private var rssiColor: Color {
        SignalQuality(rssi: network.rssi, connected: true).color
    }

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(network.ssid)
                    .font(.callout)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(network.channelBand.displayName)
                    Text("Ch \(network.channelNumber)")
                    Text(network.security)
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
            Spacer()
            Text("\(network.rssi) dBm")
                .font(.caption)
                .monospacedDigit()
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(rssiColor.opacity(0.2))
                .foregroundStyle(rssiColor)
                .clipShape(RoundedRectangle(cornerRadius: 4))
        }
        .padding(.vertical, 3)
    }
}
