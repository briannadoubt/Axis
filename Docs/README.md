# Axis Developer Guide

## Module Overview
- **AxisCore** – generic action/axis definitions, router, remapper utilities.
- **AxisAdapters** – device adapters (GameController, keyboard, mouse, tvOS remote, touch overlay/virtual, spatial) plus logging helpers.
- **AxisConfig** – JSON map codec, loader/validator, packaged default maps.
- **AxisHaptics** – haptic manager, pattern library, CoreHaptics + controller drivers.
- **AxisRealityKit** – components/systems/pipeline to feed RealityKit scenes.
- **AxisDemo** – command-line/demo utilities and RealityKit sample glue.

## Getting Started
1. **Define actions & axes**
   ```swift
   enum GameAction: String, CaseIterable, GameActionProtocol { case jump, attack }
   enum GameAxis: String, CaseIterable, AxisIDProtocol { case moveX, moveY }
   ```
2. **Load a map**
   ```swift
   let loader = InputMapLoader<GameAction, GameAxis>()
   let (map, _) = try loader.loadValidated(
       resource: AxisConfigResources.keyboard,
       actionResolver: GameAction.init(rawValue:),
       axisResolver: GameAxis.init(rawValue:)
   )
   let router = InputRouter<GameAction, GameAxis>(map: map)
   ```
3. **Wire adapters** – instantiate `GCControllerAdapter`, `KeyboardAdapter`, etc., passing the router.
4. **Hook gameplay** – poll `router.update(deltaTime:)` every frame and query `InputState`.

## Remapping Workflow
- Use `InputRemapper` to capture the next physical input and build new `InputBinding`s.
- Update an `InputLayer`, then write JSON using `InputMapCodec.encode` for persistence.
- Custom SwiftUI overlays can drive `TouchOverlayAdapter` to emit virtual buttons/axes.

## RealityKit Integration
See `AxisRealityKitSample.configureScene(_:)`. Create an `AxisInputPipeline`, attach movement/look/action components to entities, and call `pipeline.update(context:)` from your `System` or frame loop.

## Haptics
Register patterns via `HapticsManager.shared.register(_:)`, then play them with controllers (GameController driver) or CoreHaptics-powered devices.

## Resources
- `Sources/AxisConfig/Resources/KeyboardDefault.json`
- `Sources/AxisConfig/Resources/GamepadDefault.json`
- `Sources/AxisConfig/Resources/TVRemoteDefault.json`
- `swift run AxisSampleApp` – SwiftUI playground showcasing adapters, haptics, and touch overlays via the `AxisSamples` helper library.
- `AxisDebugOverlay` + `swift run AxisMonitor` – opt-in telemetry HUD + CLI monitor (set `AXIS_TELEMETRY_EXPORT_PATH` to stream events to a JSONL file).
- `AxisPresets` – import the target and call `AxisPresetFactory.makeFirstPersonPreset` to bootstrap routers, adapters, and curated `InputMap` defaults with validation issues.
- `AxisMapDSL` + `AxisTool` – declarative Swift builders for maps plus CLI commands (`validate`, `merge`, `schema`).
- `Docs/DSLExamples.md` – copy/paste-ready result-builder examples for keyboards, controllers, and overlays.
- `Docs/Axis.docc` – DocC catalog with the "Getting Started" tutorial and the "Input Maps in Practice" article. Run `swift package generate-documentation --target Axis --output-path build/Axis.doccarchive` to browse it locally.
