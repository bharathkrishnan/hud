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

    private static let nonDFS5GHz = [36, 40, 44, 48, 149, 153, 157, 161, 165]
    private static let dfs5GHz = [52, 56, 60, 64, 100, 104, 108, 112, 116, 120, 124, 128, 132, 136, 140, 144]
    private static let psc6GHz = [5, 21, 37, 53, 69, 85, 101, 117, 133, 149, 165, 181, 197, 213, 229]

    private static let blocks40MHz = [
        [36, 40], [44, 48], [52, 56], [60, 64],
        [100, 104], [108, 112], [116, 120], [124, 128],
        [132, 136], [140, 144], [149, 153], [157, 161],
    ]
    private static let blocks80MHz = [
        [36, 40, 44, 48], [52, 56, 60, 64],
        [100, 104, 108, 112], [116, 120, 124, 128],
        [132, 136, 140, 144], [149, 153, 157, 161],
    ]
    private static let blocks160MHz = [
        [36, 40, 44, 48, 52, 56, 60, 64],
        [100, 104, 108, 112, 116, 120, 124, 128],
    ]

    static func occupied5GHzChannels(primary: Int, width: CWChannelWidth) -> [Int] {
        let blocks: [[Int]]
        switch width {
        case .width40MHz: blocks = blocks40MHz
        case .width80MHz: blocks = blocks80MHz
        case .width160MHz: blocks = blocks160MHz
        default: return [primary]
        }
        return blocks.first(where: { $0.contains(primary) }) ?? [primary]
    }

    private static func interference24(for channel: Int, networks: [NearbyNetwork]) -> Double {
        var score: Double = 0
        for net in networks {
            let distance = abs(net.channelNumber - channel)
            if distance == 0 {
                score += 1.0
            } else if distance <= 4 {
                score += 0.5 * (1.0 - Double(distance) / 5.0)
            }
        }
        return score
    }

    private static func pscChannel(for channel: Int) -> Int {
        guard (1...233).contains(channel) else { return channel }
        return ((channel - 1) / 16) * 16 + 5
    }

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
            let mapped: [(channel: Int, score: Double)] = nonOverlapping.map { ch in
                (channel: ch, score: interference24(for: ch, networks: networks24))
            }
            let scores = mapped.sorted { a, b in
                a.score == b.score ? a.channel < b.channel : a.score < b.score
            }

            if let best = scores.first {
                if currentBand == .band2GHz {
                    let currentScore = interference24(for: currentChannel, networks: networks24)
                    if !nonOverlapping.contains(currentChannel) {
                        recommendations.append(ChannelRecommendation(
                            bandName: "2.4 GHz",
                            recommendedChannel: best.channel,
                            reason: "Non-overlapping (avoids ch \(currentChannel) overlap)"
                        ))
                    } else if best.channel != currentChannel && best.score < currentScore {
                        recommendations.append(ChannelRecommendation(
                            bandName: "2.4 GHz",
                            recommendedChannel: best.channel,
                            reason: "Less interference than ch \(currentChannel)"
                        ))
                    }
                } else {
                    recommendations.append(ChannelRecommendation(
                        bandName: "2.4 GHz",
                        recommendedChannel: best.channel,
                        reason: "Least congested option"
                    ))
                }
            }
        }

        // 5 GHz recommendation (accounting for channel width bonding, preferring non-DFS)
        let networks5 = networks.filter { $0.channelBand == .band5GHz }
        if !networks5.isEmpty {
            var occupancy: [Int: Int] = [:]
            for net in networks5 {
                for ch in occupied5GHzChannels(primary: net.channelNumber, width: net.channelWidth) {
                    occupancy[ch, default: 0] += 1
                }
            }

            let freeNonDFS = nonDFS5GHz.first { occupancy[$0, default: 0] == 0 }
            let freeDFS = dfs5GHz.first { occupancy[$0, default: 0] == 0 }
            let currentOccupancy = occupancy[currentChannel, default: 0]
            let currentIsNonDFS = nonDFS5GHz.contains(currentChannel)

            // If already on a 5 GHz non-DFS channel with no competing neighbors (<= 1 includes own AP), no switch needed.
            let alreadyOptimal = currentBand == .band5GHz && currentIsNonDFS && currentOccupancy <= 1

            if !alreadyOptimal {
                if let free = freeNonDFS {
                    recommendations.append(ChannelRecommendation(
                        bandName: "5 GHz",
                        recommendedChannel: free,
                        reason: "No networks detected"
                    ))
                } else if let free = freeDFS {
                    recommendations.append(ChannelRecommendation(
                        bandName: "5 GHz",
                        recommendedChannel: free,
                        reason: "No networks detected (DFS)"
                    ))
                } else {
                    let all5GHz = nonDFS5GHz + dfs5GHz
                    let best = all5GHz.min { a, b in
                        let ca = occupancy[a, default: 0]
                        let cb = occupancy[b, default: 0]
                        if ca != cb { return ca < cb }
                        let aNonDFS = nonDFS5GHz.contains(a)
                        let bNonDFS = nonDFS5GHz.contains(b)
                        if aNonDFS != bNonDFS { return aNonDFS }
                        return a < b
                    }
                    if let bestCh = best {
                        let bestCount = occupancy[bestCh, default: 0]
                        if currentBand == .band5GHz && bestCh != currentChannel && bestCount < currentOccupancy {
                            recommendations.append(ChannelRecommendation(
                                bandName: "5 GHz",
                                recommendedChannel: bestCh,
                                reason: "\(bestCount) vs \(currentOccupancy) on ch \(currentChannel)"
                            ))
                        } else if currentBand != .band5GHz {
                            recommendations.append(ChannelRecommendation(
                                bandName: "5 GHz",
                                recommendedChannel: bestCh,
                                reason: "Least congested option"
                            ))
                        }
                    }
                }
            }
        }

        // 6 GHz recommendation (Preferred Scanning Channels)
        let networks6 = networks.filter { $0.channelBand == .band6GHz }
        if !networks6.isEmpty {
            var pscCounts: [Int: Int] = [:]
            for net in networks6 {
                pscCounts[pscChannel(for: net.channelNumber), default: 0] += 1
            }
            let currentPSC = pscChannel(for: currentChannel)
            let currentCount = pscCounts[currentPSC, default: 0]
            let alreadyOptimal = currentBand == .band6GHz && currentCount <= 1

            if !alreadyOptimal {
                if let free = psc6GHz.first(where: { pscCounts[$0, default: 0] == 0 }) {
                    recommendations.append(ChannelRecommendation(
                        bandName: "6 GHz",
                        recommendedChannel: free,
                        reason: "No networks detected (PSC)"
                    ))
                } else if let bestCh = psc6GHz.min(by: { pscCounts[$0, default: 0] < pscCounts[$1, default: 0] }) {
                    let bestCount = pscCounts[bestCh, default: 0]
                    if currentBand == .band6GHz && bestCh != currentPSC && bestCount < currentCount {
                        recommendations.append(ChannelRecommendation(
                            bandName: "6 GHz",
                            recommendedChannel: bestCh,
                            reason: "\(bestCount) vs \(currentCount) on ch \(currentPSC)"
                        ))
                    } else if currentBand != .band6GHz {
                        recommendations.append(ChannelRecommendation(
                            bandName: "6 GHz",
                            recommendedChannel: bestCh,
                            reason: "Least congested PSC"
                        ))
                    }
                }
            }
        }

        return ChannelAnalysis(channels: allChannels, recommendations: recommendations)
    }
}
