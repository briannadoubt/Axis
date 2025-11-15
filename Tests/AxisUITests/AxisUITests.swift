import Testing
import AxisCore
@testable import AxisUI

@Suite struct AxisTouchOverlayContextTests {
    @Test func sendButtonAndAxisInvokeHandlers() async throws {
        var pressedPayload: (String, Bool, Double)?
        var axisPayload: (String, Double)?
        let context = AxisTouchOverlayContext(
            pressHandler: { identifier, pressed, value in
                pressedPayload = (identifier, pressed, value)
            },
            axisHandler: { identifier, value in
                axisPayload = (identifier, value)
            }
        )

        context.sendButton("jump", pressed: true, value: 0.9)
        context.sendAxis("lookX", value: -0.4)

        #expect(pressedPayload?.0 == "jump")
        #expect(pressedPayload?.1 == true)
        #expect(pressedPayload?.2 == 0.9)
        #expect(axisPayload?.0 == "lookX")
        #expect(axisPayload?.1 == -0.4)
    }
}
