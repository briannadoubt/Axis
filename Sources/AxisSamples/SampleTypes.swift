import Foundation
import AxisCore
import AxisConfig

public enum AxisSampleAction: String, CaseIterable, GameActionProtocol {
    case jump
    case dash
    case interact
    case menu
}

public enum AxisSampleAxis: String, CaseIterable, AxisIDProtocol {
    case moveX
    case moveY
    case lookX
    case lookY
}

public enum AxisSampleMaps {
    public static func makeDefaultMap() -> InputMap<AxisSampleAction, AxisSampleAxis> {
        let loader = InputMapLoader<AxisSampleAction, AxisSampleAxis>()
        var layers: [InputLayer<AxisSampleAction, AxisSampleAxis>] = []
        for resource in AxisConfigResources.allDefaults {
            if let (map, _) = try? loader.loadValidated(
                resource: resource,
                actionResolver: { AxisSampleAction(rawValue: $0) },
                axisResolver: { AxisSampleAxis(rawValue: $0) }
            ) {
                layers.append(contentsOf: map.layers)
            }
        }

        if let dslMap = try? AxisConfigSampleMaps.firstPersonSampleMap(
            actionResolver: { AxisSampleAction(rawValue: $0) },
            axisResolver: { AxisSampleAxis(rawValue: $0) }
        ) {
            layers.append(contentsOf: dslMap.layers)
        }

        let overlayLayer = InputLayer<AxisSampleAction, AxisSampleAxis>(
            name: "touch_overlay",
            priority: 250,
            bindings: [
                InputBinding(
                    trigger: InputTrigger(element: DeviceElementID(device: .touchOverlay("hud"), element: "button_jump")),
                    target: .action(.jump)
                ),
                InputBinding(
                    trigger: InputTrigger(element: DeviceElementID(device: .touchOverlay("hud"), element: "button_dash")),
                    target: .action(.dash)
                ),
                InputBinding(
                    trigger: InputTrigger(element: DeviceElementID(device: .touchOverlay("hud"), element: "axis_lookX"), kind: .axis, threshold: 0, comparison: .greaterThanOrEqual),
                    target: .axis(.lookX),
                    axisResponse: AxisResponse(scale: 1, deadzone: 0.1, invert: false, curve: .linear, smoothing: 0.05)
                ),
                InputBinding(
                    trigger: InputTrigger(element: DeviceElementID(device: .touchOverlay("hud"), element: "axis_lookY"), kind: .axis, threshold: 0, comparison: .greaterThanOrEqual),
                    target: .axis(.lookY),
                    axisResponse: AxisResponse(scale: 1, deadzone: 0.1, invert: false, curve: .linear, smoothing: 0.05)
                )
            ]
        )
        layers.append(overlayLayer)

        return InputMap(layers: layers)
    }
}
