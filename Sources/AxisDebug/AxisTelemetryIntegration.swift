import AxisCore
import Foundation

public extension InputRouter {
    func updateWithTelemetry(_ telemetry: AxisTelemetryClient<Action, Axis>, deltaTime: TimeInterval, timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime) -> InputState<Action, Axis> {
        let state = update(deltaTime: deltaTime, timestamp: timestamp)
        telemetry.capture(state: state)
        return state
    }
}
