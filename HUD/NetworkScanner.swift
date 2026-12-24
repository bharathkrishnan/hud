import Foundation
import CoreWLAN

enum ScanState: Equatable {
    case idle
    case scanning
    case completed
    case error(String)
}

struct ScanResults {
    private var known: [String: NearbyNetwork] = [:]
    private var anonymous: [NearbyNetwork] = []

    mutating func merge(_ pass: [NearbyNetwork]) {
        // Without an address we cannot tell if two passes saw the same radio.
        anonymous = pass.filter { $0.bssid == nil }
        for point in pass {
            if let address = point.bssid { known[address] = point }
        }
    }

    var points: [NearbyNetwork] {
        // Re-evaluate earlier guest readings when a later pass discovers the primary radio.
        known.values.map { point in
            var result = point
            if point.details?.organization == nil {
                result.details?.inferredOrganization = VendorRegistry.shared.inferredOrganization(
                    for: point, among: known)
            }
            return result
        } + anonymous
    }
}

@MainActor
@Observable
final class NetworkScanner {
    private(set) var scanState: ScanState = .idle
    private(set) var groups: [NetworkGroup] = []
    var expanded: Set<NetworkGroup.ID> = []
    let aliases: AccessPointAliases
    let devices: DeviceAssignments

    init(defaults: UserDefaults = .standard) {
        aliases = AccessPointAliases(defaults: defaults)
        devices = DeviceAssignments(defaults: defaults)
    }

    func friendlyName(for bssid: String?) -> String? {
        guard let address = NearbyNetwork.address(bssid) else { return nil }
        return aliases[address] ?? devices.name(for: address)
    }

    private(set) var analysis: ChannelAnalysis?
    private(set) var lastScanTime: Date?
    private(set) var pass = 0
    private(set) var deep = false
    @ObservationIgnored private var job: Task<Void, Never>?

    func stop() { job?.cancel() }

    func scan(currentChannel: Int, currentBand: CWChannelBand, deep: Bool = false) {
        guard job == nil else { return }
        scanState = .scanning
        self.deep = deep
        pass = 1
        job = Task {
            defer { job = nil }
            let start = ContinuousClock.now
            var results = ScanResults()
            var completed = 0
            var failure: String?
            for index in 0..<(deep ? 3 : 1) {
                // Space the starts, never overlapping a slow CoreWLAN call.
                if index > 0 {
                    try? await Task.sleep(until: start.advanced(by: .seconds(index * 6)), clock: .continuous)
                }
                if Task.isCancelled { break }
                pass = index + 1
                do {
                    let previous = results
                    let snapshot = try await Task.detached(priority: .userInitiated) {
                        guard let iface = CWWiFiClient.shared().interface(), iface.powerOn() else {
                            throw ScanError.wifiUnavailable
                        }
                        let found = try iface.scanForNetworks(withName: nil, includeHidden: false)
                        var merged = previous
                        merged.merge(found.map(NearbyNetwork.init(from:)))
                        let points = merged.points
                        let analysis = ChannelAnalysis.analyze(networks: points,
                            currentChannel: currentChannel, currentBand: currentBand)
                        return (merged, NetworkGroup.group(points), analysis)
                    }.value
                    if Task.isCancelled { break }
                    (results, groups, analysis) = snapshot
                    lastScanTime = Date()
                    completed += 1
                } catch {
                    failure = error.localizedDescription
                }
            }
            if Task.isCancelled {
                scanState = lastScanTime == nil ? .idle : .completed
            } else if let failure {
                scanState = .error(completed > 0 ? "Partial scan. " + failure : failure)
            } else {
                scanState = .completed
            }
        }
    }

    private enum ScanError: LocalizedError {
        case wifiUnavailable
        var errorDescription: String? { "Wi-Fi is off or unavailable." }
    }
}
