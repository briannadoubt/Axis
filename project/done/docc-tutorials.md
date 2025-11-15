# DocC Tutorials & API Coverage

> **Status:** ✅ Complete (`Docs/Axis.docc`, tutorials/articles, README + docs references, CI artifact)

## Why
Axis currently relies on README.md and Docs/README.md for onboarding. While thorough, these files live outside Xcode and aren’t searchable inside IDE auto-complete or developer.apple.com style docs. DocC tutorials and articles can expose the API surface, highlight best practices, and document complex flows (InputMap authoring, remapping, RealityKit pipeline) in an interactive format.

## Goals
- Generate an `Axis.docc` catalog with tutorials, articles, and symbol documentation for every public type in AxisCore, AxisConfig, AxisAdapters, AxisHaptics, AxisRealityKit, and AxisUI.
- Provide step-by-step walkthroughs: “Author your first InputMap”, “Add adapters and update frames”, “Remap bindings at runtime”, “Integrate Axis with RealityKit”.
- Host generated documentation (GitHub Pages or DocC Archive) and link from README.
- Automate doc generation in CI: `swift package generate-documentation --target Axis`.

## Deliverables
1. DocC catalog structure with tutorials, technology overview, and resources pages.
2. Extended symbol docs (///) across public APIs, referencing tutorials where relevant.
3. Publishing script (GitHub Actions) that exports a DocC archive and deploys it to `gh-pages`.
4. Documentation contribution guide describing how to add new tutorials or update symbol docs.

## Implementation Notes
- Start with AxisCore/AxisConfig symbols: add `///` comments referencing existing README explanations.
- Tutorials should use the upcoming sample apps for code snippets so instructions stay in sync.
- Use `@Tutorials` to group onboarding vs. advanced flows (e.g., haptics, spatial inputs).
- Provide assets/screenshots (from sample HUD/RealityKit scenes) inside DocC Resources for visual guidance.

## Milestones
1. ~~Create DocC catalog + minimal tutorial skeleton, wire into Package.swift resources if needed.~~
2. ~~Expand symbol documentation for high-traffic types (InputRouter, InputMapLoader, adapters).~~
3. ~~Author at least two complete tutorials and host generated docs locally for review.~~
4. ~~Configure CI deploy and update README with links/screenshots.~~

## Open Questions
- Should DocC ship inside the package release or as a standalone docs site?
- How do we surface platform requirements (RealityKit availability, CoreHaptics) in tutorials without overwhelming newcomers?
