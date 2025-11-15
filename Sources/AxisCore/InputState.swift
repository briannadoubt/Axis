import Foundation

public struct ActionState: Sendable, Equatable {
    public var isPressed: Bool
    public var justPressed: Bool
    public var justReleased: Bool
    public var value: Double

    public init(isPressed: Bool = false, justPressed: Bool = false, justReleased: Bool = false, value: Double = 0) {
        self.isPressed = isPressed
        self.justPressed = justPressed
        self.justReleased = justReleased
        self.value = value
    }
}

public struct AxisState: Sendable, Equatable {
    public var value: Double
    public var delta: Double
    public var rawValue: Double

    public init(value: Double = 0, delta: Double = 0, rawValue: Double = 0) {
        self.value = value
        self.delta = delta
        self.rawValue = rawValue
    }
}

public struct InputState<Action, Axis>: Sendable where Action: GameActionProtocol, Axis: AxisIDProtocol {
    public private(set) var actions: [Action: ActionState]
    public private(set) var axes: [Axis: AxisState]
    public private(set) var frameIndex: UInt64
    public private(set) var timestamp: TimeInterval

    public init(
        actions: [Action: ActionState] = [:],
        axes: [Axis: AxisState] = [:],
        frameIndex: UInt64 = 0,
        timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime
    ) {
        self.actions = actions
        self.axes = axes
        self.frameIndex = frameIndex
        self.timestamp = timestamp
    }

    public func actionState(for action: Action) -> ActionState? {
        actions[action]
    }

    public func axisState(for axis: Axis) -> AxisState? {
        axes[axis]
    }

    public func isPressed(_ action: Action) -> Bool {
        actionState(for: action)?.isPressed ?? false
    }

    public func wasJustPressed(_ action: Action) -> Bool {
        actionState(for: action)?.justPressed ?? false
    }

    public func wasJustReleased(_ action: Action) -> Bool {
        actionState(for: action)?.justReleased ?? false
    }

    public func value(for axis: Axis) -> Double {
        axisState(for: axis)?.value ?? 0
    }

    mutating func setAction(_ action: Action, state: ActionState) {
        actions[action] = state
    }

    mutating func setAxis(_ axis: Axis, state: AxisState) {
        axes[axis] = state
    }

    mutating func advance(frameDelta: UInt64 = 1, timestamp: TimeInterval) {
        frameIndex += frameDelta
        self.timestamp = timestamp
    }
}
