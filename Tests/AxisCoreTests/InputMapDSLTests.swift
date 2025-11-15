import Testing
import AxisCore
import AxisMapDSL

private enum DSLAction: String, CaseIterable, GameActionProtocol {
    case jump
}

private enum DSLAxis: String, CaseIterable, AxisIDProtocol {
    case lookX
}

@Suite struct InputMapDSLTests {
    @Test func builderCreatesExpectedMap() throws {
        let map = InputMapDSL<DSLAction, DSLAxis>.map {
            InputMapDSL.layer(name: "gameplay", priority: 100) {
                InputMapDSL.binding(
                    trigger: InputTrigger(element: .keyboard(.space)),
                    target: .action(.jump)
                )
                InputMapDSL.binding(
                    trigger: InputTrigger(element: .mouseAxis(.pointerDeltaX), kind: .axis, threshold: 0, comparison: .greaterThanOrEqual),
                    target: .axis(.lookX),
                    axisResponse: AxisResponse(scale: 0.5, deadzone: 0.1, invert: false, curve: .linear, smoothing: 0.02)
                )
            }
        }

        #expect(map.layers.count == 1)
        #expect(map.layers.first?.bindings.count == 2)
        guard let actionBinding = map.layers.first?.bindings.first else {
            Issue.record("Missing binding")
            return
        }
        switch actionBinding.target {
        case let .action(action):
            #expect(action == .jump)
        default:
            Issue.record("Expected action binding")
        }
    }
}
