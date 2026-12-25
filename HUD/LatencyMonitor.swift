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

    static func parseLatency(from output: String) -> Double? {
        let nsRange = NSRange(output.startIndex..., in: output)
        guard let match = latencyRegex.firstMatch(in: output, range: nsRange),
            let range = Range(match.range(at: 1), in: output)
        else {
            return nil
        }
        return Double(output[range])
    }

    static func measure(gateway: String) async -> Double? {
        var address = in_addr()
        guard inet_pton(AF_INET, gateway, &address) == 1 else { return nil }
        guard !Task.isCancelled else { return nil }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/sbin/ping")
        process.arguments = ["-n", "-c", "1", "-W", "1000", gateway]

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice

        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                DispatchQueue.global(qos: .utility).async {
                    do {
                        try process.run()
                    } catch {
                        continuation.resume(returning: nil)
                        return
                    }
                    // Read stdout BEFORE waitUntilExit to prevent pipe buffer deadlock
                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    process.waitUntilExit()
                    guard !Task.isCancelled,
                          let output = String(data: data, encoding: .utf8) else {
                        continuation.resume(returning: nil)
                        return
                    }
                    continuation.resume(returning: parseLatency(from: output))
                }
            }
        } onCancel: {
            if process.isRunning {
                process.terminate()
            }
        }
    }
}
