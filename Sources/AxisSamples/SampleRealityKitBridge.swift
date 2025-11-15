#if canImport(RealityKit)
import RealityKit
import AxisRealityKit
import AxisCore

@available(iOS 17.0, macOS 14.0, tvOS 17.0, visionOS 1.0, *)
@MainActor
public enum AxisSampleRealityBridge {
    public static func installPipeline(on scene: Scene, router: InputRouter<AxisSampleAction, AxisSampleAxis>) -> AxisInputPipeline<AxisSampleAction, AxisSampleAxis> {
        let pipeline = AxisInputPipeline(scene: scene, router: router)
        pipeline.installDefaultSystems(includeMovement: true, includeLook: true, includeActions: true) { entity, edge in
            guard edge == .onPress else { return }
            print("[AxisSamples] Action triggered on entity: \(entity.name)")
        }
        return pipeline
    }
}
#endif
