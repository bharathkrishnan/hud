import Foundation
import Testing
@testable import HUD

@Test func prefixLookupUsesMostSpecificPublicAssignment() {
    let registry = VendorRegistry(table: "001122\tLarge\n0011223\tMedium\n0011223AB\tSmall\n")
    #expect(registry.lookup("00:11:22:3a:b0:00") == "Small")
    #expect(registry.lookup("00:11:22:30:00:00") == "Medium")
    #expect(registry.lookup("00:11:22:40:00:00") == "Large")
    #expect(registry.lookup(nil) == nil)
    #expect(registry.lookup("00:11:22") == nil)
    let privateTable = VendorRegistry(table: "021122\tLocal\n011122\tMulticast\n")
    #expect(privateTable.lookup("02:11:22:00:00:01") == nil)
    #expect(privateTable.lookup("01:11:22:00:00:01") == nil)
    #expect(VendorRegistry.shared.lookup("00:00:01:00:00:01") == "XEROX CORPORATION")
}

private func wps(_ values: [UInt8]) -> [UInt8] {
    [221, UInt8(values.count + 4), 0, 0x50, 0xf2, 4] + values
}

@Test func readsFragmentedWPSIdentity() {
    let first = wps([0x10, 0x21, 0, 3, 65, 66, 67, 0x10, 0x23, 0])
    let second = wps([3, 88, 89, 90, 0x10, 0x24, 0, 2, 52, 50])
    let fields = WPSIdentity(elements: Data(first + [1, 1, 0] + second))
    #expect(fields.manufacturer == "ABC")
    #expect(fields.model == "XYZ")
    #expect(fields.number == "42")
}

@Test func ignoresTruncatedUnrelatedAndInvalidFields() {
    let full = wps([0x10, 0x23, 0, 1, 65])
    for end in 0..<full.count {
        #expect(WPSIdentity(elements: Data(full.prefix(end))).model == nil)
    }
    #expect(WPSIdentity(elements: Data(wps([0x10, 0x23, 255, 255]))).model == nil)
    #expect(WPSIdentity(elements: Data(wps([0x10, 0x23, 0, 1, 255]))).model == nil)
    var unrelated = full
    unrelated[5] = 1
    #expect(WPSIdentity(elements: Data(unrelated)).model == nil)
}

@Test func guestVendorRequiresUniqueObservedRadio() {
    let registry = VendorRegistry(table: "001122\tExample\n")
    func radio(_ address: String, _ name: String = "Home", _ channel: Int = 36, _ rssi: Int = -50) -> NearbyNetwork {
        NearbyNetwork(ssid: name, bssid: address, rssi: rssi, channelNumber: channel,
                      channelBand: .band5GHz, security: "WPA3")
    }
    let guest = radio("02:11:22:33:44:08", "Visitors")
    func inferred(_ peers: [NearbyNetwork]) -> String? {
        let observed = Dictionary(uniqueKeysWithValues: peers.compactMap { point in
            point.bssid.map { ($0, point) }
        })
        return registry.inferredOrganization(for: guest, among: observed)
    }
    let direct = radio("00:11:22:33:44:08")
    #expect(inferred([]) == nil)
    #expect(inferred([direct]) == "Example")
    #expect(inferred([radio("00:11:22:33:44:09")]) == "Example")
    #expect(inferred([radio("00:11:22:33:44:0b")]) == "Example")
    #expect(inferred([direct, radio("00:11:22:33:44:09")]) == nil)
    #expect(inferred([radio("00:11:22:33:44:0c")]) == nil)
    #expect(inferred([radio("00:11:22:33:44:08", "Visitors")]) == nil)
    #expect(inferred([radio("00:11:22:33:44:08", "Home", 40)]) == nil)
    #expect(inferred([radio("00:11:22:33:44:08", "Home", 36, -70)]) == nil)
}
