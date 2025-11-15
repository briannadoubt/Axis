import AxisCore
import AxisMapDSL

enum AxisDSLSampleAction: String, CaseIterable, GameActionProtocol {
    case jump
    case dash
    case interact
}

enum AxisDSLSampleAxis: String, CaseIterable, AxisIDProtocol {
    case moveX
    case moveY
}

public enum AxisConfigSampleMaps {
    public static func firstPersonSampleDocument() -> InputMapDocument {
        let map = InputMapDSL<AxisDSLSampleAction, AxisDSLSampleAxis>.map {
            InputMapDSL.layer(name: "movement", priority: 200) {
                InputMapDSL.binding(trigger: .init(element: .keyboard(.w)), target: .action(.dash))
                InputMapDSL.binding(trigger: .init(element: .keyboard(.space)), target: .action(.jump))
                InputMapDSL.binding(
                    trigger: .init(element: .keyboard(.a)),
                    target: .action(.interact)
                )
            }
            InputMapDSL.layer(name: "axes", priority: 150) {
                InputMapDSL.binding(
                    trigger: .init(element: .mouseAxis(.pointerDeltaX), kind: .axis, threshold: 0, comparison: .greaterThanOrEqual),
                    target: .axis(.moveX),
                    axisResponse: AxisResponse(scale: 0.7, deadzone: 0.05)
                )
                InputMapDSL.binding(
                    trigger: .init(element: .mouseAxis(.pointerDeltaY), kind: .axis, threshold: 0, comparison: .greaterThanOrEqual),
                    target: .axis(.moveY),
                    axisResponse: AxisResponse(scale: -0.7, deadzone: 0.05)
                )
            }
        }
        return InputMapCodec.encodeToDocument(map: map, metadata: .init(name: "DSL_Sample", version: 1, platform: "universal", author: "Axis"))
    }

    public static func firstPersonSampleMap<Action, Axis>(
        actionResolver: @escaping (String) -> Action?,
        axisResolver: @escaping (String) -> Axis?
    ) throws -> InputMap<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
        try InputMapCodec.decode(document: firstPersonSampleDocument(), actionResolver: actionResolver, axisResolver: axisResolver)
    }
}
