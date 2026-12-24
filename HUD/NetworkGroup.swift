import Foundation

struct NetworkGroup: Identifiable {
    enum ID: Hashable {
        case named(Data)
        case hidden(UUID)
    }

    let id: ID
    let strongest: NearbyNetwork
    let points: [NearbyNetwork]
    let bands: String
    let sharedSecurity: String?

    static func group(_ results: [NearbyNetwork]) -> [NetworkGroup] {
        // Keep byte-distinct names separate even when Unicode considers them equivalent.
        let buckets = Dictionary(grouping: results) { point in
            point.ssid.map { ID.named(Data($0.utf8)) } ?? .hidden(point.id)
        }
        return buckets.compactMap { id, points -> NetworkGroup? in
            let sorted = points.sorted {
                if $0.rssi != $1.rssi { return $0.rssi > $1.rssi }
                return ($0.bssid ?? "") < ($1.bssid ?? "")
            }
            guard let strongest = sorted.first else { return nil }
            let bands = Set(points.map { $0.channelBand.displayName }).sorted().joined(separator: " / ")
            let security = points.allSatisfy { $0.security == strongest.security }
                ? strongest.security : nil
            return NetworkGroup(id: id, strongest: strongest, points: sorted,
                                bands: bands, sharedSecurity: security)
        }.sorted {
            if $0.strongest.rssi != $1.strongest.rssi {
                return $0.strongest.rssi > $1.strongest.rssi
            }
            return ($0.strongest.ssid ?? "") < ($1.strongest.ssid ?? "")
        }
    }

    func headerPoint(current: String?) -> NearbyNetwork {
        guard let current else { return strongest }
        return points.first { $0.bssid == current } ?? strongest
    }

    func contains(_ current: String?) -> Bool {
        guard let current else { return false }
        return points.contains { $0.bssid == current }
    }
}

extension Array {
    func pinFirst(where matches: (Element) -> Bool) -> Self {
        guard let index = firstIndex(where: matches), index != 0 else { return self }
        var ordered = self
        let pinned = ordered.remove(at: index)
        ordered.insert(pinned, at: 0)
        return ordered
    }
}

@Observable
final class AccessPointAliases {
    private let defaults: UserDefaults
    private let key = "accessPointAliases"
    private var names: [String: String]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        names = defaults.dictionary(forKey: key) as? [String: String] ?? [:]
    }

    subscript(address: String) -> String? {
        get { names[address] }
        set {
            let name = newValue?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            names[address] = name.isEmpty ? nil : name
            defaults.set(names, forKey: key)
        }
    }
}
