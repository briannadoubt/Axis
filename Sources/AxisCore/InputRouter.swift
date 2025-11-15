import Foundation

/// `InputRouter` receives raw device events from adapters and produces immutable `InputState` snapshots each frame.
///
/// Feed the router with device events (keyboard, mouse, controllers, overlays), then call ``update(deltaTime:timestamp:)`` from your main loop.
/// You can inspect action edges, axis deltas, or hook into `addEventTap(_:)` to implement remappers and telemetry.
public final class InputRouter<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    public struct Configuration {
        public var actionBufferWindow: TimeInterval
        public var zeroPointerDeltasEachFrame: Bool

        public init(actionBufferWindow: TimeInterval = 0.12, zeroPointerDeltasEachFrame: Bool = true) {
            self.actionBufferWindow = actionBufferWindow
            self.zeroPointerDeltasEachFrame = zeroPointerDeltasEachFrame
        }
    }

    public var configuration: Configuration
    public var map: InputMap<Action, Axis> {
        didSet { dirtyBindingsCache = true }
    }

    private(set) public var state: InputState<Action, Axis>

    private var rawButtons: [DeviceElementID: Bool] = [:]
    private var rawAxes: [DeviceElementID: Double] = [:]
    private var bufferedActions: [Action: TimeInterval] = [:]
    private var eventQueue: [InputEvent] = []
    private var cachedBindings: [InputBinding<Action, Axis>] = []
    private var dirtyBindingsCache = true
    private var eventTaps: [UUID: (InputEvent) -> Void] = [:]

    public init(map: InputMap<Action, Axis> = .init(), configuration: Configuration = .init()) {
        self.map = map
        self.configuration = configuration
        self.state = InputState()
    }

    /// Queues a raw ``InputEvent`` so it can be applied on the next ``update(deltaTime:timestamp:)`` call.
    public func enqueue(_ event: InputEvent) {
        eventQueue.append(event)
    }

    public func consumeBufferedAction(_ action: Action) -> Bool {
        guard let remaining = bufferedActions[action], remaining > 0 else {
            return false
        }
        bufferedActions[action] = nil
        return true
    }

    @discardableResult
    /// Applies queued events, evaluates active bindings, and returns the latest ``InputState`` snapshot.
    /// - Parameters:
    ///   - deltaTime: Seconds since the previous frame. Used for smoothing and action buffering.
    ///   - timestamp: Optional override for the state timestamp. Defaults to system uptime.
    /// - Returns: The new state after processing all bindings.
    public func update(deltaTime: TimeInterval, timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime) -> InputState<Action, Axis> {
        applyEvents()
        let bindings = bindingsCache()

        var nextActionValues: [Action: Double] = [:]
        var nextAxisContributions: [Axis: (value: Double, raw: Double, response: AxisResponse?)] = [:]

        for binding in bindings {
            switch binding.target {
            case let .action(action):
                guard binding.trigger.isSatisfied(rawButtons: rawButtons, rawAxes: rawAxes) else { continue }
                let sample = binding.trigger.sampleValue(rawButtons: rawButtons, rawAxes: rawAxes) ?? 0
                nextActionValues[action] = max(nextActionValues[action] ?? 0, sample)
            case let .axis(axis):
                guard let rawValue = binding.trigger.sampleValue(rawButtons: rawButtons, rawAxes: rawAxes) else { continue }
                let entry = nextAxisContributions[axis] ?? (value: 0, raw: 0, response: nil)
                let response = binding.axisResponse ?? entry.response ?? AxisResponse.default
                nextAxisContributions[axis] = (value: entry.value + rawValue, raw: entry.raw + rawValue, response: response)
            }
        }

        var newActions: [Action: ActionState] = [:]
        let actionKeys = Set(nextActionValues.keys).union(state.actions.keys)
        for action in actionKeys {
            let sample = max(0, min(1, nextActionValues[action] ?? 0))
            let previous = state.actions[action] ?? ActionState()
            let isPressed = sample > 0
            let justPressed = isPressed && !previous.isPressed
            let justReleased = !isPressed && previous.isPressed
            newActions[action] = ActionState(
                isPressed: isPressed,
                justPressed: justPressed,
                justReleased: justReleased,
                value: sample
            )
        }

        var newAxes: [Axis: AxisState] = [:]
        let axisKeys = Set(nextAxisContributions.keys).union(state.axes.keys)
        for axis in axisKeys {
            let contribution = nextAxisContributions[axis]
            let rawValue = contribution?.raw ?? 0
            let previousValue = state.axes[axis]?.value ?? 0
            let response = contribution?.response ?? AxisResponse.default
            let applied = response.apply(to: contribution?.value ?? 0, previous: previousValue, deltaTime: deltaTime)
            newAxes[axis] = AxisState(value: applied, delta: applied - previousValue, rawValue: rawValue)
        }

        var nextState = InputState(actions: newActions, axes: newAxes, frameIndex: state.frameIndex, timestamp: state.timestamp)
        nextState.advance(timestamp: timestamp)
        updateActionBuffer(deltaTime: deltaTime, newActions: nextState.actions)
        state = nextState

        if configuration.zeroPointerDeltasEachFrame {
            zeroPointerDeltas()
        }

        return state
    }

    public func rawButtonState(for element: DeviceElementID) -> Bool {
        rawButtons[element] ?? false
    }

    public func rawAxisValue(for element: DeviceElementID) -> Double {
        rawAxes[element] ?? 0
    }

    public func reset() {
        rawButtons.removeAll(keepingCapacity: false)
        rawAxes.removeAll(keepingCapacity: false)
        bufferedActions.removeAll(keepingCapacity: false)
        eventQueue.removeAll(keepingCapacity: false)
        state = InputState()
    }

    @discardableResult
    public func addEventTap(_ tap: @escaping (InputEvent) -> Void) -> UUID {
        let id = UUID()
        eventTaps[id] = tap
        return id
    }

    public func removeEventTap(_ id: UUID) {
        eventTaps.removeValue(forKey: id)
    }

    private func updateActionBuffer(deltaTime: TimeInterval, newActions: [Action: ActionState]) {
        for (action, state) in newActions where state.justPressed {
            bufferedActions[action] = configuration.actionBufferWindow
        }

        for (action, remaining) in bufferedActions {
            let next = remaining - deltaTime
            if next <= 0 {
                bufferedActions.removeValue(forKey: action)
            } else {
                bufferedActions[action] = next
            }
        }
    }

    private func zeroPointerDeltas() {
        for (element, value) in rawAxes where element.element.hasSuffix("_delta") && value != 0 {
            rawAxes[element] = 0
        }
    }

    private func bindingsCache() -> [InputBinding<Action, Axis>] {
        if dirtyBindingsCache {
            cachedBindings = map.allBindings()
            dirtyBindingsCache = false
        }
        return cachedBindings
    }

    private func applyEvents() {
        guard !eventQueue.isEmpty else { return }
        for event in eventQueue {
            for tap in eventTaps.values {
                tap(event)
            }
            switch event.value {
            case let .button(pressed, value):
                rawButtons[event.elementID] = pressed
                rawAxes[event.elementID] = value
            case let .axis(axisValue):
                rawAxes[event.elementID] = axisValue
            }
        }
        eventQueue.removeAll(keepingCapacity: true)
    }
}
