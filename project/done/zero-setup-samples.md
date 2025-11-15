# Zero-Setup Samples & Starter Apps

> **Status:** ✅ Complete (see `AxisSamples` target + `AxisSampleApp` executable, README updates)

## Why
Today Axis ships a CLI demo (Sources/AxisDemo/main.swift) and a conditional RealityKit sample that requires manual wiring. Prospective users need an Xcode project, map setup, and hardware to see results, which hurts first impressions. Shipping turnkey sample apps and previews lets developers experience the router, adapters, UI overlays, and haptics without touching JSON or configuration.

## Goals
- Provide ready-to-run sample apps for iOS, macOS, and visionOS that boot with `swift run` or open directly in Xcode.
- Showcase multiple input paths (keyboard/mouse, GameController, touch overlay, virtual controller) plus haptics and RealityKit integration.
- Include SwiftUI previews for `AxisTouchButton`, `AxisTouchPad`, and HUD compositions so designers iterate without hardware.
- Document launch instructions in README and DocC so “clone + run” is obvious.

## Deliverables
1. `AxisSamples` SwiftPM workspace or sub-packages with platform-specific demo targets.
2. Shared sample scene demonstrating `AxisInputPipeline`, Movement/Look/Action components, and runtime remapping.
3. Preview-friendly HUD catalog (SwiftUI).
4. README section and DocC tutorial referencing the samples.

## Implementation Notes
- Reuse `AxisDemo` types but move CLI example to `Samples/Core` so UI apps and command-line share configuration.
- Use conditional compilation to keep sample code lightweight per platform (e.g., hide RealityKit bits on macOS Catalyst).
- Prefill `InputMap` data using bundled defaults, then append runtime layers (god mode, debug overlays) to demonstrate override flow.
- Include optional `AxisTouchOverlay` overlay showing button/axis telemetry for marketing screenshots.

## Milestones
1. ~~Scaffold new sample targets + reusable assets.~~
2. ~~Integrate adapters and router lifecycle management per platform.~~
3. ~~Add SwiftUI preview providers and touch HUD examples.~~
4. ~~Update documentation and onboarding instructions.~~

## Open Questions
- Should samples depend on RealityKit or remain pure SwiftUI/SceneKit when RealityKit isn’t available?
- What hardware assumptions (GameController, Siri Remote) can we reasonably make for first launch?
