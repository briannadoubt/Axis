# Input Map Ergonomics & Tooling

> **Status:** ✅ Complete (`AxisMapDSL`, `AxisTool`, schema generation + docs)

## Why
Input maps are currently authored as raw JSON inside `Sources/AxisConfig/Resources`. While flexible, this path requires manual editing, lacks schema validation, and doesn’t integrate with IDE tooling. Developers should be able to define bindings in Swift, validate maps from the CLI, and rely on editor autocompletion.

## Goals
- Provide a Swift DSL/macro for building `InputLayer`s and exporting them to `InputMapDocument` JSON at build time.
- Ship a CLI (`swift run axis map …`) that loads user JSON, runs `InputMapValidator`, merges overrides, and emits diagnostics.
- Publish a JSON Schema derived from `InputMapDocument` so editors (VS Code, Xcode) can validate while editing.
- Document remapping flows end-to-end (author → validate → runtime override → persist) using the new tooling.

## Deliverables
1. Swift macro or builder API (e.g., `@InputBindings` or `InputLayer { Binding(...) }`).
2. `AxisTool` executable target with subcommands:
   - `validate <file>`
   - `merge <base> <override>`
   - `schema --output inputmap.schema.json`
3. JSON Schema generation utility fed by `InputMapDocument` definitions.
4. Tutorials/docs demonstrating CLI usage and Swift DSL patterns.

## Implementation Notes
- Macros can emit `InputLayer` values directly or pre-generate JSON files included as resources.
- CLI should reuse `InputMapLoader`, `InputMapValidator`, and `InputMapCodec` to avoid duplicated logic.
- Consider integrating with SwiftPM plugins so projects can validate maps during builds (`swift build --target Game`).
- Provide sample config definitions (keyboard/gamepad) authored through the DSL to prove parity with existing JSON.

## Milestones
1. ~~Prototype DSL/macro and ensure it can generate the existing default maps.~~
2. ~~Build CLI executable + argument parser scaffolding.~~
3. ~~Implement schema exporter and add CI check to ensure schema stays updated.~~
4. ~~Update docs and onboarding to highlight new tooling.~~

## Open Questions
- Should macros live in the main package or behind a separate feature flag to avoid requiring Swift 5.9+ for consumers?
   - main package
- How do we balance DSL expressiveness with readability (especially for non-Swift contributors)?
   - swift only bitches!! :D
