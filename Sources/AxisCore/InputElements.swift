import Foundation

/// Identifies a concrete control (button, key, axis, gesture) on a physical or virtual device.
public struct DeviceElementID: Hashable, Codable, Sendable {
    public let device: String
    public let element: String

    public init(device: String, element: String) {
        self.device = device
        self.element = element
    }
}

public enum InputValue: Equatable, Codable, Sendable {
    case button(pressed: Bool, value: Double)
    case axis(Double)

    public var scalar: Double {
        switch self {
        case let .button(_, value):
            return value
        case let .axis(value):
            return value
        }
    }

    public var isPressed: Bool {
        switch self {
        case let .button(pressed, _):
            return pressed
        case let .axis(value):
            return value > 0.5
        }
    }
}

public struct InputEvent: Sendable {
    public let elementID: DeviceElementID
    public let value: InputValue
    public let timestamp: TimeInterval

    public init(elementID: DeviceElementID, value: InputValue, timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime) {
        self.elementID = elementID
        self.value = value
        self.timestamp = timestamp
    }
}

public extension DeviceElementID {
    init(device: InputDevice, element: String) {
        self.init(device: device.identifier, element: element)
    }

    static func keyboard(_ key: KeyboardKey, device: InputDevice = .keyboard) -> DeviceElementID {
        DeviceElementID(device: device, element: key.identifier)
    }

    static func keyboard(customCode: UInt16, device: InputDevice = .keyboard) -> DeviceElementID {
        DeviceElementID(device: device, element: "key_\(customCode)")
    }

    static func mouseButton(_ button: MouseButton, device: InputDevice = .mouse) -> DeviceElementID {
        DeviceElementID(device: device, element: button.identifier)
    }

    static func mouseAxis(_ axis: MouseAxis, device: InputDevice = .mouse) -> DeviceElementID {
        DeviceElementID(device: device, element: axis.identifier)
    }

    static func controllerButton(_ button: ControllerButton, controllerID: String? = nil) -> DeviceElementID {
        DeviceElementID(device: .gameController(controllerID), element: button.identifier)
    }

    static func controllerAxis(_ axis: ControllerAxis, controllerID: String? = nil) -> DeviceElementID {
        DeviceElementID(device: .gameController(controllerID), element: axis.identifier)
    }

    static func tvRemoteButton(_ button: TVRemoteButton, device: InputDevice = .tvRemote) -> DeviceElementID {
        DeviceElementID(device: device, element: button.identifier)
    }

    static func tvRemoteAxis(_ axis: TVRemoteAxis, device: InputDevice = .tvRemote) -> DeviceElementID {
        DeviceElementID(device: device, element: axis.identifier)
    }

    static func spatial(_ input: SpatialInput, device: InputDevice = .spatial) -> DeviceElementID {
        DeviceElementID(device: device, element: input.identifier)
    }
}

public extension InputEvent {
    static func button(
        element: DeviceElementID,
        pressed: Bool,
        value: Double = 1,
        timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime
    ) -> InputEvent {
        InputEvent(elementID: element, value: .button(pressed: pressed, value: value), timestamp: timestamp)
    }

    static func axis(
        element: DeviceElementID,
        value: Double,
        timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime
    ) -> InputEvent {
        InputEvent(elementID: element, value: .axis(value), timestamp: timestamp)
    }

    static func keyboard(
        _ key: KeyboardKey,
        pressed: Bool,
        value: Double = 1,
        timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime
    ) -> InputEvent {
        .button(element: .keyboard(key), pressed: pressed, value: value, timestamp: timestamp)
    }

    static func mouseButton(
        _ button: MouseButton,
        pressed: Bool,
        value: Double = 1,
        timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime
    ) -> InputEvent {
        .button(element: .mouseButton(button), pressed: pressed, value: value, timestamp: timestamp)
    }

    static func mouseAxis(
        _ axis: MouseAxis,
        value: Double,
        timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime
    ) -> InputEvent {
        .axis(element: .mouseAxis(axis), value: value, timestamp: timestamp)
    }

    static func controllerButton(
        _ button: ControllerButton,
        controllerID: String? = nil,
        pressed: Bool,
        value: Double = 1,
        timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime
    ) -> InputEvent {
        .button(element: .controllerButton(button, controllerID: controllerID), pressed: pressed, value: value, timestamp: timestamp)
    }

    static func controllerAxis(
        _ axis: ControllerAxis,
        controllerID: String? = nil,
        value: Double,
        timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime
    ) -> InputEvent {
        .axis(element: .controllerAxis(axis, controllerID: controllerID), value: value, timestamp: timestamp)
    }

    static func tvRemoteButton(
        _ button: TVRemoteButton,
        pressed: Bool,
        value: Double = 1,
        timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime
    ) -> InputEvent {
        .button(element: .tvRemoteButton(button), pressed: pressed, value: value, timestamp: timestamp)
    }

    static func tvRemoteAxis(
        _ axis: TVRemoteAxis,
        value: Double,
        timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime
    ) -> InputEvent {
        .axis(element: .tvRemoteAxis(axis), value: value, timestamp: timestamp)
    }

    static func spatial(
        _ input: SpatialInput,
        value: Double,
        asButton: Bool = false,
        timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime
    ) -> InputEvent {
        if asButton {
            return .button(element: .spatial(input), pressed: value > 0.5, value: value, timestamp: timestamp)
        } else {
            return .axis(element: .spatial(input), value: value, timestamp: timestamp)
        }
    }
}

public struct InputTrigger: Hashable, Codable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case button
        case axis
        case gesture
        case custom
    }

    public enum Comparison: String, Codable, Sendable {
        case greaterThanOrEqual
        case lessThanOrEqual
    }

    public var element: DeviceElementID
    public var kind: Kind
    public var threshold: Double
    public var comparison: Comparison
    public var modifiers: Set<DeviceElementID>

    public init(
        element: DeviceElementID,
        kind: Kind = .button,
        threshold: Double = 0.5,
        comparison: Comparison = .greaterThanOrEqual,
        modifiers: Set<DeviceElementID> = []
    ) {
        self.element = element
        self.kind = kind
        self.threshold = threshold
        self.comparison = comparison
        self.modifiers = modifiers
    }

    public func isSatisfied(rawButtons: [DeviceElementID: Bool], rawAxes: [DeviceElementID: Double]) -> Bool {
        let value = sampleValue(rawButtons: rawButtons, rawAxes: rawAxes) ?? 0
        guard modifiersSatisfied(rawButtons: rawButtons) else { return false }
        switch comparison {
        case .greaterThanOrEqual:
            return value >= threshold
        case .lessThanOrEqual:
            return value <= threshold
        }
    }

    public func sampleValue(rawButtons: [DeviceElementID: Bool], rawAxes: [DeviceElementID: Double]) -> Double? {
        switch kind {
        case .button, .gesture, .custom:
            let pressed = rawButtons[element] ?? false
            let value = pressed ? 1.0 : 0.0
            return value
        case .axis:
            return rawAxes[element]
        }
    }

    private func modifiersSatisfied(rawButtons: [DeviceElementID: Bool]) -> Bool {
        guard !modifiers.isEmpty else { return true }
        return modifiers.allSatisfy { rawButtons[$0] ?? false }
    }
}
