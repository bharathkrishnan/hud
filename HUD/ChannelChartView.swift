import SwiftUI
import Charts
import CoreWLAN

struct ChannelChartView: View {
    let analysis: ChannelAnalysis

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "Channel Congestion")

            Chart(analysis.channels) { channel in
                BarMark(
                    x: .value("Channel", "\(channel.channelNumber)"),
                    y: .value("Networks", channel.networkCount)
                )
                .foregroundStyle(by: .value("Band", channel.band.displayName))
                .position(by: .value("Band", channel.band.displayName))
                .opacity(channel.isCurrentChannel ? 1.0 : 0.6)
            }
            .chartForegroundStyleScale(["2.4 GHz": Color.blue, "5 GHz": .green, "6 GHz": .purple, "Unknown": .gray])
            .chartYAxisLabel("BSSIDs")
            .frame(height: 120)

            if !analysis.recommendations.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(analysis.recommendations) { rec in
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.right.circle.fill")
                                .foregroundStyle(.blue)
                                .font(.caption)
                            Text("\(rec.bandName): Use ch \(rec.recommendedChannel)")
                                .font(.caption)
                                .fontWeight(.medium)
                            Text("— \(rec.reason)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }
            }
        }
    }
}
