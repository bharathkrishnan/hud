import Foundation
import CoreWLAN

struct ChannelCongestion: Identifiable {
    let id = UUID()
    let channelNumber: Int
    let band: CWChannelBand
    var networkCount: Int
    var isCurrentChannel: Bool
}

struct ChannelRecommendation: Identifiable {
    let id = UUID()
    let bandName: String
    let recommendedChannel: Int
    let reason: String
}

struct ChannelAnalysis {
    let channels: [ChannelCongestion]
    let recommendations: [ChannelRecommendation]

    static func analyze(
        networks: [NearbyNetwork],
        currentChannel: Int,
        currentBand: CWChannelBand
    ) -> ChannelAnalysis {
        var congestionMap: [String: ChannelCongestion] = [:]

        for network in networks {
            let key = "\(network.channelBand.rawValue)-\(network.channelNumber)"
            if congestionMap[key] != nil {
                congestionMap[key]!.networkCount += 1
            } else {
                congestionMap[key] = ChannelCongestion(
                    channelNumber: network.channelNumber,
                    band: network.channelBand,
                    networkCount: 1,
                    isCurrentChannel: network.channelNumber == currentChannel
                        && network.channelBand == currentBand
                )
            }
        }

        let allChannels = congestionMap.values.sorted {
            if $0.band != $1.band { return $0.band.rawValue < $1.band.rawValue }
            return $0.channelNumber < $1.channelNumber
        }

        var recommendations: [ChannelRecommendation] = []

        // 2.4 GHz recommendation
        let networks24 = networks.filter { $0.channelBand == .band2GHz }
        if !networks24.isEmpty {
            let nonOverlapping = [1, 6, 11]
            var scores: [(channel: Int, score: Double)] = []
            for ch in nonOverlapping {
                var score: Double = 0
                for net in networks24 {
                    let distance = abs(net.channelNumber - ch)
                    if distance == 0 {
                        score += 1.0
                    } else if distance <= 2 {
                        score += 0.5 * (1.0 - Double(distance) / 3.0)
                    }
                }
                scores.append((ch, score))
            }
            scores.sort { $0.score < $1.score }
            if let best = scores.first {
                let currentScore = scores.first(where: {
                    $0.channel == currentChannel
                })?.score ?? 0
                if currentBand == .band2GHz && best.channel != currentChannel
                    && best.score < currentScore
                {
                    recommendations.append(ChannelRecommendation(
                        bandName: "2.4 GHz",
                        recommendedChannel: best.channel,
                        reason: "Less interference than ch \(currentChannel)"
                    ))
                } else if currentBand != .band2GHz {
                    recommendations.append(ChannelRecommendation(
                        bandName: "2.4 GHz",
                        recommendedChannel: best.channel,
                        reason: "Least congested option"
                    ))
                }
            }
        }

        // 5 GHz recommendation
        let networks5 = networks.filter { $0.channelBand == .band5GHz }
        if !networks5.isEmpty {
            var channelCounts: [Int: Int] = [:]
            for net in networks5 {
                channelCounts[net.channelNumber, default: 0] += 1
            }
            let usedChannels = Set(networks5.map(\.channelNumber))
            let common5GHz = [36, 40, 44, 48, 52, 56, 60, 64, 100, 104, 108, 112, 116, 120, 124,
                128, 132, 136, 140, 144, 149, 153, 157, 161, 165]
            let freeChannels = common5GHz.filter { !usedChannels.contains($0) }

            if let free = freeChannels.first {
                recommendations.append(ChannelRecommendation(
                    bandName: "5 GHz",
                    recommendedChannel: free,
                    reason: "No nearby APs detected"
                ))
            } else if let (bestCh, bestCount) = channelCounts.min(by: { $0.value < $1.value }) {
                let currentCount = channelCounts[currentChannel] ?? 0
                if currentBand == .band5GHz && bestCh != currentChannel && bestCount < currentCount
                {
                    recommendations.append(ChannelRecommendation(
                        bandName: "5 GHz",
                        recommendedChannel: bestCh,
                        reason: "\(bestCount) AP(s) vs \(currentCount) on ch \(currentChannel)"
                    ))
                }
            }
        }

        return ChannelAnalysis(channels: allChannels, recommendations: recommendations)
    }
}
