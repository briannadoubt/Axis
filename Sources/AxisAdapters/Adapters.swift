import Foundation
import AxisCore
#if os(macOS)
import CoreGraphics
#endif

open class AxisDeviceAdapter<Action, Axis>: NSObject where Action: GameActionProtocol, Axis: AxisIDProtocol {
    public let router: InputRouter<Action, Axis>
    public private(set) var isRunning = false

    public init(router: InputRouter<Action, Axis>) {
        self.router = router
    }

    open func start() {
        isRunning = true
    }

    open func stop() {
        isRunning = false
    }

    public func emit(_ event: InputEvent) {
        router.enqueue(event)
    }

    public func emitButton(element: DeviceElementID, pressed: Bool, value: Double = 1, timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime) {
        emit(.button(element: element, pressed: pressed, value: value, timestamp: timestamp))
    }

    public func emitAxis(element: DeviceElementID, value: Double, timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime) {
        emit(.axis(element: element, value: value, timestamp: timestamp))
    }
}

#if canImport(GameController)
import GameController

public struct ControllerDescriptor: Sendable {
    public enum Profile: String, Sendable {
        case extended
        case micro
        case unknown
    }

    public let identifier: String
    public let vendorName: String?
    public let profile: Profile
    public let supportedButtons: Set<ControllerButton>
    public let supportedAxes: Set<ControllerAxis>
}

