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
