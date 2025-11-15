import Testing
@testable import AxisCore
@testable import AxisConfig
@testable import AxisHaptics

private enum TestAction: String, CaseIterable, GameActionProtocol {
    case jump
    case attack
    case menu
}

private enum TestAxis: String, CaseIterable, AxisIDProtocol {
    case moveX
    case moveY
    case lookX
    case lookY
}

@Suite struct InputRouterTests {
    @Test func actionEdges() throws {
        let jumpBinding = InputBinding<TestAction, TestAxis>(
            trigger: InputTrigger(element: DeviceElementID(device: "keyboard", element: "key_44")),
            target: .action(.jump)
        )
        let map = InputMap(layers: [InputLayer(name: "gameplay", priority: 1, bindings: [jumpBinding])])
        let router = InputRouter<TestAction, TestAxis>(map: map)

        router.enqueue(InputEvent(elementID: DeviceElementID(device: "keyboard", element: "key_44"), value: .button(pressed: true, value: 1)))
        var state = router.update(deltaTime: 1 / 120)
        #expect(state.isPressed(.jump))
        #expect(state.wasJustPressed(.jump))

        router.enqueue(InputEvent(elementID: DeviceElementID(device: "keyboard", element: "key_44"), value: .button(pressed: false, value: 0)))
        state = router.update(deltaTime: 1 / 120)
        #expect(!state.isPressed(.jump))
        #expect(state.wasJustReleased(.jump))
    }

    @Test func axisResponseSmoothing() throws {
        let axisBinding = InputBinding<TestAction, TestAxis>(
            trigger: InputTrigger(element: DeviceElementID(device: "mouse", element: "pointer_delta_x"), kind: .axis),
            target: .axis(.moveX),
            axisResponse: AxisResponse(scale: 1, deadzone: 0, invert: false, curve: .linear, smoothing: 0.2)
        )
        let map = InputMap(layers: [InputLayer(name: "mouse", priority: 1, bindings: [axisBinding])])
        let router = InputRouter<TestAction, TestAxis>(map: map)

        router.enqueue(InputEvent(elementID: DeviceElementID(device: "mouse", element: "pointer_delta_x"), value: .axis(1)))
        let state = router.update(deltaTime: 0.1)
        #expect(state.value(for: .moveX) == 0.5, "With smoothing=0.2 and delta=0.1 the value should be half of the input.")
    }
}

@Suite struct ConfigCodecTests {
    @Test func roundTrip() throws {
        let binding = InputBinding<TestAction, TestAxis>(
            trigger: InputTrigger(element: DeviceElementID(device: "controller_1", element: "button_a")),
            target: .action(.attack)
        )
        let map = InputMap<TestAction, TestAxis>(layers: [InputLayer(name: "core", priority: 10, bindings: [binding])])
        let data = try InputMapCodec<TestAction, TestAxis>.encode(map: map)
        let decoded = try InputMapCodec<TestAction, TestAxis>.decode(
            from: data,
            actionResolver: { TestAction(rawValue: $0) },
            axisResolver: { TestAxis(rawValue: $0) }
        )
        #expect(!decoded.layers.isEmpty)
        #expect(decoded.layers.first?.bindings.count == 1)
    }

    @Test func loadDefaultResources() throws {
        let loader = InputMapLoader<TestAction, TestAxis>()
        let (map, issues) = try loader.loadValidated(
            resource: AxisConfigResources.keyboard,
            actionResolver: { TestAction(rawValue: $0) },
            axisResolver: { TestAxis(rawValue: $0) }
        )
        #expect(!map.layers.isEmpty)
        #expect(issues.allSatisfy { $0.severity == .warning })

        let validatorIssues = InputMapValidator.validate(
            map: map,
            requiredActions: [.jump, .attack],
            requiredAxes: [.moveX, .moveY]
        )
        #expect(validatorIssues.isEmpty)
    }
}

@Suite struct HapticsManagerTests {
    @Test func registrationAndPlayback() async throws {
        let manager = HapticsManager()
        try await manager.useDriver(NoOpHapticsDriver())
        let pattern = HapticPattern(identifier: "weapon_fire", style: .pulse, intensity: 0.8, duration: 0.05)
        await manager.register(pattern)
        try await manager.play("weapon_fire")
    }
}

@Suite struct InputRemapperTests {
    @Test func captureNextButton() async throws {
        let router = InputRouter<TestAction, TestAxis>()
        let remapper = InputRemapper(router: router)

        let trigger = try await withCheckedThrowingContinuation { continuation in
            do {
                try remapper.listenForNextInput(timeout: 1) { result in
                    continuation.resume(with: result)
                }
                router.enqueue(.keyboard(.space, pressed: true))
                _ = router.update(deltaTime: 1 / 60)
            } catch {
                continuation.resume(throwing: error)
            }
        }

        #expect(trigger.kind == .button)
        #expect(trigger.element.element.contains("key_"))
    }
}
