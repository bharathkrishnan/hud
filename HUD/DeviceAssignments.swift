import CoreWLAN
import Foundation

struct RadioDevice: Identifiable {
    enum ID: Hashable {
        case named(String)
        case suggested(String)
        case individual(UUID)
    }
    let id: ID
    let points: [NearbyNetwork]

    var title: String {
        switch id {
        case .named(let name): name
        case .suggested: "Suggested pair"
        case .individual: "Single radio"
        }
    }
}

@Observable
final class DeviceAssignments {
    private let defaults: UserDefaults
    private let key = "radioDeviceNames"
    // Missing means automatic. An empty value explicitly opts out of pairing.
    private var names: [String: String]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        names = defaults.dictionary(forKey: key) as? [String: String] ?? [:]
    }

    func name(for address: String) -> String? {
        guard let name = names[address], !name.isEmpty else { return nil }
        return name
    }

    func assign(_ points: [NearbyNetwork], to name: String?) {
        let value = name?.trimmingCharacters(in: .whitespacesAndNewlines)
        for point in points {
            if let address = point.bssid { names[address] = value }
        }
        defaults.set(names, forKey: key)
    }

    func devices(in group: NetworkGroup, current: String?) -> [RadioDevice] {
        let ordered = group.points.pinFirst { current != nil && $0.bssid == current }
        var ids: [String: RadioDevice.ID] = [:]
        var lowBand: [String: String] = [:]
        for point in ordered where point.channelBand == .band2GHz {
            if let address = point.bssid { lowBand[address] = point.security }
        }
        for point in ordered {
            guard let address = point.bssid, let name = names[address], !name.isEmpty else { continue }
            ids[address] = .named(name)
        }
        // A matching suffix pattern is a hint only. Never infer across SSIDs or security modes.
        for point in ordered where point.channelBand == .band5GHz {
            guard let address = point.bssid, names[address] == nil,
                  let last = UInt8(address.suffix(2), radix: 16), last <= 251 else { continue }
            let sibling = String(address.dropLast(2)) + String(format: "%02x", last + 4)
            guard names[sibling] == nil, lowBand[sibling] == point.security else { continue }
            ids[address] = .suggested(address)
            ids[sibling] = .suggested(address)
        }
        var order: [RadioDevice.ID] = []
        var buckets: [RadioDevice.ID: [NearbyNetwork]] = [:]
        for point in ordered {
            let id = point.bssid.flatMap { ids[$0] } ?? .individual(point.id)
            if buckets[id] == nil { order.append(id) }
            buckets[id, default: []].append(point)
        }
        return order.map { RadioDevice(id: $0, points: buckets[$0, default: []]) }
    }
}
