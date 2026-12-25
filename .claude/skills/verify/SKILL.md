---
name: verify
description: How to check a change to Mix, and what a cloud session cannot check. Use before saying a change works.
---

Mix is a macOS 26 menu-bar app. Cloud sessions are Linux with no Swift toolchain,
no CoreAudio and no screen, so a cloud session can never run the app. Say that
plainly instead of implying a change was tested.

## In a cloud session (Linux)

1. `bash scripts/check.sh`. It runs the checks that work anywhere (script syntax,
   SPDX headers, CoreAudio reads only through `HAL`, plist and settings validity)
   and prints a `SKIPPED:` line for everything it could not run.
2. Read the diff against the house rules in `CONTRIBUTING.md` and `DESIGN.md`
   (design tokens instead of loose numbers, no invented UI state).
3. Try one thing that should fail: for example add a Swift file without the SPDX
   header and confirm `scripts/check.sh` exits non-zero, then undo it.
4. In your report, list what you checked, then list what you did not check:
   compile, `scripts/Checks.swift`, running the app, audio routing. Do not
   estimate performance, latency or CPU numbers; those need a Mac.

## On the Mac (only when the person has linked it and asked)

1. `scripts/check.sh` runs `scripts/Checks.swift` (ducking maths, call-app
   filter, dictation pause logic) as well.
2. Build the Debug configuration. Debug builds show a DEV label and orange
   styling. Quit the installed Mix first: it shares the bundle id, hotkeys and
   preferences with a debug build.
3. Exercise the changed behaviour with real apps (a native app, a Chromium app).
   Audio routing needs System Audio Recording permission.
4. Never replace /Applications/Mix.app by hand; releases install through Check
   for Updates.

If a check is slow or flaky, say so in the report rather than skipping it.
