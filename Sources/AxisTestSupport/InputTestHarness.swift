import AxisCore
import Foundation

public struct InputTestHarness<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    public let router: InputRouter<Action, Axis>
    public init(map: InputMap<Action, Axis> = InputMap()) {
        self.router = InputRouter(map: map)
    }

    @discardableResult
    public func send(_ event: InputEvent, deltaTime: TimeInterval = 1 / 60) -> InputState<Action, Axis> {
        router.enqueue(event)
        return router.update(deltaTime: deltaTime)
    }

    @discardableResult
    public func sendKeyboard(_ key: KeyboardKey, pressed: Bool, value: Double = 1, deltaTime: TimeInterval = 1 / 60) -> InputState<Action, Axis> {
        send(InputEvent.keyboard(key, pressed: pressed, value: value), deltaTime: deltaTime)
    }

    @discardableResult
    public func sendMouseAxis(_ axis: MouseAxis, value: Double, deltaTime: TimeInterval = 1 / 60) -> InputState<Action, Axis> {
        send(InputEvent.mouseAxis(axis, value: value), deltaTime: deltaTime)
    }

    @discardableResult
    public func sendControllerButton(_ button: ControllerButton, pressed: Bool, value: Double = 1, deltaTime: TimeInterval = 1 / 60) -> InputState<Action, Axis> {
        send(InputEvent.controllerButton(button, pressed: pressed, value: value), deltaTime: deltaTime)
    }
}

public enum InputTestMaps {
    public static func makeActionMap<Action, Axis>(
        action: Action,
        element: DeviceElementID
    ) -> InputMap<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
        let binding = InputBinding<Action, Axis>(
            trigger: InputTrigger(element: element),
            target: .action(action)
        )
        let layer = InputLayer<Action, Axis>(name: "test", priority: 100, bindings: [binding])
        return InputMap(layers: [layer])
    }

    public static func makeAxisMap<Action, Axis>(
        axis: Axis,
        element: DeviceElementID,
        response: AxisResponse = .default
    ) -> InputMap<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
        let binding = InputBinding<Action, Axis>(
            trigger: InputTrigger(element: element, kind: .axis, threshold: 0, comparison: .greaterThanOrEqual),
            target: .axis(axis),
            axisResponse: response
        )
        let layer = InputLayer<Action, Axis>(name: "test", priority: 100, bindings: [binding])
        return InputMap(layers: [layer])
    }
}
