# Axis – Project Plan
## 🎯 Overview
**Goal:** Create a Swift package named **Axis** that unifies all input types — controllers, keyboards, mice/pointers, Apple TV remotes, and touch/virtual controllers — into one ECS-friendly, platform-agnostic interface for RealityKit 4 and beyond.
### The system should:
- Automatically detect and manage all input devices.
- Provide a **single source of truth** (`InputState`) per frame.
- Use **no UIKit/AppKit** in core logic.
- Support **macOS pointer lock** via CoreGraphics APIs (no `NSResponder`).
- Expose strong-typed generic APIs for game-specific actions/axes.
- Offer **haptics/rumble**, **remapping**, and **modifiers/chords**.
- Run identically on iOS, macOS, tvOS, and visionOS.---
## 🧱 Package Structure
### Targets
- `AxisCore` – foundational types and protocols  
- `AxisAdapters` – platform/device adapters  
- `AxisRealityKit` – ECS bridge and systems  
- `AxisHaptics` – haptic pattern and driver logic  
- `AxisConfig` – mapping serialization  
- `AxisDemo` – sample app(s)---
## ⚙️ Core Protocols and Types
```swift
public protocol GameActionProtocol: Hashable, Sendable {
    var identifier: String { get }
}

public extension GameActionProtocol where Self: RawRepresentable, RawValue == String {
    var identifier: String { rawValue }
}

public protocol AxisIDProtocol: Hashable, Sendable {
    var identifier: String { get }
}

public extension AxisIDProtocol where Self: RawRepresentable, RawValue == String {
    var identifier: String { rawValue }
}
```
Example in a game target:
```swift
enum TacticsAction: String, CaseIterable, GameActionProtocol {
    case move, attack, defend, endTurn
}

enum TacticsAxis: String, CaseIterable, AxisIDProtocol {
    case moveX, moveY, lookX, lookY
}
```
Generic Input Types
```swift
struct InputState<Action: GameActionProtocol, Axis: AxisIDProtocol> { ... }
struct InputBinding<Action, Axis> { ... }
struct InputMap<Action, Axis> { ... }
final class InputRouter<Action, Axis> { ... }
```
Each frame, InputRouter.update(deltaTime:) fuses device snapshots → unified InputState.
## 🕹 Device Adapters (GameController-first)
### Controllers (GCControllerAdapter)
* Handles connect/disconnect notifications
* Maps extended profiles (sticks, triggers, buttons)
* Supports adaptive triggers and glyph remapping
### Keyboard (KeyboardAdapter)
* Uses GCKeyboard exclusively
* Handles key up/down, repeat, and chorded modifiers
* Combines modifiers (Shift, Cmd, etc.) with key codes
### Mouse / Pointer (MouseAdapter)
* Uses GCMouse when available
* macOS pointer lock via MacPointerServices:
  * CGDisplayHideCursor, CGDisplayShowCursor
  * CGAssociateMouseAndMouseCursorPosition(false)
  * Raw delta from CGEvent tap
  * Zero pointer delta each frame
