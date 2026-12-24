import SwiftUI
import Charts

struct SignalHistoryView: View {
    var history: SignalHistory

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
                VStack(alignment: .leading, spacing: 4) {
                    SectionHeader(title: "RSSI")
                    Chart(history.samples) { sample in
                        LineMark(
                            x: .value("Time", sample.timestamp),
                            y: .value("RSSI", sample.rssi)
                        )
                        .foregroundStyle(.blue)
                        .interpolationMethod(.catmullRom)
                    }
                    .chartYScale(domain: -100 ... -20)
                    .chartYAxisLabel("dBm")
                    .chartXAxis {
                        AxisMarks(values: .automatic) { _ in
                            AxisValueLabel(format: .dateTime.minute().second())
                            AxisGridLine()
                        }
                    }
                    .frame(height: 100)
                }

                // Latency chart
                let latencySamples = history.samples.filter { $0.latency != nil }
                if !latencySamples.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        SectionHeader(title: "Latency")
                        Chart(latencySamples) { sample in
                            LineMark(
                                x: .value("Time", sample.timestamp),
                                y: .value("Latency", sample.latency ?? 0)
                            )
                            .foregroundStyle(.orange)
                            .interpolationMethod(.catmullRom)
                        }
                        .chartYAxisLabel("ms")
                        .chartXAxis {
                            AxisMarks(values: .automatic) { _ in
                                AxisValueLabel(format: .dateTime.minute().second())
                                AxisGridLine()
                            }
                        }
                        .frame(height: 80)
                    }
                }

                Divider()

                // Stats
                HStack(spacing: 12) {
                    StatBadge(label: "Min", value: "\(history.rssiMin ?? 0) dBm", color: .red)
                    StatBadge(label: "Avg", value: "\(history.rssiAvg ?? 0) dBm", color: .yellow)
                    StatBadge(label: "Max", value: "\(history.rssiMax ?? 0) dBm", color: .green)
                }
            }
        }
    }
}

// MARK: - Stat Badge

private struct StatBadge: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}
