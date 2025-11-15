# Axis

Axis is a modular Swift package that unifies keyboards, mice, game controllers, tvOS remotes, touch overlays, and spatial inputs into a single, type-safe API. It is designed for RealityKit-centric projects but stays platform-agnostic so the same bindings, haptics, and input layers behave consistently across iOS, macOS, tvOS, and visionOS.

## Highlights

- **Generic action/axis types** – Define your own enums and let `InputRouter` turn raw device signals into immutable frame snapshots.
- **Device adapters** – GameController, keyboard, mouse/pointer lock, tvOS remote, touch overlay, virtual controller, and spatial adapters feed the router automatically.
- **Config & remapping** – JSON-driven `InputMap` files (with built-in defaults) plus runtime loaders, validators, and a remapper helper for “press any key” UI flows.
- **Haptics** – Central manager with CoreHaptics + controller drivers, declarative pattern definitions, and resource-based pattern banks.
- **RealityKit bridge** – Components, systems, and a small pipeline helper wire Axis state into ECS-friendly movement/look/action systems.

## Package Layout

| Module | Notes |
| --- | --- |
| `AxisCore` | Actions/axes, router, bindings, event taps, remapper helper |
| `AxisAdapters` | Platform adapters + logging utilities |
| `AxisConfig` | Codec, loader/validator, packaged keyboard/gamepad/tvOS maps |
| `AxisHaptics` | Haptics manager, drivers, pattern translation |
| `AxisRealityKit` | Input component/system set and orchestration pipeline |
| `AxisUI` | SwiftUI modifiers and helper views (touch overlays, buttons, pads) |
| `AxisDemo` | Command-line demo + RealityKit sample glue |

## Quick Start

```swift
import AxisCore
import AxisConfig
import AxisAdapters

enum GameAction: String, CaseIterable, GameActionProtocol { case jump, attack }
enum GameAxis: String, CaseIterable, AxisIDProtocol { case moveX, moveY, lookX, lookY }

let loader = InputMapLoader<GameAction, GameAxis>()
let (map, _) = try loader.loadValidated(
    resource: AxisConfigResources.keyboard,
    actionResolver: GameAction.init(rawValue:),
    axisResolver: GameAxis.init(rawValue:)
)
let router = InputRouter<GameAction, GameAxis>(map: map)

let keyboard = KeyboardAdapter(router: router)
let mouse = MouseAdapter(router: router)
keyboard.start(); mouse.start()

// Each frame
let state = router.update(deltaTime: frameTime)
if state.wasJustPressed(.jump) {
    // …
}
```

## Sample Playground

- `swift run AxisSampleApp` launches a SwiftUI playground (macOS 14+/Apple platforms) that boots Keyboard/Mouse/GameController adapters, haptics, and a touch HUD with zero additional setup.
- The new `AxisSamples` library exposes `AxisSampleController`, `AxisSampleView`, and `AxisSampleRealityBridge` so you can embed the same experience inside your own apps or RealityKit scenes.
- The playground uses the packaged config defaults plus a runtime touch overlay layer, so you can test remapping/overrides in real time without editing JSON.
- Want the same experience in your own target? Import `AxisPresets` and call `AxisPresetFactory.makeFirstPersonPreset(actionResolver:axisResolver:)` to spin up a router, curated `InputMap`, adapter bootstrap helpers, and validation diagnostics in a single line.

## Developer Inspector & Telemetry

- `AxisDebug` ships a drop-in `AxisDebugOverlay` (visible in the sample playground) backed by `AxisTelemetryClient`/`AxisTelemetryCenter`. Attach the client to your router and call `router.updateWithTelemetry(...)` to stream connected devices, action edges, and axis deltas live.
- Set `AXIS_TELEMETRY_EXPORT_PATH=/tmp/axis-telemetry.log` before launching your app to mirror events to a JSONL file. Use `swift run AxisMonitor` (or `swift run AxisMonitor /tmp/axis-telemetry.log`) to tail the feed from a separate terminal/CI host.
- Telemetry is opt-in and adds near-zero overhead when disabled; keep it behind `#if DEBUG` if you only want the overlay during development.

## Device Adapters

- **GCControllerAdapter** – Handles connect/disconnect, emits strongly typed buttons/axes, and surfaces metadata via `ControllerDescriptor`.
- **KeyboardAdapter** – Uses GCKeyboard, normalizes key codes into `DeviceElementID.keyboard(..)` identifiers.
- **MouseAdapter** – Supports pointer lock on macOS (CGAssociateMouse…), scroll axes, delta zeroing, and per-device IDs.
- **TVRemoteAdapter** – Maps Siri Remote d-pad, select/menu/home buttons with consistent naming.
- **TouchVirtualControllerAdapter** – Boots a `GCVirtualController`, optionally re-using an existing GC adapter.
- **TouchOverlayAdapter** – Lets SwiftUI overlays emit custom buttons/axes (e.g. on-screen HUDs).
- **SpatialControllerAdapter** – Emits per-hand deltas/pinch signals for visionOS controllers or hand tracking.

Each adapter inherits from `AxisDeviceAdapter`, giving you `emit(InputEvent)` helpers and a shared logging hook (`AxisAdapterLogger`).

## Input Maps & Remapping

1. **Author configs** – Use the JSON schema in `AxisConfig/Resources` as a reference. Bindings are layered (`InputLayer`) with priorities and optional consumption flags.
2. **Load & validate** – `InputMapLoader.loadValidated` returns both the map and warning/error diagnostics (`InputMapValidationIssue`).
3. **Runtime overrides** – Append new layers, tweak responses, then persist via `InputMapCodec.encode`.
4. **Remap UIs** – `InputRemapper` registers an event tap on the router and completes with the next `InputTrigger`, so a SwiftUI/RealityKit overlay can capture the next button/axis effortlessly.