public final class GCControllerAdapter<Action, Axis>: AxisDeviceAdapter<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    private var observers: [NSObjectProtocol] = []
    private var wiredControllers: Set<ObjectIdentifier> = []
    private var descriptors: [ObjectIdentifier: ControllerDescriptor] = [:]

    public var onControllerDidConnect: ((ControllerDescriptor) -> Void)?
    public var onControllerDidDisconnect: ((ControllerDescriptor) -> Void)?

    public var connectedControllers: [ControllerDescriptor] {
        Array(descriptors.values)
    }

    public override func start() {
        super.start()
        observers.append(NotificationCenter.default.addObserver(forName: .GCControllerDidConnect, object: nil, queue: .main) { [weak self] note in
            guard let controller = note.object as? GCController else { return }
            self?.wire(controller)
        })

        observers.append(NotificationCenter.default.addObserver(forName: .GCControllerDidDisconnect, object: nil, queue: .main) { [weak self] note in
            guard let controller = note.object as? GCController else { return }
            self?.unwire(controller)
        })

        GCController.startWirelessControllerDiscovery(completionHandler: nil)
        for controller in GCController.controllers() {
            wire(controller)
        }
        AxisAdapterLogger.log(.info, "GCControllerAdapter started; \(GCController.controllers().count) controllers currently connected.")
    }

    public override func stop() {
        super.stop()
        for observer in observers {
            NotificationCenter.default.removeObserver(observer)
        }
        observers.removeAll()
        wiredControllers.removeAll()
        let existingDescriptors = descriptors.values
        descriptors.removeAll()
        existingDescriptors.forEach { descriptor in
            onControllerDidDisconnect?(descriptor)
        }
        AxisAdapterLogger.log(.info, "GCControllerAdapter stopped.")
    }

    private func wire(_ controller: GCController) {
        let id = identifier(for: controller)
        let objectID = ObjectIdentifier(controller)
        guard wiredControllers.insert(objectID).inserted else { return }

        controller.controllerPausedHandler = { [weak self] _ in
            self?.emitButton(element: .controllerButton(.pause, controllerID: id), pressed: true)
            self?.emitButton(element: .controllerButton(.pause, controllerID: id), pressed: false)
        }

        if let gamepad = controller.extendedGamepad {
            wire(gamepad: gamepad, controllerID: id)
        } else if let micro = controller.microGamepad {
            wire(microGamepad: micro, controllerID: id)
        }

        let descriptor = makeDescriptor(for: controller, identifier: id)
        descriptors[objectID] = descriptor
        onControllerDidConnect?(descriptor)
        AxisAdapterLogger.log(.info, "Controller connected: \(descriptor.identifier) [profile=\(descriptor.profile.rawValue)]")
    }

    private func unwire(_ controller: GCController) {
        let objectID = ObjectIdentifier(controller)
        wiredControllers.remove(objectID)
        if let descriptor = descriptors.removeValue(forKey: objectID) {
            onControllerDidDisconnect?(descriptor)
            AxisAdapterLogger.log(.info, "Controller disconnected: \(descriptor.identifier)")
        }
    }

    private func wire(gamepad: GCExtendedGamepad, controllerID: String) {
        func setupButton(_ button: GCControllerButtonInput?, mapped: ControllerButton) {
            button?.pressedChangedHandler = { [weak self] _, value, pressed in
                self?.emitButton(element: .controllerButton(mapped, controllerID: controllerID), pressed: pressed, value: Double(value))
            }
        }

        func setupStick(_ stick: GCControllerDirectionPad?, axisX: ControllerAxis, axisY: ControllerAxis) {
            stick?.valueChangedHandler = { [weak self] _, x, y in
                self?.emitAxis(element: .controllerAxis(axisX, controllerID: controllerID), value: Double(x))
                self?.emitAxis(element: .controllerAxis(axisY, controllerID: controllerID), value: Double(y))
            }
        }

        setupButton(gamepad.buttonA, mapped: .south)
        setupButton(gamepad.buttonB, mapped: .east)
        setupButton(gamepad.buttonX, mapped: .west)
        setupButton(gamepad.buttonY, mapped: .north)
        setupButton(gamepad.leftShoulder, mapped: .leftShoulder)
        setupButton(gamepad.rightShoulder, mapped: .rightShoulder)
        setupButton(gamepad.leftTrigger, mapped: .leftTrigger)
        setupButton(gamepad.rightTrigger, mapped: .rightTrigger)
        setupButton(gamepad.leftThumbstickButton, mapped: .leftThumbstick)
        setupButton(gamepad.rightThumbstickButton, mapped: .rightThumbstick)
        setupButton(gamepad.buttonMenu, mapped: .menu)
        setupButton(gamepad.buttonOptions, mapped: .options)
        setupButton(gamepad.buttonHome, mapped: .home)

        setupStick(gamepad.leftThumbstick, axisX: .leftStickX, axisY: .leftStickY)
        setupStick(gamepad.rightThumbstick, axisX: .rightStickX, axisY: .rightStickY)
        gamepad.dpad.valueChangedHandler = { [weak self] _, x, y in
            self?.emitAxis(element: .controllerAxis(.dpadX, controllerID: controllerID), value: Double(x))
            self?.emitAxis(element: .controllerAxis(.dpadY, controllerID: controllerID), value: Double(y))
        }
    }

    private func wire(microGamepad: GCMicroGamepad, controllerID: String) {
        microGamepad.buttonA.pressedChangedHandler = { [weak self] _, value, pressed in
            self?.emitButton(element: .controllerButton(.south, controllerID: controllerID), pressed: pressed, value: Double(value))
        }
        microGamepad.buttonX.pressedChangedHandler = { [weak self] _, value, pressed in
            self?.emitButton(element: .controllerButton(.west, controllerID: controllerID), pressed: pressed, value: Double(value))
        }
        microGamepad.dpad.valueChangedHandler = { [weak self] _, x, y in
            self?.emitAxis(element: .controllerAxis(.dpadX, controllerID: controllerID), value: Double(x))
            self?.emitAxis(element: .controllerAxis(.dpadY, controllerID: controllerID), value: Double(y))
        }
    }

    private func makeDescriptor(for controller: GCController, identifier: String) -> ControllerDescriptor {
        var buttons = Set<ControllerButton>()
        var axes = Set<ControllerAxis>()
        var profile: ControllerDescriptor.Profile = .unknown

        if controller.extendedGamepad != nil {
            profile = .extended
            buttons.formUnion([.south, .east, .west, .north, .leftShoulder, .rightShoulder, .leftTrigger, .rightTrigger, .leftThumbstick, .rightThumbstick, .menu, .options, .home])
            axes.formUnion([.leftStickX, .leftStickY, .rightStickX, .rightStickY, .dpadX, .dpadY])
        } else if controller.microGamepad != nil {
            profile = .micro
            buttons.formUnion([.south, .west, .menu])
            axes.formUnion([.dpadX, .dpadY])
        }

        return ControllerDescriptor(
            identifier: identifier,
            vendorName: controller.vendorName,
            profile: profile,
            supportedButtons: buttons,
            supportedAxes: axes
        )
    }

    private func identifier(for controller: GCController) -> String {
        if let name = controller.vendorName, !name.isEmpty {
            return "controller_\(name.replacingOccurrences(of: " ", with: "_"))"
        }
        return "controller_\(ObjectIdentifier(controller).hashValue)"
    }
}

