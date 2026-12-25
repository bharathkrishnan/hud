import SwiftUI
import CoreWLAN

struct NearbyNetworksView: View {
    @AppStorage("groupRadios") private var groupRadios = false
    var scanner: NetworkScanner
    var currentBSSID: String?
    var currentChannel: Int
    var currentBand: CWChannelBand

    var body: some View {
        let current = NearbyNetwork.address(currentBSSID)
        let groups = scanner.groups.pinFirst { $0.contains(current) }
        VStack(alignment: .leading, spacing: 12) {
            // Header with scan button
            HStack {
                Text("Nearby Networks")
                    .font(.headline)
                Spacer()
                if scanner.scanState == .scanning {
                    Text(scanner.deep ? "Pass \(scanner.pass) of 3" : "Scanning…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ProgressView()
                        .controlSize(.small)
                    if scanner.deep {
                        Button("Stop") { scanner.stop() }.controlSize(.small)
                    }
                } else {
                    Button("Deep Scan") {
                        scanner.scan(currentChannel: currentChannel, currentBand: currentBand, deep: true)
                    }
                    .controlSize(.small)
                    .help("Merge three scans over about 15 seconds")
                    Button("Scan") {
                        scanner.scan(currentChannel: currentChannel, currentBand: currentBand)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    .keyboardShortcut("r", modifiers: .command)
                    .help("Scan nearby networks (⌘R)")
                }
            }

            Toggle("Group radios by device", isOn: $groupRadios)
                .toggleStyle(.switch)
                .controlSize(.small)
                .font(.caption)
                .help("Suggested pairs are estimates. Use the device menu to correct them.")

            // Error state
            if case .error(let message) = scanner.scanState {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            // Network list + chart in a single scrollable area
            if !groups.isEmpty {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(groups) { group in
                            NetworkRow(group: group, current: current, scanner: scanner, groupRadios: groupRadios)
                            Divider()
                        }

                        // Channel chart
                        if let analysis = scanner.analysis {
                            ChannelChartView(analysis: analysis)
                        }
                    }
                }
                .frame(height: 360)
            } else if scanner.scanState == .completed {
                Text("No networks found. Check Wi-Fi and Location Services, then scan again.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if scanner.scanState == .idle {
                Text("Tap Scan to discover nearby networks")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
            }

            // Last scan timestamp
            if let time = scanner.lastScanTime {
                let count = groups.reduce(0) { $0 + $1.points.count }
                HStack {
                    Text("\(groups.count) \(groups.count == 1 ? "network" : "networks") · \(count) \(count == 1 ? "BSSID" : "BSSIDs")")
                    Spacer()
                    Text(time, style: .time)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
    }
}

private struct NetworkRow: View {
    let group: NetworkGroup
    let current: String?
    let scanner: NetworkScanner
    var groupRadios = false

    private var expanded: Bool { scanner.expanded.contains(group.id) }

    var body: some View {
        let header = group.headerPoint(current: current)
        let connected = current != nil && header.bssid == current
        if group.points.count == 1 {
            AccessPointRow(point: group.strongest, connected: connected,
                           aliases: scanner.aliases, single: true, showSecurity: true)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Button {
                    if expanded { scanner.expanded.remove(group.id) }
                    else { scanner.expanded.insert(group.id) }
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 5) {
                            Image(systemName: expanded ? "chevron.down" : "chevron.right")
                                .font(.caption2)
                                .frame(width: 10)
                            Text(group.strongest.ssid ?? "(Hidden)")
                                .font(.callout.weight(.medium))
                                .lineLimit(1)
                            if connected { ConnectedMark() }
                            Spacer(minLength: 2)
                            Text("\(header.rssi) dBm")
                                .font(.caption.monospacedDigit())
                                .help(connected ? "Connected signal at last scan" : "Strongest signal in this group")
                        }
                        HStack(spacing: 4) {
                            Text("\(group.points.count) BSSIDs · \(group.sharedSecurity ?? "Mixed security")")
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 2)
                            if !expanded {
                                ForEach(group.points.prefix(8)) { point in
                                    PointGauge(point: point)
                                }
                                if group.points.count > 8 { Text("+\(group.points.count - 8)") }
                            }
                        }
                        if !expanded {
                            Text(group.bands).foregroundStyle(.secondary)
                        }
                    }
                    .font(.caption)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue(expanded ? "Expanded" : "Collapsed")

                if expanded {
                    if groupRadios {
                        ForEach(scanner.devices.devices(in: group, current: current)) { device in
                            VStack(alignment: .leading, spacing: 2) {
                                DeviceHeader(device: device, assignments: scanner.devices)
                                radios(device.points)
                            }
                            .padding(.leading, 12)
                        }
                    } else {
                        radios(group.points.pinFirst { current != nil && $0.bssid == current })
                            .padding(.leading, 15)
                    }
                }
            }
        }
    }

    private func radios(_ points: [NearbyNetwork]) -> some View {
        ForEach(points) { point in
            AccessPointRow(point: point, connected: current != nil && point.bssid == current,
                           aliases: scanner.aliases, single: false,
                           showSecurity: group.sharedSecurity == nil)
        }
    }
}

private struct DeviceHeader: View {
    let device: RadioDevice
    let assignments: DeviceAssignments
    @State private var editing = false
    @State private var name = ""

    var body: some View {
        HStack {
            Image(systemName: "wifi.router")
            Text(device.title).lineLimit(1)
            Spacer()
            if device.points.first?.bssid != nil {
                Button {
                    if case .named(let saved) = device.id { name = saved } else { name = "" }
                    editing = true
                } label: {
                    Image(systemName: "ellipsis.circle").padding(3)
                }
                .buttonStyle(.plain)
                .help("Name, separate or reset this device")
                .accessibilityLabel("Edit device grouping")
                .popover(isPresented: $editing) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Device grouping").font(.headline)
                        Text("Use the same name to group radios on this network. Separate a pair first to reassign one radio.")
                            .font(.caption).fixedSize(horizontal: false, vertical: true)
                        TextField("Device name", text: $name)
                            .onSubmit { if !trimmed.isEmpty { apply(trimmed) } }
                        HStack {
                            Button("Automatic") { apply(nil) }
                            Button("Separate") { apply("") }
                            Spacer()
                            Button("Save") { apply(trimmed) }
                                .disabled(trimmed.isEmpty)
                                .keyboardShortcut(.defaultAction)
                        }
                        .controlSize(.small)
                    }
                    .padding(12)
                    .frame(width: 270)
                }
            }
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(.secondary)
    }

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func apply(_ value: String?) {
        editing = false
        assignments.assign(device.points, to: value)
    }
}

private struct ConnectedMark: View {
    var body: some View {
        Image(systemName: "checkmark.circle.fill")
            .foregroundStyle(Color.accentColor)
            .accessibilityLabel("Connected")
            .help("Connected")
    }
}

private struct PointGauge: View {
    let point: NearbyNetwork

