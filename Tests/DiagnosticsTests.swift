import Foundation
import CoreWLAN
import Testing
@testable import HUD

@Test func historyUsesElapsedTime() {
    let history = SignalHistory()
    let now = Date()
    for second in 0...301 {
        _ = history.addSample(rssi: -60, at: now.addingTimeInterval(Double(second)))
    }
    #expect(history.samples.count == 301)
    #expect(history.samples.first?.timestamp == now.addingTimeInterval(1))
    history.expire(at: now.addingTimeInterval(602))
    #expect(history.samples.isEmpty)
}

@Test func pingOnlyUpdatesItsOwnSample() {
    let history = SignalHistory()
    let first = history.addSample(rssi: -70)
    _ = history.addSample(rssi: -50)
    history.recordLatency(8, for: first)
    #expect(history.samples.map(\.latency) == [8, nil])
    #expect(history.rssiAvg == -60)
}

@Test func wifiServiceCanDifferFromDefault() {
    let services: [String: [String: Any]] = [
        "ethernet": ["InterfaceName": "en0", "Router": "192.168.1.1"],
        "wifi": ["InterfaceName": "en2", "Addresses": ["10.0.0.2"], "Router": "10.0.0.1"],
    ]
    let (ip, router) = NetworkUtilities.addresses(for: "en2", in: services)
    #expect(ip == "10.0.0.2")
    #expect(router == "10.0.0.1")
    #expect(NetworkUtilities.addresses(for: "en3", in: services).1 == "—")
}

@Test func wifi7DisplayName() {
    #expect(CWPHYMode.mode11be.displayName == "802.11be (Wi-Fi 7)")
}

@Test func hiddenNetworkNameDoesNotMeanDisconnected() {
    var data = WiFiData()
    #expect(!data.isConnected)
    data.mode = .mode11ax
    #expect(data.isConnected)
    #expect(data.ssid == nil)
}

@Test func gaugeFillsFromBottom() {
    let bounds = CGRect(x: 0, y: 0, width: 16, height: 16)
    for (quality, rows) in [(SignalQuality.disconnected, 0), (.poor, 1), (.fair, 2),
                            (.good, 3), (.excellent, 4)] {
        let path = SignalGauge(level: quality.fillLevel).path(in: bounds)
        for row in 0..<4 {
            #expect(path.contains(CGPoint(x: 8, y: 14 - 4 * row)) == (row < rows))
        }
        #expect(path.contains(CGPoint(x: 0.8, y: 8)))
        #expect(!path.contains(CGPoint(x: 1, y: 1)))
    }
}

@Test func excellentMenuGaugeRetainsGap() {
    let path = SignalGauge(level: 1, gap: 1.2).path(in: CGRect(x: 0, y: 0, width: 16, height: 16))
    #expect(path.contains(CGPoint(x: 8, y: 8)))
    #expect(!path.contains(CGPoint(x: 2.2, y: 8)))
    #expect(path.contains(CGPoint(x: 0.8, y: 8)))
}

@Test func channelAnalysis24GHzRecommendsNonOverlappingFromOverlappingChannel() throws {
    let networks = [
        NearbyNetwork(ssid: "Mine", bssid: "02:00:00:00:00:01", rssi: -50, channelNumber: 3, channelBand: .band2GHz, security: "WPA3"),
        NearbyNetwork(ssid: "Neighbor", bssid: "02:00:00:00:00:02", rssi: -60, channelNumber: 1, channelBand: .band2GHz, security: "WPA2"),
    ]
    let analysis = ChannelAnalysis.analyze(networks: networks, currentChannel: 3, currentBand: .band2GHz)
    let rec = try #require(analysis.recommendations.first { $0.bandName == "2.4 GHz" })
    #expect([6, 11].contains(rec.recommendedChannel))
    #expect(rec.recommendedChannel == 11)
}

@Test func channelAnalysis5GHzPrefersNonDFSAndAccountsForChannelWidth() throws {
    let networks = [
        NearbyNetwork(ssid: "WideAP", bssid: "02:00:00:00:00:10", rssi: -55, channelNumber: 36,
                      channelBand: .band5GHz, channelWidth: .width80MHz, security: "WPA3"),
        NearbyNetwork(ssid: "BusyAP", bssid: "02:00:00:00:00:11", rssi: -60, channelNumber: 36,
                      channelBand: .band5GHz, channelWidth: .width80MHz, security: "WPA3"),
    ]
    // 80 MHz on ch 36 occupies 36, 40, 44, 48; next free non-DFS is 149 (not 40 or DFS 52).
    let analysis = ChannelAnalysis.analyze(networks: networks, currentChannel: 36, currentBand: .band5GHz)
    let rec = try #require(analysis.recommendations.first { $0.bandName == "5 GHz" })
    #expect(rec.recommendedChannel == 149)

    // When alone on a non-DFS channel, do not nag to switch.
    let solo = [
        NearbyNetwork(ssid: "Mine", bssid: "02:00:00:00:00:12", rssi: -50, channelNumber: 149,
                      channelBand: .band5GHz, channelWidth: .width80MHz, security: "WPA3"),
    ]
    let soloAnalysis = ChannelAnalysis.analyze(networks: solo, currentChannel: 149, currentBand: .band5GHz)
    #expect(soloAnalysis.recommendations.first { $0.bandName == "5 GHz" } == nil)
}

