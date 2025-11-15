import Foundation

public struct AxisResponse: Hashable, Codable, Sendable {
    public enum Curve: String, Codable, Sendable {
        case linear
        case squared
        case cubed
    }

    public var scale: Double
    public var deadzone: Double
    public var invert: Bool
    public var curve: Curve
    public var smoothing: Double

    public static let `default` = AxisResponse()

    public init(scale: Double = 1, deadzone: Double = 0.05, invert: Bool = false, curve: Curve = .linear, smoothing: Double = 0) {
        self.scale = scale
        self.deadzone = deadzone
        self.invert = invert
        self.curve = curve
        self.smoothing = smoothing
    }

    public func apply(to value: Double, previous: Double, deltaTime: Double) -> Double {
        var adjusted = value
        if invert {
            adjusted *= -1
        }

        let absValue = abs(adjusted)
        if absValue < deadzone {
            adjusted = 0
        } else if deadzone > 0 {
            adjusted = (absValue - deadzone) / (1 - deadzone) * (adjusted < 0 ? -1 : 1)
        }

        switch curve {
        case .linear:
            break
        case .squared:
            adjusted = pow(abs(adjusted), 2) * (adjusted < 0 ? -1 : 1)
        case .cubed:
            adjusted = pow(adjusted, 3)
        }

        adjusted *= scale

        guard smoothing > 0 else { return adjusted }
        let t = max(0, min(1, deltaTime / smoothing))
        return previous + (adjusted - previous) * t
    }
}

public struct InputBinding<Action, Axis>: Hashable, Sendable where Action: GameActionProtocol, Axis: AxisIDProtocol {
    public enum Target: Hashable, Sendable {
        case action(Action)
        case axis(Axis)
    }

    public var trigger: InputTrigger
    public var target: Target
    public var axisResponse: AxisResponse?
    public var consumesInput: Bool

    public init(trigger: InputTrigger, target: Target, axisResponse: AxisResponse? = nil, consumesInput: Bool = false) {
        self.trigger = trigger
        self.target = target
        self.axisResponse = axisResponse
        self.consumesInput = consumesInput
    }
}

public struct InputLayer<Action, Axis>: Hashable, Sendable where Action: GameActionProtocol, Axis: AxisIDProtocol {
    public var name: String
    public var priority: Int
    public var isEnabled: Bool
    public var bindings: [InputBinding<Action, Axis>]

    public init(name: String, priority: Int = 0, isEnabled: Bool = true, bindings: [InputBinding<Action, Axis>] = []) {
        self.name = name
        self.priority = priority
        self.isEnabled = isEnabled
        self.bindings = bindings
    }
}

public struct InputMap<Action, Axis>: Sendable where Action: GameActionProtocol, Axis: AxisIDProtocol {
    public var layers: [InputLayer<Action, Axis>]

    public init(layers: [InputLayer<Action, Axis>] = []) {
        self.layers = layers
    }

    public var enabledLayers: [InputLayer<Action, Axis>] {
        layers
            .filter { $0.isEnabled }
            .sorted { lhs, rhs in
                if lhs.priority == rhs.priority {
                    return lhs.name < rhs.name
                }
                return lhs.priority > rhs.priority
            }
    }

    public var actionIdentifiers: Set<Action> {
        Set(enabledLayers.flatMap { layer in
            layer.bindings.compactMap { binding in
                if case let .action(action) = binding.target {
                    return action
                }
                return nil
            }
        })
    }

    public var axisIdentifiers: Set<Axis> {
        Set(enabledLayers.flatMap { layer in
            layer.bindings.compactMap { binding in
                if case let .axis(axis) = binding.target {
                    return axis
                }
                return nil
            }
        })
    }

    public func bindings(for element: DeviceElementID) -> [InputBinding<Action, Axis>] {
        enabledLayers.flatMap { layer in
            layer.bindings.filter { $0.trigger.element == element }
        }
    }

    public func allBindings() -> [InputBinding<Action, Axis>] {
        enabledLayers.flatMap { $0.bindings }
    }
}
