# Contributing to Axis

Thanks for taking the time to contribute! Axis now includes a repeatable test and documentation pipeline so you can validate changes locally before opening a pull request.

## Local workflow

1. **Install Swift 6.2 (Xcode 16) on macOS.**
2. **Run the full check script** before committing:
   ```bash
   make check
   ```
   This currently runs `swift test --parallel`. Feel free to run `make lint` (requires [`swiftformat`](https://github.com/nicklockwood/SwiftFormat)) and `make docs` when touching formatting or DocC content.
3. **Add/Update tests** next to the module you’re changing. There are dedicated suites for `AxisCore`, `AxisAdapters`, `AxisUI`, and `AxisHaptics`, plus the `AxisTestSupport` helpers for simulating input events.

## Continuous Integration

GitHub Actions runs a few workflows automatically:

- `Build and Test` (`.github/workflows/build-and-test.yml`) – runs `swift test --parallel` on each push/PR.
- `Lint` (`.github/workflows/lint.yml`) – installs `swiftformat` and ensures the repo matches the shared `.swiftformat` config.
- `Docs` (`.github/workflows/docs.yml`) – manual workflow that exports an `Axis.doccarchive` artifact using `swift package generate-documentation`.

CI will fail if tests or linters fail, so please keep an eye on the status checks.

## Filing issues / PRs

- Keep PRs focused and update the corresponding spec in `project/specs` (or move it to `project/done`) when an initiative ships.
- Mention any new scripts, build steps, or tooling requirements in this file or the README.