public final class KeyboardAdapter<Action, Axis>: AxisDeviceAdapter<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    private var observers: [NSObjectProtocol] = []

    public override func start() {
        super.start()
        observers.append(NotificationCenter.default.addObserver(forName: .GCKeyboardDidConnect, object: nil, queue: .main) { [weak self] note in
            guard let keyboard = note.object as? GCKeyboard else { return }
            self?.wire(keyboard: keyboard)
        })
        if let keyboard = GCKeyboard.coalesced {
            wire(keyboard: keyboard)
        }
    }

    public override func stop() {
        super.stop()
        for observer in observers {
            NotificationCenter.default.removeObserver(observer)
        }
        observers.removeAll()
    }

    private func wire(keyboard: GCKeyboard) {
        keyboard.keyboardInput?.keyChangedHandler = { [weak self] _, button, keyCode, pressed in
            guard let self else { return }
            let element = self.element(for: keyCode)
            self.emitButton(element: element, pressed: pressed, value: Double(button.value))
        }
    }

    private func element(for keyCode: GCKeyCode) -> DeviceElementID {
        let raw = UInt16(truncatingIfNeeded: keyCode.rawValue)
        if let key = KeyboardKey(rawValue: raw) {
            return .keyboard(key)
        }
        return .keyboard(customCode: raw)
    }
}

public final class MouseAdapter<Action, Axis>: AxisDeviceAdapter<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    private var observers: [NSObjectProtocol] = []
    private var locked = false

    public override func start() {
        super.start()
        observers.append(NotificationCenter.default.addObserver(forName: .GCMouseDidConnect, object: nil, queue: .main) { [weak self] note in
            guard let mouse = note.object as? GCMouse else { return }
            self?.wire(mouse: mouse)
        })
        for mouse in GCMouse.mice() {
            wire(mouse: mouse)
        }
    }

    public override func stop() {
        super.stop()
        for observer in observers {
            NotificationCenter.default.removeObserver(observer)
        }
        observers.removeAll()
        if locked {
            unlockPointer()
        }
    }

    private func wire(mouse: GCMouse) {
        let device = deviceIdentifier(for: mouse)
        mouse.mouseInput?.leftButton.pressedChangedHandler = { [weak self] _, value, pressed in
            self?.emitButton(element: .mouseButton(.left, device: device), pressed: pressed, value: Double(value))
        }
        mouse.mouseInput?.rightButton?.pressedChangedHandler = { [weak self] _, value, pressed in
            self?.emitButton(element: .mouseButton(.right, device: device), pressed: pressed, value: Double(value))
        }
        mouse.mouseInput?.middleButton?.pressedChangedHandler = { [weak self] _, value, pressed in
            self?.emitButton(element: .mouseButton(.middle, device: device), pressed: pressed, value: Double(value))
        }
        mouse.mouseInput?.mouseMovedHandler = { [weak self] _, deltaX, deltaY in
            guard let self else { return }
            self.emitAxis(element: .mouseAxis(.pointerDeltaX, device: device), value: Double(deltaX))
            self.emitAxis(element: .mouseAxis(.pointerDeltaY, device: device), value: Double(deltaY))
        }
        mouse.mouseInput?.scroll.valueChangedHandler = { [weak self] _, x, y in
            guard let self else { return }
            self.emitAxis(element: .mouseAxis(.scrollX, device: device), value: Double(x))
            self.emitAxis(element: .mouseAxis(.scrollY, device: device), value: Double(y))
        }
    }

    #if os(macOS)
    public func lockPointer() {
        guard !locked else { return }
        CGAssociateMouseAndMouseCursorPosition(boolean_t(0))
        CGDisplayHideCursor(CGMainDisplayID())
        locked = true
    }

    public func unlockPointer() {
        guard locked else { return }
        CGAssociateMouseAndMouseCursorPosition(boolean_t(1))
        CGDisplayShowCursor(CGMainDisplayID())
        locked = false
    }
    #else
    public func lockPointer() {}
    public func unlockPointer() {}
    #endif

    private func deviceIdentifier(for mouse: GCMouse) -> InputDevice {
        if let name = mouse.vendorName, !name.isEmpty {
            return .custom("mouse_\(name.replacingOccurrences(of: " ", with: "_"))")
        }
        return .mouse
    }
}

