# Developer Inspector & Live Telemetry

> **Status:** ✅ Complete (`AxisDebug` target, `AxisDebugOverlay`, telemetry export + `AxisMonitor` CLI)

## Why
Axis exposes rich runtime state via `InputRouter` event taps and adapter logging, but developers currently debug input flows with `print` statements. A first-party inspector/HUD would visualize device events, resolved bindings, haptic playback, and remapper activity, slashing integration time and providing confidence during demos.

## Goals
- Build a live telemetry surface (SwiftUI overlay or standalone window) that shows:
  - Connected devices and element states
  - Layer/binding matches, including consumption flags
  - Axis graphs/deltas
  - Haptic playback history
- Offer a command-line `axis monitor` mode for headless debugging (logs + JSON stream).
- Provide hooks so apps can embed the inspector in debug builds only.

## Deliverables
1. Debug UI module (e.g., `AxisDebugUI`) with reusable SwiftUI components and overlay modifier.
2. Telemetry tap API layered on top of `InputRouter.addEventTap` + binding evaluation instrumentation.
3. CLI executable that subscribes to telemetry via IPC/Distributed Tracing and prints human-friendly output.
4. Documentation describing how to enable/disable the inspector, plus screenshots for DocC.

## Implementation Notes
- Consider using Combine/AsyncStream to bridge router updates into the overlay.
- Include filtering/search (action names, device IDs) to help large projects.
- Provide a lightweight net service (e.g., Bonjour) so the CLI can attach to simulator/device builds without extra wiring.
- Ensure telemetry is optional and incurs minimal overhead when disabled.

## Milestones
1. ~~Define telemetry data model and router instrumentation points.~~
2. ~~Prototype SwiftUI inspector overlay embedded in the sample apps.~~
3. ~~Implement CLI listener + transport protocol.~~
4. ~~Polish UI (themes, charts) and document usage.~~

## Open Questions
- Which transport fits best for simulator/device communication (Network.framework vs. WebSocket vs. logging only)?
- Do we expose telemetry as public API or keep it behind a `DEBUG` build flag to avoid ABI commitments?
