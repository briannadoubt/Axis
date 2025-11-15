# Axis Overview

@Metadata {
    @DisplayName("Axis Overview")
}

Axis unifies keyboard, mouse, controller, tvOS remote, touch, and spatial input so you can route everything through a single `InputRouter` instance. The package is split into small modules:

- ``AxisCore`` — actions/axes protocols, input router/state, remapper utilities.
- ``AxisAdapters`` — GameController/keyboard/mouse/tvOS/touch/spatial adapters.
- ``AxisConfig`` — JSON codecs, validators, loaders, and the DSL-powered sample map.
- ``AxisHaptics`` — drivers and the shared `HapticsManager`.
- ``AxisRealityKit`` — components/systems to push Axis state into RealityKit scenes.
- ``AxisUI`` — SwiftUI modifiers and reusable touch overlays.

## Topics

### First Steps
- <doc:GettingStarted>
- <doc:InputMaps>

### Key Symbols
- ``AxisCore/InputRouter``
- ``AxisConfig/InputMapLoader``
- ``AxisAdapters/AxisDeviceAdapter``
- ``AxisHaptics/HapticsManager``
- ``AxisMapDSL/InputMapDSL``