@Test func channelAnalysis6GHzRecommendsFreePSC() throws {
    let networks = [
        NearbyNetwork(ssid: "AP1", bssid: "02:00:00:00:00:20", rssi: -50, channelNumber: 5, channelBand: .band6GHz, security: "WPA3"),
        NearbyNetwork(ssid: "AP2", bssid: "02:00:00:00:00:21", rssi: -60, channelNumber: 5, channelBand: .band6GHz, security: "WPA3"),
    ]
    let analysis = ChannelAnalysis.analyze(networks: networks, currentChannel: 5, currentBand: .band6GHz)
    let rec = try #require(analysis.recommendations.first { $0.bandName == "6 GHz" })
    #expect(rec.recommendedChannel == 21)
}

@Test func notificationManagerWeakSignalHysteresis() throws {
    let suite = "HUDTests.\(UUID())"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let settings = AppSettings(defaults: defaults)
    settings.rssiThreshold = -75
    settings.notifyOnWeakSignal = true
    settings.notifyOnDisconnect = false
    settings.notifyOnRoaming = false

    var sent: [(String, String)] = []
    let manager = NotificationManager { title, body in sent.append((title, body)) }

    func sample(_ rssi: Int) -> WiFiData {
        var d = WiFiData()
        d.mode = .mode11ax
        d.ssid = "Home"
        d.bssid = "02:00:00:00:00:01"
        d.rssi = rssi
        return d
    }

    manager.evaluate(data: sample(-70), settings: settings, name: { _ in nil })
    #expect(sent.isEmpty)

    // Drops below threshold -> fires once
    manager.evaluate(data: sample(-76), settings: settings, name: { _ in nil })
    #expect(sent.count == 1)

    // Flaps just above threshold (-74 < -75 + 4) then back down -> does NOT re-fire
    manager.evaluate(data: sample(-74), settings: settings, name: { _ in nil })
    manager.evaluate(data: sample(-76), settings: settings, name: { _ in nil })
    #expect(sent.count == 1)

    // Recovers past hysteresis (-71 >= -75 + 4) then drops again -> re-fires
    manager.evaluate(data: sample(-71), settings: settings, name: { _ in nil })
    manager.evaluate(data: sample(-77), settings: settings, name: { _ in nil })
    #expect(sent.count == 2)
}

@Test func notificationManagerDisconnectReconnectAndRoaming() throws {
    let suite = "HUDTests.\(UUID())"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    let settings = AppSettings(defaults: defaults)
    settings.notifyOnWeakSignal = false
    settings.notifyOnDisconnect = true
    settings.notifyOnRoaming = true

    var sent: [(String, String)] = []
    let manager = NotificationManager { title, body in sent.append((title, body)) }

    var connected = WiFiData()
    connected.mode = .mode11ax
    connected.ssid = "Home"
    connected.bssid = "02:00:00:00:00:01"
    connected.rssi = -55

    manager.evaluate(data: connected, settings: settings, name: { _ in nil })
    #expect(sent.isEmpty)

    // Roam to second BSSID
    var roamed = connected
    roamed.bssid = "02:00:00:00:00:02"
    manager.evaluate(data: roamed, settings: settings, name: { $0 == "02:00:00:00:00:02" ? "Office" : "Living Room" })
    #expect(sent.last?.0 == "WiFi Roamed")
    #expect(sent.last?.1 == "Roamed from Living Room to Office.")

    // Disconnect
    manager.evaluate(data: WiFiData(), settings: settings, name: { _ in nil })
    #expect(sent.last?.0 == "WiFi Disconnected")

    // Reconnect
    manager.evaluate(data: connected, settings: settings, name: { _ in nil })
    #expect(sent.last?.0 == "WiFi Connected")
}

@Test func latencyMonitorParsesOutputAndRejectsInvalidGateway() async {
    let sample = "64 bytes from 192.168.1.1: icmp_seq=0 ttl=64 time=3.421 ms"
    #expect(LatencyMonitor.parseLatency(from: sample) == 3.421)
    #expect(LatencyMonitor.parseLatency(from: "Request timeout for icmp_seq 0") == nil)
    #expect(await LatencyMonitor.measure(gateway: "not-an-ip") == nil)
}

@Test func bundleIDMigrationCopiesLegacyPreferencesOnce() throws {
    let legacySuite = "HUDTests.legacy.\(UUID())"
    let currentSuite = "HUDTests.current.\(UUID())"
    let legacy = try #require(UserDefaults(suiteName: legacySuite))
    let current = try #require(UserDefaults(suiteName: currentSuite))
    defer {
        legacy.removePersistentDomain(forName: legacySuite)
        current.removePersistentDomain(forName: currentSuite)
    }

    legacy.set(5.0, forKey: "pollingInterval")
    legacy.set(["02:00:00:00:00:ab": "Office"], forKey: "accessPointAliases")
    current.set(-65, forKey: "rssiThreshold")
    legacy.set(-80, forKey: "rssiThreshold")

    BundleIDMigration.migrateIfNeeded(from: legacySuite, to: current, currentSuite: currentSuite)
    #expect(current.double(forKey: "pollingInterval") == 5.0)
    #expect((current.dictionary(forKey: "accessPointAliases") as? [String: String]) == ["02:00:00:00:00:ab": "Office"])
    #expect(current.integer(forKey: "rssiThreshold") == -65)
    #expect(current.bool(forKey: BundleIDMigration.completedKey))

    // Subsequent runs do not re-copy
    legacy.set(10.0, forKey: "pollingInterval")
    current.removeObject(forKey: "pollingInterval")
    BundleIDMigration.migrateIfNeeded(from: legacySuite, to: current, currentSuite: currentSuite)
    #expect(current.persistentDomain(forName: currentSuite)?["pollingInterval"] == nil)
}
