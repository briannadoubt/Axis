import AxisCore
#if canImport(RealityKit)
import RealityKit
import AxisRealityKit
#endif
import AxisHaptics
import AxisAdapters
import AxisUI
import AxisConfig

public struct AxisPipelinePreset<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    public let router: InputRouter<Action, Axis>
    #if canImport(RealityKit)
    public let pipeline: AxisInputPipeline<Action, Axis>?
    #else
    public let pipeline: Any?
    #endif
    public let adapters: [Any]
    public let mapIssues: [InputMapValidationIssue]
}

/// Factory helpers that return opinionated router + adapter bundles for common genres.
public enum AxisPresetFactory {
    @MainActor
    public static func makeFirstPersonPreset<Action, Axis>(
        actionResolver: @escaping (AxisPresetAction) -> Action,
        axisResolver: @escaping (AxisPresetAxis) -> Axis,
        includeRealityKit: Bool = true
    ) -> AxisPipelinePreset<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
        let mapping = AxisPresetMaps.fps(actionResolver: actionResolver, axisResolver: axisResolver)
        let router = InputRouter<Action, Axis>(map: mapping.map)
        #if canImport(RealityKit)
        let pipeline: AxisInputPipeline<Action, Axis>? = nil
        #else
        let pipeline: Any? = nil
        #endif
        let adapters = AxisAdapterBootstrap.attachStandardAdapters(router: router)
        return AxisPipelinePreset(router: router, pipeline: pipeline, adapters: adapters, mapIssues: mapping.issues)
    }
}

public enum AxisAdapterBootstrap {
    public static func attachStandardAdapters<Action, Axis>(router: InputRouter<Action, Axis>) -> [Any] where Action: GameActionProtocol, Axis: AxisIDProtocol {
        var running: [Any] = []
        #if canImport(GameController)
        let controllerAdapter = GCControllerAdapter(router: router)
        controllerAdapter.start()
        running.append(controllerAdapter)
        let keyboard = KeyboardAdapter(router: router)
        keyboard.start()
        running.append(keyboard)
        #if os(iOS) || os(tvOS)
        if #available(iOS 15.0, tvOS 15.0, *) {
            let virtual = TouchVirtualControllerAdapter(router: router, controllerAdapter: controllerAdapter)
            virtual.start()
            running.append(virtual)
        }
        #endif
        #endif
        #if os(macOS) || os(iOS)
        let mouse = MouseAdapter(router: router)
        mouse.start()
        running.append(mouse)
        #endif
        return running
    }
}
