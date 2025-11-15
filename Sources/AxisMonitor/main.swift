import AxisDebug
import Foundation

@main
struct AxisMonitor {
    static func main() throws {
        let path = CommandLine.arguments.dropFirst().first ?? "/tmp/axis-telemetry.log"
        let url = URL(fileURLWithPath: path)
        let fm = FileManager.default
        if !fm.fileExists(atPath: url.path) {
            print("Waiting for telemetry file at \(url.path)...")
            fm.createFile(atPath: url.path, contents: nil)
        }
        guard let handle = FileHandle(forReadingAtPath: url.path) else {
            throw MonitorError.unreadableFile
        }
        print("AxisMonitor attached to \(url.path). Press Ctrl+C to exit.")
        handle.seekToEndOfFile()
        let decoder = JSONDecoder()
        while true {
            autoreleasepool {
                if let data = try? handle.readToEnd(), !data.isEmpty {
                    let lines = String(decoding: data, as: UTF8.self).split(separator: "\n")
                    for line in lines {
                        if let payload = line.data(using: .utf8), let event = try? decoder.decode(AxisTelemetryEvent.self, from: payload) {
                            print("[\(event.kind.rawValue.uppercased())] \(event.message) \(event.payload.map { "\($0.key)=\($0.value)" }.joined(separator: ", "))")
                        }
                    }
                }
            }
            Thread.sleep(forTimeInterval: 0.25)
        }
    }

    enum MonitorError: Error {
        case unreadableFile
    }
}
