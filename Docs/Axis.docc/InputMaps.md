# Input Maps in Practice

@Metadata {
    @DisplayName("Input Maps in Practice")
}

Axis ships with JSON defaults, but the new ``AxisMapDSL`` lets you generate `InputLayer`s declaratively in Swift. Once you have an `InputMap`, encode it with ``AxisConfig/InputMapCodec`` to share it with other teams.

```swift
import AxisMapDSL

let runtimeMap = InputMapDSL<GameAction, GameAxis>.map {
    InputMapDSL.layer(name: "overlay", priority: 300) {
        InputMapDSL.binding(
            trigger: .init(element: DeviceElementID(device: .touchOverlay("hud"), element: "button_jump")),
            target: .action(.jump)
        )
    }
}
```

Generate schema-validated JSON straight from your DSL map:
```swift
let document = InputMapCodec.encodeToDocument(map: runtimeMap, metadata: .init(name: "HUD", version: 1))
let data = try JSONEncoder().encode(document)
```

Pair the DSL with the `AxisTool` CLI:

```bash
swift run AxisTool validate Sources/AxisConfig/Resources/KeyboardDefault.json
swift run AxisTool stats Sources/AxisConfig/Resources/GamepadDefault.json --json
```

The sample playground already merges the DSL sample defined in ``AxisConfig/AxesConfigSampleMaps`` so you can tweak bindings live.
