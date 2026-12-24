import Foundation

struct SignalSample: Identifiable {
    let id = UUID()
    let timestamp: Date
    let rssi: Int
    var latency: Double?
}

@Observable
final class SignalHistory {
    private(set) var samples: [SignalSample] = []

    func expire(at now: Date) {
        let cutoff = now.addingTimeInterval(-300)
        let count = samples.prefix { $0.timestamp < cutoff }.count
        if count > 0 { samples.removeFirst(count) }
    }

    func addSample(rssi: Int, at now: Date = Date()) -> UUID {
        expire(at: now)
        let sample = SignalSample(timestamp: now, rssi: rssi)
        samples.append(sample)
        return sample.id
    }

    func recordLatency(_ latency: Double, for id: UUID) {
        guard let index = samples.lastIndex(where: { $0.id == id }) else { return }
        samples[index].latency = latency
    }

    var rssiMin: Int? { samples.lazy.map(\.rssi).min() }
    var rssiMax: Int? { samples.lazy.map(\.rssi).max() }
    var rssiAvg: Int? {
        guard !samples.isEmpty else { return nil }
        return samples.reduce(0) { $0 + $1.rssi } / samples.count
    }
}
