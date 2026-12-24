import CoreWLAN
import Foundation

struct RadioDetails {
    let organization: String?
    var inferredOrganization: String?
    let advertised: WPSIdentity
    let standard: String?
    let width: String?

    init(_ network: CWNetwork) {
        organization = VendorRegistry.shared.lookup(network.bssid)
        advertised = WPSIdentity(elements: network.informationElementData)
        let modes: [CWPHYMode] = [.mode11be, .mode11ax, .mode11ac, .mode11n, .mode11g, .mode11a, .mode11b]
        standard = modes.first(where: network.supportsPHYMode)?.displayName
        let channelWidth = network.wlanChannel?.channelWidth ?? .widthUnknown
        width = channelWidth == .widthUnknown ? nil : channelWidth.displayName
    }
}

struct VendorRegistry {
    // Loaded once on the scan worker. No network identifiers leave the Mac.
    static let shared: Self = {
        #if SWIFT_PACKAGE
        let bundle = Bundle.module
        #else
        let bundle = Bundle.main
        #endif
        guard let url = bundle.url(forResource: "vendors", withExtension: "tsv"),
              let text = try? String(contentsOf: url, encoding: .utf8) else {
            return Self(table: "")
        }
        return Self(table: text)
    }()

    private let entries: [Substring: Substring]

    init(table: String) {
        var entries: [Substring: Substring] = [:]
        table.enumerateLines { line, _ in
            guard let separator = line.firstIndex(of: "\t") else { return }
            entries[line[..<separator]] = line[line.index(after: separator)...]
        }
        self.entries = entries
    }

    // Virtual BSSIDs can set the local bit and vary the low two radio address bits.
    // Require an independently observed public sibling. Never look up a guessed prefix alone.
    func inferredOrganization(for point: NearbyNetwork, among observed: [String: NearbyNetwork]) -> String? {
        guard let address = point.bssid, let first = UInt8(address.prefix(2), radix: 16),
              first & 3 == 2, let last = UInt8(address.suffix(2), radix: 16),
              point.channelBand != .bandUnknown, point.channelNumber > 0,
              (-127 ... -1).contains(point.rssi), point.ssid != nil else { return nil }

        let base = String(format: "%02x", first ^ 2) + address.dropFirst(2).dropLast(2)
        var match: NearbyNetwork?
        for offset: UInt8 in 0...3 {
            let candidate = base + String(format: "%02x", last ^ offset)
            guard let peer = observed[candidate], peer.ssid != nil, peer.ssid != point.ssid,
                  peer.channelBand == point.channelBand, peer.channelNumber == point.channelNumber,
                  (-127 ... -1).contains(peer.rssi), abs(peer.rssi - point.rssi) <= 6 else { continue }
            guard match == nil else { return nil }
            match = peer
        }
        return lookup(match?.bssid)
    }

    func lookup(_ address: String?) -> String? {
        guard let address = NearbyNetwork.address(address),
              let first = UInt8(address.prefix(2), radix: 16), first & 3 == 0 else { return nil }
        let hex = address.replacingOccurrences(of: ":", with: "").uppercased()
        // IEEE MA-S, MA-M and MA-L, in descending order of specificity.
        for length in [9, 7, 6] {
            if let name = entries[hex.prefix(length)] { return String(name) }
        }
        return nil
    }
}

struct WPSIdentity {
    private(set) var manufacturer: String?
    private(set) var model: String?
    private(set) var number: String?

    init(elements: Data?) {
        guard let elements else { return }
        var payload = [UInt8]()
        var rest = elements[...]
        // WPS may be split across several vendor-specific information elements.
        while rest.count >= 2 {
            let kind = rest.removeFirst()
            let length = Int(rest.removeFirst())
            guard rest.count >= length else { break }
            let element = rest.prefix(length)
            if kind == 221, element.starts(with: [0x00, 0x50, 0xf2, 0x04]) {
                payload.append(contentsOf: element.dropFirst(4))
            }
            rest = rest.dropFirst(length)
        }

        var bytes = payload[...]
        while bytes.count >= 4 {
            let tag = Int(bytes.removeFirst()) * 256 + Int(bytes.removeFirst())
            let length = Int(bytes.removeFirst()) * 256 + Int(bytes.removeFirst())
            guard bytes.count >= length else { break }
            let value = bytes.prefix(length)
            bytes = bytes.dropFirst(length)
            guard [0x1021, 0x1023, 0x1024].contains(tag), (1...64).contains(length),
                  let text = String(bytes: value, encoding: .utf8) else { continue }
            let clean = text.components(separatedBy: .controlCharacters).joined(separator: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !clean.isEmpty else { continue }
            switch tag {
            case 0x1021: manufacturer = clean
            case 0x1023: model = clean
            case 0x1024: number = clean
            default: break
            }
        }
    }
}
