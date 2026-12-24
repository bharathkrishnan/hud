import Foundation
import CoreLocation

@MainActor
@Observable
final class WiFiMonitor: NSObject, @preconcurrency CLLocationManagerDelegate {
    var data = WiFiData()
    var isPopoverVisible = false {
        didSet {
            if oldValue != isPopoverVisible {
                restartPolling()
                // Immediately refresh at full fidelity when popover opens
                if isPopoverVisible { refresh() } else { clearLatency() }
            }
        }
    }

    let scanner = NetworkScanner()
    let signalHistory = SignalHistory()

    let notificationManager = NotificationManager()
    let settings = AppSettings()

    @ObservationIgnored private var refreshing = false
    @ObservationIgnored private var pendingRefresh = false
    @ObservationIgnored private var pingTask: Task<Void, Never>?
    private(set) var locationStatus: CLAuthorizationStatus = .notDetermined
    private let locationManager = CLLocationManager()
    @ObservationIgnored private var pollingTask: Task<Void, Never>?
    private let backgroundPollingInterval: Double = 30

    override init() {
        super.init()
        locationManager.delegate = self
        locationStatus = locationManager.authorizationStatus
        requestLocationPermission()
        notificationManager.requestPermission()
        refresh()
        startPolling()
    }

    isolated deinit {
        pollingTask?.cancel()
    }

    // MARK: - Location

    func requestLocationPermission() {
        switch locationManager.authorizationStatus {
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        default:
            break
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        locationStatus = manager.authorizationStatus
        refresh()
    }

    // MARK: - Polling

    private var activePollingInterval: Double {
        isPopoverVisible ? settings.pollingInterval : backgroundPollingInterval
    }

    private func startPolling() {
        let interval = max(1, activePollingInterval)
        pollingTask = Task { [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(interval)) }
                catch { return }
                self?.refresh()
            }
        }
    }

    func restartPolling() {
        pollingTask?.cancel()
        startPolling()
    }

    func refresh() {
        if refreshing {
            pendingRefresh = true
            return
        }
        refreshing = true
        Task {
            repeat {
                pendingRefresh = false
                let snapshot = await Task.detached(priority: .utility) { WiFiData.read() }.value
                apply(snapshot)
            } while pendingRefresh
            refreshing = false
        }
    }

    private func clearLatency() {
        pingTask?.cancel()
        pingTask = nil
        data.latency = nil
    }

    private func apply(_ snapshot: WiFiData) {
        if !snapshot.isConnected || snapshot.gateway != data.gateway ||
            snapshot.ssid != data.ssid || snapshot.bssid != data.bssid ||
            snapshot.localIP != data.localIP {
            clearLatency()
        }
        let previousLatency = data.latency
        data = snapshot
        data.latency = previousLatency
        notificationManager.evaluate(data: data, settings: settings, name: scanner.friendlyName)

        guard data.isConnected else {
            signalHistory.expire(at: Date())
            return
        }
        let id = signalHistory.addSample(rssi: data.rssi)
        guard isPopoverVisible, data.gateway != "—", pingTask == nil else { return }
        let gateway = data.gateway
        pingTask = Task { [weak self] in
            let result = await Task.detached(priority: .utility) {
                LatencyMonitor.runPing(gateway: gateway)
            }.value
            guard !Task.isCancelled, let self else { return }
            self.pingTask = nil
            self.data.latency = result
            if let result { self.signalHistory.recordLatency(result, for: id) }
        }
    }
}
