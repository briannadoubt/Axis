#if canImport(RealityKit)
import RealityKit
import AxisCore
import simd

@available(iOS 17.0, macOS 14.0, tvOS 17.0, visionOS 1.0, *)
public struct AxisInputComponent<Action, Axis>: Component where Action: GameActionProtocol, Axis: AxisIDProtocol {
    public var state: InputState<Action, Axis>

    public init(state: InputState<Action, Axis> = InputState()) {
        self.state = state
    }
}

@available(iOS 17.0, macOS 14.0, tvOS 17.0, visionOS 1.0, *)
@MainActor
public final class AxisInputSystem<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    private var query = EntityQuery(where: .has(AxisInputComponent<Action, Axis>.self))
    private let router: InputRouter<Action, Axis>

    public init(router: InputRouter<Action, Axis>) {
        self.router = router
    }

    public func update(scene: Scene, context: SceneUpdateContext) {
        let snapshot = router.update(deltaTime: context.deltaTime)
        scene.performQuery(query).forEach { entity in
            var component = entity.components[AxisInputComponent<Action, Axis>.self] ?? AxisInputComponent()
            component.state = snapshot
            entity.components[AxisInputComponent<Action, Axis>.self] = component
        }
    }
}

@available(iOS 17.0, macOS 14.0, tvOS 17.0, visionOS 1.0, *)
public struct MovementComponent<Action, Axis>: Component where Action: GameActionProtocol, Axis: AxisIDProtocol {
    public var horizontalAxis: Axis
    public var verticalAxis: Axis
    public var speed: Float

    public init(horizontalAxis: Axis, verticalAxis: Axis, speed: Float = 1) {
        self.horizontalAxis = horizontalAxis
        self.verticalAxis = verticalAxis
        self.speed = speed
    }
}

@available(iOS 17.0, macOS 14.0, tvOS 17.0, visionOS 1.0, *)
@MainActor
public final class MovementSystem<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    private var query = EntityQuery(where: .has(MovementComponent<Action, Axis>.self) && .has(Transform.self))
    private let router: InputRouter<Action, Axis>

    public init(router: InputRouter<Action, Axis>) {
        self.router = router
    }

    public func update(scene: Scene, context: SceneUpdateContext) {
        let state = router.state
        let delta = Float(context.deltaTime)
        scene.performQuery(query).forEach { entity in
            guard var transform = entity.components[Transform.self],
                  let movement = entity.components[MovementComponent<Action, Axis>.self] else { return }
            let dx = Float(state.value(for: movement.horizontalAxis)) * movement.speed * delta
            let dz = Float(state.value(for: movement.verticalAxis)) * movement.speed * delta
            transform.translation += SIMD3<Float>(dx, 0, dz)
            entity.components[Transform.self] = transform
        }
    }
}

@available(iOS 17.0, macOS 14.0, tvOS 17.0, visionOS 1.0, *)
public struct LookComponent<Action, Axis>: Component where Action: GameActionProtocol, Axis: AxisIDProtocol {
    public var yawAxis: Axis
    public var pitchAxis: Axis
    public var sensitivity: Float

    public init(yawAxis: Axis, pitchAxis: Axis, sensitivity: Float = 1) {
        self.yawAxis = yawAxis
        self.pitchAxis = pitchAxis
        self.sensitivity = sensitivity
    }
}

@available(iOS 17.0, macOS 14.0, tvOS 17.0, visionOS 1.0, *)
@MainActor
public final class LookSystem<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    private var query = EntityQuery(where: .has(LookComponent<Action, Axis>.self) && .has(Transform.self))
    private let router: InputRouter<Action, Axis>

    public init(router: InputRouter<Action, Axis>) {
        self.router = router
    }

    public func update(scene: Scene, context: SceneUpdateContext) {
        let state = router.state
        let delta = Float(context.deltaTime)
        scene.performQuery(query).forEach { entity in
            guard var transform = entity.components[Transform.self],
                  let component = entity.components[LookComponent<Action, Axis>.self] else { return }
            let yaw = Float(state.value(for: component.yawAxis)) * component.sensitivity * delta
            let pitch = Float(state.value(for: component.pitchAxis)) * component.sensitivity * delta
            transform.rotation *= simd_quatf(angle: yaw, axis: SIMD3<Float>(0, 1, 0))
            transform.rotation *= simd_quatf(angle: pitch, axis: SIMD3<Float>(1, 0, 0))
            entity.components[Transform.self] = transform
        }
    }
}

@available(iOS 17.0, macOS 14.0, tvOS 17.0, visionOS 1.0, *)
public struct ActionComponent<Action, Axis>: Component where Action: GameActionProtocol, Axis: AxisIDProtocol {
    public var action: Action
    public var edge: Edge

    public enum Edge: Sendable {
        case onPress
        case onRelease
        case continuous
    }

    public init(action: Action, edge: Edge = .onPress) {
        self.action = action
        self.edge = edge
    }
}

@available(iOS 17.0, macOS 14.0, tvOS 17.0, visionOS 1.0, *)
@MainActor
public final class ActionSystem<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    private var query = EntityQuery(where: .has(ActionComponent<Action, Axis>.self))
    private let router: InputRouter<Action, Axis>
    public var handler: ((Entity, ActionComponent<Action, Axis>.Edge) -> Void)?

    public init(router: InputRouter<Action, Axis>, handler: ((Entity, ActionComponent<Action, Axis>.Edge) -> Void)? = nil) {
        self.router = router
        self.handler = handler
    }

    public func update(scene: Scene, context: SceneUpdateContext) {
        let state = router.state
        scene.performQuery(query).forEach { entity in
            guard let component = entity.components[ActionComponent<Action, Axis>.self] else { return }
            switch component.edge {
            case .continuous:
                if state.isPressed(component.action) {
                    handler?(entity, .continuous)
                }
            case .onPress:
                if state.wasJustPressed(component.action) {
                    handler?(entity, .onPress)
                }
            case .onRelease:
                if state.wasJustReleased(component.action) {
                    handler?(entity, .onRelease)
                }
            }
        }
    }
}
#else
import AxisCore

public enum AxisRealityKitUnavailable {
    public static func reason() -> String { "RealityKit is not available on this platform." }
}
#endif
