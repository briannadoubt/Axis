import Foundation
import Combine
import AxisCore
import AxisHaptics

public enum AxisTelemetryEventKind: String, Codable, Sendable {
    case input
    case action
    case axis
    case haptic
    case note
}

public struct AxisTelemetryEvent: Codable, Identifiable, Sendable {
    public let id: UUID
    public let timestamp: TimeInterval
    public let kind: AxisTelemetryEventKind
    public let message: String
    public let payload: [String: String]

    public init(kind: AxisTelemetryEventKind, message: String, payload: [String: String] = [:], timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime, id: UUID = UUID()) {
        self.id = id
        self.timestamp = timestamp
        self.kind = kind
        self.message = message
        self.payload = payload
    }
}

public actor AxisTelemetryCenter {
    public static let shared = AxisTelemetryCenter()

    private var buffer: [AxisTelemetryEvent] = []
    private let limit = 200
    private var sinks: [UUID: @Sendable (AxisTelemetryEvent) -> Void] = [:]
    private var exporters: [AxisTelemetryExporter] = []

    public func recentEvents() -> [AxisTelemetryEvent] {
        buffer
    }

    public func record(_ event: AxisTelemetryEvent) {
        buffer.append(event)
        if buffer.count > limit {
            buffer.removeFirst(buffer.count - limit)
        }
        sinks.values.forEach { sink in
            sink(event)
        }
        exporters.forEach { exporter in
            exporter.send(event: event)
        }
    }

    public func subscribe(_ sink: @escaping @Sendable (AxisTelemetryEvent) -> Void) -> UUID {
        let token = UUID()
        sinks[token] = sink
        return token
    }

    public func unsubscribe(_ token: UUID) {
        sinks.removeValue(forKey: token)
    }

    public func addExporter(_ exporter: AxisTelemetryExporter) {
        exporters.append(exporter)
    }
}

public protocol AxisTelemetryExporter {
    func send(event: AxisTelemetryEvent)
}

public final class AxisTelemetryFileExporter: AxisTelemetryExporter {
    private let handle: FileHandle
    private let encoder = JSONEncoder()

    public init(path: String = "/tmp/axis-telemetry.log") throws {
        let url = URL(fileURLWithPath: path)
        let fm = FileManager.default
        if !fm.fileExists(atPath: url.path) {
            fm.createFile(atPath: url.path, contents: nil)
        }
        handle = try FileHandle(forWritingTo: url)
        try handle.seekToEnd()
    }

    deinit {
        try? handle.close()
    }

    public func send(event: AxisTelemetryEvent) {
        guard let data = try? encoder.encode(event), let newline = "\n".data(using: .utf8) else { return }
        handle.write(data)
        handle.write(newline)
        try? handle.synchronize()
    }
}

public final class AxisTelemetryClient<Action, Axis>: ObservableObject where Action: GameActionProtocol, Axis: AxisIDProtocol {
    private let router: InputRouter<Action, Axis>
    private var tapID: UUID?

    public init(router: InputRouter<Action, Axis>) {
        self.router = router
    }

    public func start() {
        guard tapID == nil else { return }
        tapID = router.addEventTap { event in
            Task {
                await AxisTelemetryCenter.shared.record(AxisTelemetryEvent(kind: .input, message: "\(event.elementID.device) -> \(event.elementID.element)", payload: [
                    "device": event.elementID.device,
                    "element": event.elementID.element,
                    "value": String(event.value.scalar)
                ]))
            }
        }
    }

    public func stop() {
        if let tapID {
            router.removeEventTap(tapID)
            self.tapID = nil
        }
    }

    public func capture(state: InputState<Action, Axis>) {
        Task {
            for (action, actionState) in state.actions.sorted(by: { $0.key.identifier < $1.key.identifier }) {
                guard actionState.justPressed || actionState.justReleased else { continue }
                await AxisTelemetryCenter.shared.record(AxisTelemetryEvent(kind: .action, message: action.identifier, payload: [
                    "state": actionState.justPressed ? "pressed" : "released",
                    "value": String(actionState.value)
                ]))
            }
            for (axis, axisState) in state.axes.sorted(by: { $0.key.identifier < $1.key.identifier }) {
                guard abs(axisState.delta) > .ulpOfOne else { continue }
                await AxisTelemetryCenter.shared.record(AxisTelemetryEvent(kind: .axis, message: axis.identifier, payload: [
                    "value": String(format: "%.3f", axisState.value),
                    "delta": String(format: "%.3f", axisState.delta)
                ]))
            }
        }
    }
}