* Prevent cross-screen drift by ignoring absolute positions when locked
### Apple TV Remote (TVRemoteAdapter)
* Maps D-pad and touch surface to axes/actions
* Handles click, long-press, swipe gestures
### Touch / Virtual Controller (TouchVirtualControllerAdapter)
* Uses GCVirtualController when available
* Custom SwiftUI overlay fallback
* Layout driven by JSON config
### VisionOS / Spatial (optional)
* Detects spatial controllers
* Handles volumetric-window input limitations gracefully
## 🧩 Input Model & ECS Pattern
* **Polling-based**; callbacks only enqueue deltas
* **Immutable snapshot** of InputState each frame
* **Layered InputMaps** for gameplay/UI/vehicles etc.
* **Axis/Action abstraction:** game-defined generics
* **Deadzones, smoothing, response curves, and filters** per binding
* **Modifiers and chords** supported for keyboard/controller combos
* **Action buffering** and edge detection
* **Focus ownership** (UI vs gameplay)
## 💥 Haptics / Rumble
* Controllers → GameController haptics/adaptive triggers
* Touch devices → CoreHaptics
* Configurable patterns:
```json
{
  "patterns": {
    "weapon_fire": { 
		"style": "pulse",
		"intensity": 0.8,
		"duration": 0.06,
	},
    "damage_hit": {
		"style": "impact",
		"intensity": 1.0,
		"duration": 0.12,
	},
    "low_health": {
		"style": "loop",
		"intensity": 0.3,
		"duration": 1.2,
		"repeat": true
	}
  }
}
```
API:
`HapticsManager.play("weapon_fire", on: currentDevice)`
## 🧠 RealityKit / ECS Bridge
### Components & Systems
```swift
struct InputComponent<Action: GameActionProtocol, Axis: AxisIDProtocol>: Component { ... }

final class InputSystem<Action, Axis>: System {
    func update(context: SceneUpdateContext)
}
```
### Utilities:
* MovementSystem – reads move axes → translate entity
* LookSystem – reads look axes or mouse delta → rotate camera
* ActionSystem – reads button states → emits gameplay events
### Integration Example
```swift
let input = InputRouter<TacticsAction, TacticsAxis>(...)
input.update(deltaTime: frameTime)

if input.state.isPressed(.attack) {
    combatSystem.performAttack()
}
```
## 🧮 Config / Remapping
* Default JSON per platform/device
* Runtime rebind API:
  * beginListening(for: Action) → next input becomes binding
  * Validation and persistence to disk
* Multiple input layers, sensitivity overrides
## 🧰 macOS Specific Notes
* No NSResponder or NSView dependencies
* Pointer locking & cursor hiding via CoreGraphics
* System shortcuts (Cmd-Tab, Cmd-Q) remain OS-owned
* Multi-monitor safety via relative deltas only
## 🧠 Unity DOTS-Style Practices
* Input as **data**, not behavior
* Deterministic system order: InputSystem before simulation
* Immutable InputState snapshot each frame
* Context-layered design (UI → Gameplay → Vehicle)
* No dynamic allocations in per-frame input path
## 🧪 Testing & Validation
### Automated
* Mapping resolution
* Deadzone/curve correctness
* Modifier/chord logic
* Serialization of InputMap
* Haptic pattern routing
### Manual
* Controller hot-plug/disconnect
* macOS pointer lock/unlock
* tvOS swipe/click parity
* iOS touch overlay layout
* visionOS immersive vs volumetric
## 🧱 Example Project
* Move/Look/Fire cube in RealityKit
* SwiftUI remapping overlay
* iOS virtual controller overlay
## 🧾 Docs & Caveats
| **Platform** | **Notes** |
|:-:|:-:|
| **macOS** | CG-based pointer lock; no NSResponder; Cmd-Tab not interceptable |
| **iOS/iPadOS** | GCVirtualController or custom overlay; respect pointer gestures |
| **tvOS** | Siri Remote directional pad or touch swipe profiles |
| **visionOS** | Some controller axes reserved in volumetric windows; immersive recommended |
| **Controllers** | Non-MFi may vary in profiles; fallback mapping provided |
## ✅ Acceptance Criteria
* Works identically across all Apple platforms
* Pointer lock behaves predictably on macOS
* Actions and axes are type-safe and generic
* Chords, remapping, and haptics all function
* No UIKit/AppKit in core modules
* Same InputMap.json produces consistent behavior across platforms
## 👥 Responsibilities
**You:**
* Define canonical actions/axes for each game.
* Approve mapping defaults and haptic profiles.
**Agent:**
* Scaffold all targets and protocols.
* Implement adapters, router, haptics, and ECS bridge.
* Provide demo scenes, tests, and docs.
## 📦 Future Extensions
* Spatial controller tracking (AR/VR)
* Networked remote controller input
* Accessibility adapters (voice, gaze)
* Cross-device mapping sync
* In-game calibration UI
