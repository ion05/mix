# Review instructions

Failure in this repo means a user's audio goes to the wrong device, goes silent,
or glitches because a route was rebuilt or a tap was left behind. Anything that
can do that is always Important. So is a change that breaks the Sparkle update
path (version, build number, appcast) because installed copies would stop updating.

- A claim about behaviour needs a file and a line as evidence.
- If a bug is part of a pattern, say so, so every case gets fixed.
- When `Mix/Engine/` changes, check threading: engine state belongs to one serial queue and `MixerStore` is `@MainActor`.
- When `TapRoute.swift` or `AudioEngine.swift` changes, check that routes are released when idle and that Chromium renderer churn does not rebuild the route more than it does today (`TapRoute.matches` compares exact process IDs, a known limitation in CONTRIBUTING.md).
- When a view changes, check `DESIGN.md` (type scale 11/13/15, 8pt spacing, tokens instead of loose numbers).
- New Swift files need the SPDX header; CoreAudio reads go through `HAL`.
- Skip `project.pbxproj` churn (except version, build number, bundle id, signing and the Sparkle package), generated code, and anything `scripts/check.sh` already checks. Do review `Package.resolved` changes: they pin Sparkle.
- Style and naming are a Nit. Report five of those at most.
