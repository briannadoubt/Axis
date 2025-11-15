#if canImport(RealityKit)
import RealityKit
import AxisCore

@available(iOS 17.0, macOS 14.0, tvOS 17.0, visionOS 1.0, *)
@MainActor
public final class AxisInputPipeline<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    private let scene: Scene
    private let router: InputRouter<Action, Axis>
    private let inputSystem: AxisInputSystem<Action, Axis>
    private var movementSystems: [MovementSystem<Action, Axis>] = []
    private var lookSystems: [LookSystem<Action, Axis>] = []
    private var actionSystems: [ActionSystem<Action, Axis>] = []

    public init(scene: Scene, router: InputRouter<Action, Axis>) {
        self.scene = scene
        self.router = router
        self.inputSystem = AxisInputSystem(router: router)
    }

    public func installDefaultSystems(
        includeMovement: Bool = true,
        includeLook: Bool = true,
        includeActions: Bool = false,
        actionHandler: ((Entity, ActionComponent<Action, Axis>.Edge) -> Void)? = nil
    ) {
        if includeMovement {
            movementSystems.append(MovementSystem(router: router))
        }
        if includeLook {
            lookSystems.append(LookSystem(router: router))
        }
        if includeActions {
            actionSystems.append(ActionSystem(router: router, handler: actionHandler))
        }
    }

    public func addMovementSystem(_ system: MovementSystem<Action, Axis>) {
        movementSystems.append(system)
    }

    public func addLookSystem(_ system: LookSystem<Action, Axis>) {
        lookSystems.append(system)
    }

    public func addActionSystem(_ system: ActionSystem<Action, Axis>) {
        actionSystems.append(system)
    }

    public func update(context: SceneUpdateContext) {
        inputSystem.update(scene: scene, context: context)
        movementSystems.forEach { $0.update(scene: scene, context: context) }
        lookSystems.forEach { $0.update(scene: scene, context: context) }
        actionSystems.forEach { $0.update(scene: scene, context: context) }
    }
}
#endif