### Swift DSL + CLI tooling

```swift
import AxisMapDSL

let gameplay = InputMapDSL<GameAction, GameAxis>.map {
    InputMapDSL.layer(name: "movement", priority: 150) {
        InputMapDSL.binding(trigger: .init(element: .keyboard(.space)), target: .action(.jump))
        InputMapDSL.binding(
            trigger: .init(element: .mouseAxis(.pointerDeltaX), kind: .axis, threshold: 0, comparison: .greaterThanOrEqual),
            target: .axis(.lookX),
            axisResponse: AxisResponse(scale: 0.6, deadzone: 0.08)
        )
    }
}
```

- `swift run AxisTool validate Sources/AxisConfig/Resources/KeyboardDefault.json`
- `swift run AxisTool merge Base.json Overrides.json > Combined.json`
- `swift run AxisTool schema --output Schemas/InputMap.schema.json`
- `swift run AxisTool stats Sources/AxisConfig/Resources/GamepadDefault.json --details`

`scripts/check.sh` regenerates the schema and fails if `Schemas/InputMap.schema.json` is stale, so CI enforces consistency.

More cookbook snippets live in `Docs/DSLExamples.md`.

## DocC Tutorials

- Generate the DocC archive locally with `swift package generate-documentation --target Axis --output-path build/Axis.doccarchive`.
- Open the archive in Xcode to browse the **Axis Tutorials** (`Docs/Axis.docc`), including “Getting Started with Axis” and “Input Maps in Practice”.
- The `docs` GitHub Actions workflow already emits the archive as an artifact for every manual run.

## Haptics

```swift
let manager = HapticsManager.shared
await manager.register(HapticPattern(identifier: "dash", style: .impact, intensity: 0.9, duration: 0.08))
try await manager.useDriver(CoreHapticsDriver())
try await manager.play("dash")
```

- **Drivers**: `GameControllerHapticsDriver` (GameController haptics/localities) and `CoreHapticsDriver` (CHHapticEngine) share the same `HapticPattern` definitions.
- **Patterns**: Write JSON pattern catalogs or register at runtime—each pattern declares style, intensity, duration, and loop behavior.

## RealityKit Integration

```swift
import AxisRealityKit

@MainActor
func bootstrap(scene: Scene) -> AxisInputPipeline<GameAction, GameAxis> {
    let router = InputRouter<GameAction, GameAxis>()
    let pipeline = AxisInputPipeline(scene: scene, router: router)
    pipeline.installDefaultSystems(includeMovement: true, includeLook: true, includeActions: true) { entity, edge in
        if edge == .onPress { print("Action triggered on \(entity.name)") }
    }
    return pipeline
}
```

Attach `MovementComponent` / `LookComponent` / `ActionComponent` to entities, then invoke `pipeline.update(context:)` from your RealityKit system loop. See `Sources/AxisDemo/RealityKitSample.swift` for a drop-in reference scene.

## SwiftUI Touch Overlays & Virtual Controllers

Import `AxisUI` and attach the overlay modifier once:

```swift
import AxisUI

struct HUD: View {
    let router: InputRouter<GameAction, GameAxis>

    var body: some View {
        ZStack {
            AxisTouchPad(axisX: "lookX", axisY: "lookY") {
                Circle().fill(.white.opacity(0.2)).frame(width: 120, height: 120)
            }
            AxisTouchButton(identifier: "jump") {
                Text("Jump").padding().background(.white.opacity(0.3)).clipShape(Capsule())
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            .padding()
        }
        .axisTouchOverlay(id: "hud", router: router)
    }
}
```

`AxisTouchOverlayModifier` wires a `TouchOverlayAdapter` into the environment so any view can call `AxisTouchOverlayContext.sendButton/Axis`. Use the provided `AxisTouchButton` / `AxisTouchPad` helpers or roll your own.

Hook SwiftUI or UIKit controls into `TouchOverlayAdapter`:

```swift
let overlay = TouchOverlayAdapter<GameAction, GameAxis>(router: router, overlayID: "hud")
overlay.pressButton("jump", pressed: true)
overlay.updateAxis("lookX", value: 0.5)
```

For virtual sticks/buttons, configure `TouchVirtualControllerAdapter` with a `GCVirtualController.Configuration` builder.

## Testing & Tooling

- `swift test` exercises router edges, smoothing, config round-trips, remapper flows, and haptic registration.
- `make check` runs the same parallel `swift test` suite that our CI uses; add `lint`/`docs` targets locally if you have `swiftformat` or want to preview DocC output.
- `InputMapValidator.validate(map:requiredActions:requiredAxes:)` is handy in your own tests/build scripts to ensure every action/axis is bound before shipping.
- See `CONTRIBUTING.md` for CI workflow details (`build-and-test`, `lint`, `docs`).

## Roadmap Ideas

- Full CoreHaptics pattern authoring DSL & pattern packs.
- SwiftUI remapping overlay (visual layer editing, drag-and-drop).
- Sample games showcasing multi-layer context switching (UI vs gameplay vs vehicles).
- Additional adapters (visionOS pinch gestures, accessibility inputs).

---
Axis is still evolving—feedback and contributions are welcome! Open an issue or start a discussion with your use case so we can keep the API aligned with real projects.