    var body: some View {
        let quality = SignalQuality(rssi: point.rssi, connected: true)
        SignalGauge(level: quality.fillLevel)
            .frame(width: 12, height: 12)
            .foregroundStyle(quality.color)
            .help("\(point.channelBand.displayName) · Ch \(point.channelNumber) · \(point.rssi) dBm")
            .accessibilityLabel("\(point.rssi) dBm")
    }
}

private struct AccessPointRow: View {
    let point: NearbyNetwork
    let connected: Bool
    let aliases: AccessPointAliases
    let single: Bool
    let showSecurity: Bool
    @State private var showDetails = false
    @State private var hovering = false
    @FocusState private var pencilFocused: Bool
    @State private var editing = false
    @State private var draft = ""

    var body: some View {
        let name = point.bssid.flatMap { aliases[$0] }
        let fallback = point.bssid.map { "…" + $0.suffix(8) } ?? "Address unavailable"
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 5) {
                Button {
                    showDetails.toggle()
                } label: {
                    Image(systemName: showDetails ? "chevron.down" : "chevron.right")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .frame(width: 14, height: 16)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(showDetails ? "Hide radio details" : "Show radio details")
                .help("Vendor, model and Wi-Fi capabilities")
                Text(single ? point.ssid ?? "(Hidden)" : name ?? fallback)
                    .font(.callout)
                    .lineLimit(1)
                    .help(point.bssid ?? "Address unavailable")
                if connected { ConnectedMark() }
                if let address = point.bssid {
                    Button {
                        draft = name ?? ""
                        editing.toggle()
                    } label: {
                        Image(systemName: "pencil")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .focused($pencilFocused)
                    .opacity(hovering || editing || pencilFocused ? 1 : 0)
                    .help("Edit access point name")
                    .accessibilityLabel("Edit access point name")
                    .popover(isPresented: $editing) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(address).font(.caption.monospaced())
                            TextField("Access point name", text: $draft)
                                .onSubmit { save(address) }
                            HStack {
                                Button("Cancel") { editing = false }
                                Spacer()
                                Button(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                       ? "Clear" : "Save") { save(address) }
                                    .keyboardShortcut(.defaultAction)
                            }
                        }
                        .padding(12)
                        .frame(width: 220)
                    }
                }
                Spacer(minLength: 2)
                PointGauge(point: point)
                Text("\(point.rssi) dBm").font(.caption.monospacedDigit())
            }
            if single, let name { Text(name).font(.caption).lineLimit(1) }
            Text("\(point.channelBand.displayName) · Ch \(point.channelNumber)\(showSecurity ? " · " + point.security : "")")
                .font(.caption2)
                .foregroundStyle(.secondary)
            if showDetails, let details = point.details {
                RadioDetailsView(details: details)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(connected ? Color.accentColor.opacity(0.10) : .clear,
                    in: RoundedRectangle(cornerRadius: 6))
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .help("Last seen \(point.seenAt.formatted(date: .omitted, time: .standard))")
    }

    private func save(_ address: String) {
        aliases[address] = draft
        editing = false
    }
}

private struct RadioDetailsView: View {
    let details: RadioDetails

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 4) {
            if let inferred = details.inferredOrganization {
                row("Inferred vendor", inferred)
                    .help("Estimated from a nearby BSSID with a related address, matching channel and similar signal.")
            } else {
                row("Registered to", details.organization ?? "Unknown")
            }
            if let maker = details.advertised.manufacturer { row("Advertised by", maker) }
            row("Model", details.advertised.model ?? details.advertised.number ?? "Not advertised")
            if details.advertised.model != nil, let number = details.advertised.number {
                row("Model no.", number)
            }
            row("Standard", details.standard ?? "Unknown")
            row("Width", details.width ?? "Unknown")
        }
        .font(.caption)
        .padding(.vertical, 5)
        .padding(.leading, 18)
    }

    private func row(_ label: String, _ value: String) -> some View {
        GridRow(alignment: .firstTextBaseline) {
            Text(label).foregroundStyle(.secondary)
            Text(verbatim: value).lineLimit(3).fixedSize(horizontal: false, vertical: true)
        }
    }
}
