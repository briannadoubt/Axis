import Foundation
import AxisCore
import AxisAdapters
import AxisConfig
import AxisHaptics
import AxisDebug
#if canImport(GameController)
import GameController
#endif
import Combine

@MainActor
public final class AxisSampleController: ObservableObject {
    public let router: InputRouter<AxisSampleAction, AxisSampleAxis>
    @Published public private(set) var snapshot: InputState<AxisSampleAction, AxisSampleAxis>

    private var loopTask: Task<Void, Never>?
    private let telemetry: AxisTelemetryClient<AxisSampleAction, AxisSampleAxis>
    #if canImport(GameController)
    private var keyboardAdapter: KeyboardAdapter<AxisSampleAction, AxisSampleAxis>?
    private var controllerAdapter: GCControllerAdapter<AxisSampleAction, AxisSampleAxis>?
    #if os(iOS) || os(tvOS)
    @available(iOS 15.0, tvOS 15.0, *)
    private var virtualAdapter: TouchVirtualControllerAdapter<AxisSampleAction, AxisSampleAxis>?
    #endif
    private var hapticsDriver: GameControllerHapticsDriver?
    #endif
    #if os(macOS) || os(iOS)
    private var mouseAdapter: MouseAdapter<AxisSampleAction, AxisSampleAxis>?
    #endif

    public init(map: InputMap<AxisSampleAction, AxisSampleAxis>? = nil) {
        let defaultMap = map ?? AxisSampleMaps.makeDefaultMap()
        router = InputRouter(map: defaultMap)
        telemetry = AxisTelemetryClient(router: router)
        snapshot = router.state
        startAdapters()
        telemetry.start()
        configureFileExportIfNeeded()
        startLoop()
        Task {
            await registerDemoHaptics()
        }
    }

    private func startAdapters() {
        #if canImport(GameController)
        keyboardAdapter = KeyboardAdapter(router: router)
        keyboardAdapter?.start()
        controllerAdapter = GCControllerAdapter(router: router)
        controllerAdapter?.start()
        hapticsDriver = GameControllerHapticsDriver()
        #if os(iOS) || os(tvOS)
        if #available(iOS 15.0, tvOS 15.0, *) {
            virtualAdapter = TouchVirtualControllerAdapter(router: router, controllerAdapter: controllerAdapter)
            virtualAdapter?.start()
        }
        #endif
        #endif
        #if os(macOS) || os(iOS)
        mouseAdapter = MouseAdapter(router: router)
        mouseAdapter?.start()
        #endif
    }

    public func shutdown() {
        loopTask?.cancel()
        loopTask = nil
        telemetry.stop()
        stopAdapters()
    }

    private func startLoop() {
        loopTask = Task { [weak self] in
            guard let self else { return }
            var lastTick = Date()
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 16_000_000)
                let now = Date()
                let delta = now.timeIntervalSince(lastTick)
                lastTick = now
                let snapshot = self.router.updateWithTelemetry(self.telemetry, deltaTime: delta)
                self.processAutoHaptics(snapshot: snapshot)
                self.snapshot = snapshot
            }
        }
    }

    private func stopAdapters() {
        #if canImport(GameController)
        keyboardAdapter?.stop(); keyboardAdapter = nil
        controllerAdapter?.stop(); controllerAdapter = nil
        hapticsDriver = nil
        #if os(iOS) || os(tvOS)
        if #available(iOS 15.0, tvOS 15.0, *) {
            virtualAdapter?.stop()
            virtualAdapter = nil
        }
        #endif
        #endif
        #if os(macOS) || os(iOS)
        mouseAdapter?.stop(); mouseAdapter = nil
        #endif
    }

    private func registerDemoHaptics() async {
        #if canImport(GameController)
        guard let driver = hapticsDriver else { return }
        let manager = HapticsManager.shared
        try? await manager.useDriver(driver)
        await manager.register(HapticPattern(identifier: "sample.jump", style: .impact, intensity: 0.9, duration: 0.08))
        await manager.register(HapticPattern(identifier: "sample.dash", style: .pulse, intensity: 0.7, duration: 0.05))
        #endif
    }

    private func processAutoHaptics(snapshot: InputState<AxisSampleAction, AxisSampleAxis>) {
        for action in AxisSampleAction.allCases {
            guard snapshot.wasJustPressed(action) else { continue }
            triggerHaptic(for: action)
        }
    }

    public func triggerHaptic(for action: AxisSampleAction) {
        Task.detached {
            let manager = HapticsManager.shared
            switch action {
            case .jump:
                try? await manager.play("sample.jump")
                await AxisTelemetryCenter.shared.record(AxisTelemetryEvent(kind: .haptic, message: "sample.jump"))
            case .dash:
                try? await manager.play("sample.dash")
                await AxisTelemetryCenter.shared.record(AxisTelemetryEvent(kind: .haptic, message: "sample.dash"))
            default:
                break
            }
        }
    }

    private func configureFileExportIfNeeded() {
        guard let path = ProcessInfo.processInfo.environment["AXIS_TELEMETRY_EXPORT_PATH"], !path.isEmpty else { return }
        Task {
            if let exporter = try? AxisTelemetryFileExporter(path: path) {
                await AxisTelemetryCenter.shared.addExporter(exporter)
                await AxisTelemetryCenter.shared.record(AxisTelemetryEvent(kind: .note, message: "Telemetry export enabled", payload: ["path": path]))
            }
        }
    }
}
