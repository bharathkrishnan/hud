import Foundation
import CoreWLAN

enum ScanState: Equatable {
    case idle
    case scanning
    case completed
    case error(String)
}

@MainActor
@Observable
final class NetworkScanner {
    var scanState: ScanState = .idle
    var networks: [NearbyNetwork] = []
    var analysis: ChannelAnalysis?
    var lastScanTime: Date?

    func scan(currentChannel: Int, currentBand: CWChannelBand) {
        guard scanState != .scanning else { return }
        scanState = .scanning

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            do {
                guard let iface = CWWiFiClient.shared().interface() else {
                    DispatchQueue.main.async {
                        self?.scanState = .error("No WiFi interface found")
                    }
                    return
                }
                let results = try iface.scanForNetworks(withName: nil, includeHidden: false)
                let nearby = results.map { NearbyNetwork(from: $0) }.sorted()
                let channelAnalysis = ChannelAnalysis.analyze(
                    networks: nearby,
                    currentChannel: currentChannel,
                    currentBand: currentBand
                )
                DispatchQueue.main.async {
                    self?.networks = nearby
                    self?.analysis = channelAnalysis
                    self?.lastScanTime = Date()
                    self?.scanState = .completed
                }
            } catch {
                DispatchQueue.main.async {
                    self?.scanState = .error(error.localizedDescription)
                }
            }
        }
    }
}
