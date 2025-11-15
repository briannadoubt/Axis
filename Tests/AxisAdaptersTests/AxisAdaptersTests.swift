import Testing
@testable import AxisAdapters
@testable import AxisCore
@testable import AxisTestSupport

private enum TestAction: String, CaseIterable, GameActionProtocol {
    case jump
}

private enum TestAxis: String, CaseIterable, AxisIDProtocol {
    case lookX
}

@Suite struct AxisDeviceAdapterTests {
    @Test func buttonEmissionUpdatesRouter() throws {
        let map: InputMap<TestAction, TestAxis> = InputTestMaps.makeActionMap(action: TestAction.jump, element: DeviceElementID.keyboard(.space))
        let harness = InputTestHarness<TestAction, TestAxis>(map: map)
        final class TestAdapter: AxisDeviceAdapter<TestAction, TestAxis> {}
        let adapter = TestAdapter(router: harness.router)

        adapter.emitButton(element: DeviceElementID.keyboard(.space), pressed: true)
        let snapshot = harness.router.update(deltaTime: 1 / 120)
        #expect(snapshot.wasJustPressed(TestAction.jump))
        adapter.emitButton(element: DeviceElementID.keyboard(.space), pressed: false)
        let snapshot2 = harness.router.update(deltaTime: 1 / 120)
        #expect(snapshot2.wasJustReleased(TestAction.jump))
    }
}

@Suite struct TouchOverlayAdapterTests {
    @Test func overlayRoutesButtonsAndAxes() throws {
        let map = InputMap<TestAction, TestAxis>(layers: [
            InputLayer(name: "overlay", priority: 200, bindings: [
                InputBinding(
                    trigger: InputTrigger(element: DeviceElementID(device: .touchOverlay("hud"), element: "button_jump")),
                    target: .action(.jump)
                ),
                InputBinding(
                    trigger: InputTrigger(element: DeviceElementID(device: .touchOverlay("hud"), element: "axis_lookX"), kind: .axis, threshold: 0, comparison: .greaterThanOrEqual),
                    target: .axis(.lookX)
                )
            ])
        ])
        let harness = InputTestHarness<TestAction, TestAxis>(map: map)
        let adapter = TouchOverlayAdapter(router: harness.router, overlayID: "hud")

        adapter.pressButton("jump", pressed: true)
        var snapshot = harness.router.update(deltaTime: 1 / 120)
        #expect(snapshot.isPressed(TestAction.jump))

        adapter.updateAxis("lookX", value: 0.75)
        snapshot = harness.router.update(deltaTime: 1 / 120)
        #expect(abs(snapshot.value(for: TestAxis.lookX) - 0.75) < 0.05)
    }
}