public final class TVRemoteAdapter<Action, Axis>: AxisDeviceAdapter<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    private var observers: [NSObjectProtocol] = []

    public override func start() {
        super.start()
        observers.append(NotificationCenter.default.addObserver(forName: .GCControllerDidConnect, object: nil, queue: .main) { [weak self] note in
            guard let controller = note.object as? GCController, let remote = controller.microGamepad else { return }
            self?.wire(remote: remote, identifier: controller.vendorName ?? "siri_remote")
        })

        for controller in GCController.controllers() {
            if let remote = controller.microGamepad {
                wire(remote: remote, identifier: controller.vendorName ?? "siri_remote")
            }
        }
    }

    public override func stop() {
        super.stop()
        for observer in observers {
            NotificationCenter.default.removeObserver(observer)
        }
        observers.removeAll()
    }

    private func wire(remote: GCMicroGamepad, identifier: String) {
        let device = remoteDeviceIdentifier(from: identifier)
        remote.allowsRotation = true
        remote.reportsAbsoluteDpadValues = false
        remote.dpad.valueChangedHandler = { [weak self] _, x, y in
            self?.emitAxis(element: .tvRemoteAxis(.dpadX, device: device), value: Double(x))
            self?.emitAxis(element: .tvRemoteAxis(.dpadY, device: device), value: Double(y))
        }
        remote.buttonA.pressedChangedHandler = { [weak self] _, value, pressed in
            self?.emitButton(element: .tvRemoteButton(.select, device: device), pressed: pressed, value: Double(value))
        }
        remote.buttonX.pressedChangedHandler = { [weak self] _, value, pressed in
            self?.emitButton(element: .tvRemoteButton(.menu, device: device), pressed: pressed, value: Double(value))
        }
        remote.buttonMenu.pressedChangedHandler = { [weak self] _, value, pressed in
            self?.emitButton(element: .tvRemoteButton(.home, device: device), pressed: pressed, value: Double(value))
        }
    }

    private func remoteDeviceIdentifier(from raw: String) -> InputDevice {
        let normalized = raw.replacingOccurrences(of: " ", with: "_")
        return .custom("tvremote_\(normalized)")
    }
}

#if os(iOS) || os(tvOS)
@available(iOS 15.0, tvOS 15.0, *)
public final class TouchVirtualControllerAdapter<Action, Axis>: AxisDeviceAdapter<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    private var controller: GCVirtualController?
    private let configurationProvider: () -> GCVirtualController.Configuration
    private let controllerAdapter: GCControllerAdapter<Action, Axis>
    private let managesControllerAdapter: Bool

    public init(
        router: InputRouter<Action, Axis>,
        controllerAdapter: GCControllerAdapter<Action, Axis>? = nil,
        configurationProvider: @escaping () -> GCVirtualController.Configuration = { .init() }
    ) {
        if let adapter = controllerAdapter {
            self.controllerAdapter = adapter
            self.managesControllerAdapter = false
        } else {
            self.controllerAdapter = GCControllerAdapter(router: router)
            self.managesControllerAdapter = true
        }
        self.configurationProvider = configurationProvider
        super.init(router: router)
    }

    public override func start() {
        super.start()
        if managesControllerAdapter {
            controllerAdapter.start()
        }
        let configuration = configurationProvider()
        let controller = GCVirtualController(configuration: configuration)
        controller.connect { error in
            if let error {
                AxisAdapterLogger.log(.error, "Virtual controller failed to connect: \(error.localizedDescription)")
            } else {
                AxisAdapterLogger.log(.info, "Virtual controller connected with configuration: \(String(describing: configuration))")
            }
        }
        self.controller = controller
    }

    public override func stop() {
        super.stop()
        if managesControllerAdapter {
            controllerAdapter.stop()
        }
        controller?.disconnect()
        controller = nil
    }
}
#endif

#endif

#if os(visionOS)
import RealityKit

@available(visionOS 1.0, *)
public final class SpatialControllerAdapter<Action, Axis>: AxisDeviceAdapter<Action, Axis> where Action: GameActionProtocol, Axis: AxisIDProtocol {
    public enum Hand: String, Sendable {
        case left
        case right
        case unknown
    }

    private var currentHand: Hand = .unknown

    public override func start() {
        super.start()
        currentHand = .unknown
    }

    public func update(hand: Hand, positionDelta: SIMD3<Float>) {
        currentHand = hand
        let device: InputDevice = .spatial
        emitAxis(element: DeviceElementID(device: device, element: "hand_\(hand.rawValue)_dx"), value: Double(positionDelta.x))
        emitAxis(element: DeviceElementID(device: device, element: "hand_\(hand.rawValue)_dy"), value: Double(positionDelta.y))
        emitAxis(element: DeviceElementID(device: device, element: "hand_\(hand.rawValue)_dz"), value: Double(positionDelta.z))
    }

    public func setPinch(pressed: Bool) {
        emitButton(element: DeviceElementID(device: .spatial, element: "pinch_\(currentHand.rawValue)"), pressed: pressed)
    }
}
#endif
