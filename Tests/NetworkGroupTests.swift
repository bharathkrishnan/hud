import CoreWLAN
import Foundation
import Testing
@testable import HUD

private func point(_ ssid: String?, _ address: String?, _ rssi: Int,
                   band: CWChannelBand = .band5GHz, security: String = "WPA3") -> NearbyNetwork {
    NearbyNetwork(ssid: ssid, bssid: address, rssi: rssi, channelNumber: band == .band5GHz ? 36 : 6,
                  channelBand: band, security: security)
}

@Test func groupingPreservesSignalOrderAndChannelCounts() throws {
    let points = [
        point("Home", "02:00:00:00:00:AB", -75, band: .band2GHz),
        point("Other", nil, -35),
        point("Home", "02:00:00:00:00:CD", -50),
        point("Home", nil, -60, security: "Open"),
    ]
    let groups = NetworkGroup.group(points)
    #expect(groups.count == 2)
    #expect(groups.first?.strongest.ssid == "Other")
    let current = try #require(NearbyNetwork.address("02:00:00:00:00:ab"))
    let home = try #require(groups.pinFirst { $0.contains(current) }.first)
    #expect(home.strongest.rssi == -50)
    #expect(home.sharedSecurity == nil)
    #expect(home.headerPoint(current: current).rssi == -75)
    #expect(home.headerPoint(current: nil).rssi == -50)
    #expect(home.headerPoint(current: "unmatched").rssi == -50)
    #expect(home.bands == "2.4 GHz / 5 GHz")
    #expect(home.points.map(\.rssi) == [-50, -60, -75])
    #expect(home.points.pinFirst { $0.bssid == current }.map(\.rssi) == [-75, -50, -60])
    #expect(!home.contains(nil))
    let analysis = ChannelAnalysis.analyze(networks: points, currentChannel: 6, currentBand: .band2GHz)
    #expect(analysis.channels.map(\.networkCount).sorted() == [1, 3])
}

@Test func groupIdentitySurvivesRescanWithoutMergingHiddenNames() throws {
    let first = NetworkGroup.group([point("Home", nil, -40), point("Home", nil, -60)])
    let next = NetworkGroup.group([point("Home", nil, -80), point("Home", nil, -50)])
    #expect(first.first?.sharedSecurity == "WPA3")
    #expect(try #require(first.first).id == next.first?.id)
    let names: [String?] = [nil, nil, "", "(Hidden)", "Home", "home", "é", "e\u{301}"]
    #expect(NetworkGroup.group(names.map { point($0, nil, -50) }).count == names.count)
    #expect(NearbyNetwork.address("02:00:00:00:00:00") == nil)
}

@Test func aliasesPersistOnlyForNamedAddresses() throws {
    let suite = "HUDTests.\(UUID())"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let address = "02:00:00:00:00:ab"
    let aliases = AccessPointAliases(defaults: defaults)
    aliases[address] = "  Upstairs  "
    let restored = AccessPointAliases(defaults: defaults)
    #expect(restored[address] == "Upstairs")
    #expect(restored["02:00:00:00:00:cd"] == nil)
    restored[address] = "  "
    #expect(AccessPointAliases(defaults: defaults)[address] == nil)
}

@Test func deepScanCombinesPassesAndUsesLatestReading() throws {
    let first = point("Home", "02:00:00:00:01:01", -38)
    let second = point("Home", "02:00:00:00:01:02", -60)
    let updated = point("Home", "02:00:00:00:01:01", -70)
    var scan = ScanResults()
    scan.merge([first, point(nil, nil, -50)])
    scan.merge([second])
    scan.merge([updated, point(nil, nil, -55)])
    #expect(scan.points.count == 3)
    #expect(scan.points.contains { $0.id == updated.id })
    #expect(scan.points.contains { $0.id == second.id })
    #expect(scan.points.first { $0.bssid == nil }?.rssi == -55)
    let analysis = ChannelAnalysis.analyze(networks: scan.points, currentChannel: 36, currentBand: .band5GHz)
    #expect(analysis.channels.first?.networkCount == 3)
}

@Test func suggestedPairsCanBeSplitRenamedAndReset() throws {
    let suite = "HUDTests.\(UUID())"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let store = DeviceAssignments(defaults: defaults)
    let high = point("Home", "02:00:00:00:01:08", -62)
    let low = point("Home", "02:00:00:00:01:0c", -56, band: .band2GHz)
    let other = point("Home", "02:00:00:00:02:0c", -40, band: .band2GHz)
    let group = try #require(NetworkGroup.group([high, low, other]).first)
    let devices = store.devices(in: group, current: high.bssid)
    #expect(devices.map { $0.points.count } == [2, 1])
    #expect(devices.first?.points.first?.id == high.id)
    #expect(devices.first?.title == "Suggested pair")
    store.assign([high, low], to: "")
    #expect(store.devices(in: group, current: nil).count == 3)
    store.assign([high], to: " Office ")
    store.assign([other], to: "Office")
    let restored = DeviceAssignments(defaults: defaults)
    let manual = restored.devices(in: group, current: nil)
    #expect(manual.first?.title == "Office")
    #expect(manual.first?.points.map(\.id) == [other.id, high.id])
    restored.assign(group.points, to: nil)
    #expect(restored.devices(in: group, current: high.bssid).first?.title == "Suggested pair")
}

@Test func suggestionsRequireMatchingSecurityAndComplementaryBands() throws {
    let suite = "HUDTests.\(UUID())"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let store = DeviceAssignments(defaults: defaults)
    let points = [
        point("Home", "02:00:00:00:01:08", -62),
        point("Home", "02:00:00:00:01:0c", -56, band: .band2GHz, security: "Open"),
        point("Home", "02:00:00:00:02:08", -42),
        point("Home", "02:00:00:00:02:0c", -45),
        point("Home", nil, -55),
    ]
    let group = try #require(NetworkGroup.group(points).first)
    #expect(store.devices(in: group, current: nil).count == points.count)
}

@MainActor
@Test func statusAndRoamingResolveSavedNamesWithoutAScan() throws {
    let suite = "HUDTests.\(UUID())"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let a = "02:00:00:00:01:ab"
    let b = "02:00:00:00:01:cd"
    let store = DeviceAssignments(defaults: defaults)
    store.assign([point("Example", a, -55), point("Example", b, -45)], to: "Office")
    let scanner = NetworkScanner(defaults: defaults)
    #expect(scanner.friendlyName(for: a.uppercased()) == "Office")
    #expect(scanner.friendlyName(for: nil) == nil)
    #expect(NotificationManager.roamingMessage(from: a, to: b, name: scanner.friendlyName) == "Switched radios on Office.")
    scanner.aliases[a] = "Desk"
    #expect(NotificationManager.roamingMessage(from: a, to: b, name: scanner.friendlyName) == "Roamed from Desk to Office.")
    scanner.aliases[a] = nil
    #expect(scanner.friendlyName(for: a) == "Office")
    scanner.devices.assign([point("Example", a, -50)], to: "")
    #expect(scanner.friendlyName(for: a) == nil)
}
