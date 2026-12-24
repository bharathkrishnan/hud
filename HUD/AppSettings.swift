import Foundation

@Observable
final class AppSettings {
    var pollingInterval: Double {
        didSet { UserDefaults.standard.set(pollingInterval, forKey: "pollingInterval") }
    }
    var rssiThreshold: Int {
        didSet { UserDefaults.standard.set(rssiThreshold, forKey: "rssiThreshold") }
    }
    var notifyOnWeakSignal: Bool {
        didSet { UserDefaults.standard.set(notifyOnWeakSignal, forKey: "notifyOnWeakSignal") }
    }
    var notifyOnDisconnect: Bool {
        didSet { UserDefaults.standard.set(notifyOnDisconnect, forKey: "notifyOnDisconnect") }
    }
    var notifyOnRoaming: Bool {
        didSet { UserDefaults.standard.set(notifyOnRoaming, forKey: "notifyOnRoaming") }
    }

    init() {
        let defaults: [String: Any] = [
            "pollingInterval": 2.0,
            "rssiThreshold": -75,
            "notifyOnWeakSignal": true,
            "notifyOnDisconnect": true,
            "notifyOnRoaming": false,
        ]
        UserDefaults.standard.register(defaults: defaults)

        pollingInterval = UserDefaults.standard.double(forKey: "pollingInterval")
        rssiThreshold = UserDefaults.standard.integer(forKey: "rssiThreshold")
        notifyOnWeakSignal = UserDefaults.standard.bool(forKey: "notifyOnWeakSignal")
        notifyOnDisconnect = UserDefaults.standard.bool(forKey: "notifyOnDisconnect")
        notifyOnRoaming = UserDefaults.standard.bool(forKey: "notifyOnRoaming")
    }
}
