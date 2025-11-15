# AxisMapDSL – Cookbook Examples

The result-builder APIs in `AxisMapDSL` let you author `InputMap` structures directly in Swift. Below are a few snippets you can drop into your game target or tests.

## Keyboard + Mouse FPS Layer
```swift
import AxisMapDSL

let fpsMap = InputMapDSL<GameAction, GameAxis>.map {
    InputMapDSL.layer(name: "movement", priority: 200) {
        InputMapDSL.binding(trigger: .init(element: .keyboard(.w)), target: .action(.moveForward))
        InputMapDSL.binding(trigger: .init(element: .keyboard(.s)), target: .action(.moveBackward))
        InputMapDSL.binding(trigger: .init(element: .keyboard(.space)), target: .action(.jump))
    }
    InputMapDSL.layer(name: "look", priority: 180) {
        InputMapDSL.binding(
            trigger: .init(element: .mouseAxis(.pointerDeltaX), kind: .axis, threshold: 0, comparison: .greaterThanOrEqual),
            target: .axis(.lookX),
            axisResponse: AxisResponse(scale: 0.7, deadzone: 0.08)
        )
        InputMapDSL.binding(
            trigger: .init(element: .mouseAxis(.pointerDeltaY), kind: .axis, threshold: 0, comparison: .greaterThanOrEqual),
            target: .axis(.lookY),
            axisResponse: AxisResponse(scale: -0.7, deadzone: 0.08)
        )
    }
}
```

## Controller Overlay Layer
```swift
let overlayLayer = InputMapDSL<GameAction, GameAxis>.layer(name: "overlay", priority: 300) {
    InputMapDSL.binding(
        trigger: .init(element: DeviceElementID(device: .touchOverlay("hud"), element: "button_jump")),
        target: .action(.jump)
    )
    InputMapDSL.binding(
        trigger: .init(element: DeviceElementID(device: .touchOverlay("hud"), element: "axis_lookX"), kind: .axis),
        target: .axis(.lookX)
    )
}
```

## Merging into JSON
```swift
let document = InputMapCodec.encodeToDocument(map: fpsMap, metadata: .init(name: "FPS", version: 1))
let data = try JSONEncoder().encode(document) // ship alongside other resources
```

See `AxisConfigSampleMaps` for a concrete example that feeds into the sample playground.
