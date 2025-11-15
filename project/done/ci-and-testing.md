# Comprehensive Testing & CI Pipeline

> **Status:** ✅ Complete (AxisTestSupport helpers, new test targets, CI workflows, contributor guide)

## Why
Only `AxisCoreTests` exist today, so regressions in adapters, UI overlays, haptics, and config tooling can slip through unnoticed. A world-class DX requires trustworthy automated tests and CI that mirrors real developer flows (lint, build, doc generation).

## Goals
- Expand test coverage across all targets: adapters (mock GameController/keyboard/mouse events), AxisUI (ViewInspector/Snapshot tests), AxisHaptics (driver fakes), AxisRealityKit (system logic behind feature flags), and config tooling.
- Introduce an integration test suite that validates sample apps and preset pipelines.
- Establish GitHub Actions workflows covering lint, format, tests, and DocC generation.
- Provide a simple `make check` or SwiftPM plugin so contributors can run all checks locally.

## Deliverables
1. New test bundles (e.g., `AxisAdaptersTests`, `AxisUITests`, `AxisHapticsTests`).
2. Test utilities for simulating GCController/GCKeyboard events and capturing InputRouter snapshots.
3. GitHub Actions configuration:
   - `build-and-test.yml` (matrix over macOS + iOS/tvOS simulators if feasible)
   - `docs.yml` for DocC generation/deploy
   - Optional `lint.yml` leveraging swift-format or swiftlint
4. Contributor guide documenting test strategy and CI expectations.

## Implementation Notes
- Use dependency injection to pass mock drivers/adapters into systems for deterministic tests.
- Consider SnapshotTesting or ViewInspector for SwiftUI components since XCTest alone won’t validate visuals.
- For CI, cache SwiftPM artifacts to keep runs fast; ensure tests don’t require hardware by mocking GameController APIs.
- Add a pre-commit hook template referencing `swift test` and any linters.

## Milestones
1. ~~Set up baseline GitHub Actions workflow running current tests.~~
2. ~~Add additional test targets + mocks, ensure CI passes.~~
3. ~~Integrate linting/formatting + DocC generation.~~
4. ~~Document workflows and contributor expectations.~~

## Open Questions
- Should we adopt swift-format officially to keep style consistent across modules?
- How do we simulate adapter behavior for visionOS/tvOS in CI environments without those runtimes?
