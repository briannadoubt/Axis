import AxisCore
import AxisConfig

public enum AxisPresetMaps {
    public struct Mapping<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
        public let map: InputMap<Action, Axis>
        public let issues: [InputMapValidationIssue]
    }

    public static func fps<Action, Axis>(
        actionResolver: (AxisPresetAction) -> Action,
        axisResolver: (AxisPresetAxis) -> Axis
    ) -> Mapping<Action, Axis> {
        var layers: [InputLayer<Action, Axis>] = []
        let movementLayer = InputLayer<Action, Axis>(
            name: "movement",
            priority: 200,
            bindings: [
                InputBinding(
                    trigger: InputTrigger(element: .keyboard(.w)),
                    target: .action(actionResolver(.moveForward))
                ),
                InputBinding(
                    trigger: InputTrigger(element: .keyboard(.s)),
                    target: .action(actionResolver(.moveBackward))
                ),
                InputBinding(
                    trigger: InputTrigger(element: .keyboard(.a)),
                    target: .action(actionResolver(.moveLeft))
                ),
                InputBinding(
                    trigger: InputTrigger(element: .keyboard(.d)),
                    target: .action(actionResolver(.moveRight))
                ),
                InputBinding(
                    trigger: InputTrigger(element: .keyboard(.space)),
                    target: .action(actionResolver(.jump))
                )
            ]
        )
        layers.append(movementLayer)

        let lookLayer = InputLayer<Action, Axis>(
            name: "look",
            priority: 190,
            bindings: [
                InputBinding(
                    trigger: InputTrigger(element: .mouseAxis(.pointerDeltaX), kind: .axis, threshold: 0, comparison: .greaterThanOrEqual),
                    target: .axis(axisResolver(.lookX)),
                    axisResponse: AxisResponse(scale: 0.6, deadzone: 0, invert: false, curve: .linear, smoothing: 0)
                ),
                InputBinding(
                    trigger: InputTrigger(element: .mouseAxis(.pointerDeltaY), kind: .axis, threshold: 0, comparison: .greaterThanOrEqual),
                    target: .axis(axisResolver(.lookY)),
                    axisResponse: AxisResponse(scale: -0.6, deadzone: 0, invert: false, curve: .linear, smoothing: 0)
                )
            ]
        )
        layers.append(lookLayer)

        let controllerLayer = InputLayer<Action, Axis>(
            name: "gamepad",
            priority: 180,
            bindings: [
                InputBinding(
                    trigger: InputTrigger(element: .controllerAxis(.leftStickX), kind: .axis, threshold: 0, comparison: .greaterThanOrEqual),
                    target: .axis(axisResolver(.moveX)),
                    axisResponse: AxisResponse(scale: 1, deadzone: 0.2, invert: false, curve: .linear, smoothing: 0.05)
                ),
                InputBinding(
                    trigger: InputTrigger(element: .controllerAxis(.leftStickY), kind: .axis, threshold: 0, comparison: .greaterThanOrEqual),
                    target: .axis(axisResolver(.moveY)),
                    axisResponse: AxisResponse(scale: 1, deadzone: 0.2, invert: false, curve: .linear, smoothing: 0.05)
                ),
                InputBinding(
                    trigger: InputTrigger(element: .controllerAxis(.rightStickX), kind: .axis, threshold: 0, comparison: .greaterThanOrEqual),
                    target: .axis(axisResolver(.lookX)),
                    axisResponse: AxisResponse(scale: 1, deadzone: 0.15, invert: false, curve: .linear, smoothing: 0.04)
                ),
                InputBinding(
                    trigger: InputTrigger(element: .controllerAxis(.rightStickY), kind: .axis, threshold: 0, comparison: .greaterThanOrEqual),
                    target: .axis(axisResolver(.lookY)),
                    axisResponse: AxisResponse(scale: -1, deadzone: 0.15, invert: false, curve: .linear, smoothing: 0.04)
                ),
                InputBinding(
                    trigger: InputTrigger(element: .controllerButton(.south)),
                    target: .action(actionResolver(.jump))
                ),
                InputBinding(
                    trigger: InputTrigger(element: .controllerButton(.east)),
                    target: .action(actionResolver(.dash))
                ),
                InputBinding(
                    trigger: InputTrigger(element: .controllerButton(.west)),
                    target: .action(actionResolver(.interact))
                )
            ]
        )
        layers.append(controllerLayer)

        let map = InputMap<Action, Axis>(layers: layers)
        let issues = InputMapValidator.validate(
            map: map,
            requiredActions: Set(AxisPresetAction.allCases.compactMap { actionResolver($0) }),
            requiredAxes: Set(AxisPresetAxis.allCases.compactMap { axisResolver($0) })
        )
        return Mapping(map: map, issues: issues)
    }
}
