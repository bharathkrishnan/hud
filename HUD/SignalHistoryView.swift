import SwiftUI
import Charts

struct SignalHistoryView: View {
    var history: SignalHistory
    var rssiThreshold: Int
    @State private var selectedRSSITime: Date?
    @State private var selectedLatencyTime: Date?

    private func nearestSample(to date: Date?, in samples: [SignalSample]) -> SignalSample? {
        guard let date else { return nil }
        return samples.min { abs($0.timestamp.timeIntervalSince(date)) < abs($1.timestamp.timeIntervalSince(date)) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Signal History")
                .font(.headline)

            if history.samples.isEmpty {
                Text("Collecting data...")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 30)
            } else {
                // RSSI chart
                let activeRSSI = nearestSample(to: selectedRSSITime, in: history.samples)
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        SectionHeader(title: "RSSI")
                        Spacer()
                        if let activeRSSI {
                            Text("\(activeRSSI.rssi) dBm · \(activeRSSI.timestamp.formatted(date: .omitted, time: .standard))")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    Chart {
                        RuleMark(y: .value("Threshold", rssiThreshold))
                            .foregroundStyle(.red.opacity(0.45))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))

                        ForEach(history.samples) { sample in
                            LineMark(
                                x: .value("Time", sample.timestamp),
                                y: .value("RSSI", sample.rssi)
                            )
                            .foregroundStyle(.blue)
                            .interpolationMethod(.catmullRom)
                        }

                        if let activeRSSI {
                            RuleMark(x: .value("Selected", activeRSSI.timestamp))
                                .foregroundStyle(.secondary.opacity(0.4))
                            PointMark(
                                x: .value("Time", activeRSSI.timestamp),
                                y: .value("RSSI", activeRSSI.rssi)
                            )
                            .foregroundStyle(.blue)
                        }
                    }
                    .chartYScale(domain: -100 ... -20)
                    .chartYAxisLabel("dBm")
                    .chartXAxis {
                        AxisMarks(values: .automatic) { _ in
                            AxisValueLabel(format: .dateTime.minute().second())
                            AxisGridLine()
                        }
                    }
                    .chartXSelection(value: $selectedRSSITime)
                    .frame(height: 100)
                }

                // Latency chart
                let latencySamples = history.samples.filter { $0.latency != nil }
                if !latencySamples.isEmpty {
                    let activeLatency = nearestSample(to: selectedLatencyTime, in: latencySamples)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            SectionHeader(title: "Latency")
                            Spacer()
                            if let activeLatency, let ms = activeLatency.latency {
                                Text(String(format: "%.1f ms · %@", ms, activeLatency.timestamp.formatted(date: .omitted, time: .standard)))
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Chart {
                            ForEach(latencySamples) { sample in
                                LineMark(
                                    x: .value("Time", sample.timestamp),
                                    y: .value("Latency", sample.latency ?? 0)
                                )
                                .foregroundStyle(.orange)
                                .interpolationMethod(.catmullRom)
                            }

                            if let activeLatency, let ms = activeLatency.latency {
                                RuleMark(x: .value("Selected", activeLatency.timestamp))
                                    .foregroundStyle(.secondary.opacity(0.4))
                                PointMark(
                                    x: .value("Time", activeLatency.timestamp),
                                    y: .value("Latency", ms)
                                )
                                .foregroundStyle(.orange)
                            }
                        }
                        .chartYAxisLabel("ms")
                        .chartXAxis {
                            AxisMarks(values: .automatic) { _ in
                                AxisValueLabel(format: .dateTime.minute().second())
                                AxisGridLine()
                            }
                        }
                        .chartXSelection(value: $selectedLatencyTime)
                        .frame(height: 80)
                    }
                }

                Divider()

                // Stats
                HStack(spacing: 12) {
                    StatBadge(label: "Min", rssi: history.rssiMin)
                    StatBadge(label: "Avg", rssi: history.rssiAvg)
                    StatBadge(label: "Max", rssi: history.rssiMax)
                }
            }
        }
    }
}

// MARK: - Stat Badge

private struct StatBadge: View {
    let label: String
    let rssi: Int?

    private var quality: SignalQuality {
        guard let rssi else { return .disconnected }
        return SignalQuality(rssi: rssi, connected: true)
    }

    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 4) {
                Circle()
                    .fill(quality.color)
                    .frame(width: 6, height: 6)
                Text(label)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Text(rssi.map { "\($0) dBm" } ?? "—")
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .background(quality.color.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}
