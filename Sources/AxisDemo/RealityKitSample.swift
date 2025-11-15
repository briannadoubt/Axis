#if canImport(RealityKit)
import RealityKit
import AxisCore
import AxisRealityKit

public enum SampleAction: String, CaseIterable, GameActionProtocol {
    case jump
    case interact
}

public enum SampleAxis: String, CaseIterable, AxisIDProtocol {
    case moveX
    case moveY
    case lookX
    case lookY
}

@available(iOS 17.0, macOS 14.0, tvOS 17.0, visionOS 1.0, *)
@MainActor
public enum AxisRealityKitSample {
    public static func configureScene(_ scene: Scene) -> AxisInputPipeline<SampleAction, SampleAxis> {
        let router = InputRouter<SampleAction, SampleAxis>()
        let pipeline = AxisInputPipeline(scene: scene, router: router)
        pipeline.installDefaultSystems(includeMovement: true, includeLook: true, includeActions: true) { entity, edge in
            if edge == .onPress {
                print("[AxisRealityKitSample] Action triggered on entity: \(entity.name)")
            }
        }

        let anchor = AnchorEntity(world: .zero)
        let cube = ModelEntity(mesh: .generateBox(size: 0.25))
        cube.name = "Player"
        cube.components[MovementComponent<SampleAction, SampleAxis>.self] = MovementComponent(horizontalAxis: .moveX, verticalAxis: .moveY, speed: 1.5)
        cube.components[LookComponent<SampleAction, SampleAxis>.self] = LookComponent(yawAxis: .lookX, pitchAxis: .lookY, sensitivity: 2)
        cube.components[ActionComponent<SampleAction, SampleAxis>.self] = ActionComponent(action: .jump)
        anchor.addChild(cube)
        scene.addAnchor(anchor)

        return pipeline
    }
}
#endif
