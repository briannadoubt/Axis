import Foundation
import AxisCore

public struct TouchOverlayElement: Hashable, Sendable {
    public enum Kind: String, Sendable {
        case button
        case axis
    }

    public let identifier: String
    public let kind: Kind

    public init(identifier: String, kind: Kind) {
        self.identifier = identifier
        self.kind = kind
    }
}

public final class TouchOverlayAdapter<Action, Axis>: AxisDeviceAdapter<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    private let overlayID: String
    private var device: InputDevice { .touchOverlay(overlayID) }

    public init(router: InputRouter<Action, Axis>, overlayID: String = "default") {
        self.overlayID = overlayID
        super.init(router: router)
    }

    public func pressButton(_ identifier: String, pressed: Bool, value: Double = 1) {
        let element = DeviceElementID(device: device, element: "button_\(identifier)")
        emitButton(element: element, pressed: pressed, value: value)
    }

    public func updateAxis(_ identifier: String, value: Double) {
        let element = DeviceElementID(device: device, element: "axis_\(identifier)")
        emitAxis(element: element, value: value)
    }
}
