import Foundation

enum MenuBarDisplay: String, CaseIterable, Identifiable {
    case iconOnly = "Icon only"
    case rssi = "RSSI"
    case snr = "SNR"
    case txRate = "Tx Rate"

    var id: String { rawValue }
}

@Observable
final class AppSettings {
    private let defaults: UserDefaults

    var pollingInterval: Double {
        didSet { defaults.set(pollingInterval, forKey: "pollingInterval") }
    }
    var rssiThreshold: Int {
        didSet { defaults.set(rssiThreshold, forKey: "rssiThreshold") }
    }
    var notifyOnWeakSignal: Bool {
        didSet { defaults.set(notifyOnWeakSignal, forKey: "notifyOnWeakSignal") }
    }
    var notifyOnDisconnect: Bool {
        didSet { defaults.set(notifyOnDisconnect, forKey: "notifyOnDisconnect") }
    }
    var notifyOnRoaming: Bool {
        didSet { defaults.set(notifyOnRoaming, forKey: "notifyOnRoaming") }
    }
    var menuBarDisplay: MenuBarDisplay {
        didSet { defaults.set(menuBarDisplay.rawValue, forKey: "menuBarDisplay") }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let initial: [String: Any] = [
            "pollingInterval": 2.0,
            "rssiThreshold": -75,
            "notifyOnWeakSignal": true,
            "notifyOnDisconnect": true,
            "notifyOnRoaming": false,
            "menuBarDisplay": MenuBarDisplay.iconOnly.rawValue,
        ]
        defaults.register(defaults: initial)

        pollingInterval = defaults.double(forKey: "pollingInterval")
        rssiThreshold = defaults.integer(forKey: "rssiThreshold")
        notifyOnWeakSignal = defaults.bool(forKey: "notifyOnWeakSignal")
        notifyOnDisconnect = defaults.bool(forKey: "notifyOnDisconnect")
        notifyOnRoaming = defaults.bool(forKey: "notifyOnRoaming")
        let rawDisplay = defaults.string(forKey: "menuBarDisplay") ?? MenuBarDisplay.iconOnly.rawValue
        menuBarDisplay = MenuBarDisplay(rawValue: rawDisplay) ?? .iconOnly
    }
}
