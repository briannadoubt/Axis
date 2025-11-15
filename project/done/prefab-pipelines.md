# Prefab Pipelines & Smart Defaults

> **Status:** ✅ Complete (`AxisPresets` target, first-person preset, adapter bootstrap helper, docs)

## Why
Axis offers powerful building blocks (`AxisInputPipeline`, Movement/Look/Action components), but developers still need to choose axes, configure sensitivities, and assemble adapters before moving a cube. Shipping opinionated presets drastically reduces setup time and demonstrates best practices for genres like shooters, platformers, and vehicle sims.

## Goals
- Provide ready-made `AxisInputPipeline` presets (e.g., `AxisPipelinePreset.fps()`, `.platformer()`) that configure movement/look/action components, axis sensitivity, deadzones, and haptic events.
- Bundle curated `InputMap` defaults per preset (keyboard, gamepad, touch overlay) and expose helpers to merge them with project-specific enums.
- Offer adapter bootstrap helpers (`AxisAdapters.bootstrapDefault(router:)`) that register all relevant device adapters with sensible logging.
- Document how to extend presets (adding vehicle layer, UI context switching) without forking.

## Deliverables
1. Preset factory API + descriptive documentation.
2. Updated config resources (or DSL-generated versions) for each preset, including tests ensuring completeness.
3. Adapter bootstrap convenience API that one-liners the setup for most apps.
4. Sample app modes toggling between presets for demonstration.

## Implementation Notes
- Presets should remain generic over `GameActionProtocol`/`AxisIDProtocol`; consider requiring adopters to supply mapping tables from preset tokens to their enums.
- Include runtime validation: fail fast if a preset expects `lookX` but the consumer doesn’t map it.
- Provide haptic defaults (jump impact, damage feedback) tied to `HapticsManager` patterns.
- Keep everything opt-in to avoid inflating base library size for minimalist consumers.

## Milestones
1. ~~Define preset taxonomy + action/axis expectations.~~
2. ~~Implement preset builder + adapter bootstrap helpers.~~
3. ~~Create or convert config resources to match each preset.~~
4. ~~Integrate presets into samples + documentation.~~

## Open Questions
- Should presets live in `AxisCore` (for visibility) or a new target (`AxisPresets`) to keep dependencies optional?
- How opinionated should defaults be regarding camera orientation, button layout, or haptic intensities?
