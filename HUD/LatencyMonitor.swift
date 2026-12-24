import Foundation
import SwiftUI

enum LatencyMonitor {
    private static let latencyRegex = try! NSRegularExpression(pattern: #"time=(\d+\.?\d*)\s*ms"#)

    static func color(for ms: Double) -> Color {
        if ms < 20 { return .green }
        if ms < 50 { return .yellow }
        if ms < 100 { return .orange }
        return .red
    }

    static func runPing(gateway: String) -> Double? {
        var address = in_addr()
        guard inet_pton(AF_INET, gateway, &address) == 1 else { return nil }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/sbin/ping")
        process.arguments = ["-n", "-c", "1", "-W", "1000", gateway]

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice

        do {
            try process.run()
        } catch {
            return nil
        }

        // Read stdout BEFORE waitUntilExit to prevent pipe buffer deadlock
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        guard let output = String(data: data, encoding: .utf8) else { return nil }

        let nsRange = NSRange(output.startIndex..., in: output)
        guard let match = Self.latencyRegex.firstMatch(in: output, range: nsRange),
            let range = Range(match.range(at: 1), in: output)
        else {
            return nil
        }
        return Double(output[range])
    }
}
