import Foundation
import SystemConfiguration

enum NetworkUtilities {
    // Match the Wi-Fi service even when Ethernet or a VPN owns the default route.
    static func ipv4(for name: String) -> (address: String, router: String) {
        guard let store = SCDynamicStoreCreate(nil, "HUD" as CFString, nil, nil),
              let services = SCDynamicStoreCopyMultiple(
                store, nil, ["State:/Network/Service/[^/]+/IPv4"] as CFArray
              ) as? [String: [String: Any]] else { return ("—", "—") }
        return addresses(for: name, in: services)
    }

    static func addresses(for name: String, in services: [String: [String: Any]]) -> (String, String) {
        for service in services.values where service["InterfaceName"] as? String == name {
            let addresses = service["Addresses"] as? [String]
            return (addresses?.first ?? "—", service["Router"] as? String ?? "—")
        }
        return ("—", "—")
    }
}
