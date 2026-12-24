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
