# Mix

- Mix is a macOS-only menu-bar app. Cloud sessions are Linux: you cannot build or run it there. Run `bash scripts/check.sh` and say which checks it skipped; follow `.claude/skills/verify/SKILL.md`.
- Read `CONTRIBUTING.md` (house rules) and `DESIGN.md` before changing code or UI.
- Releases need the owner's Mac (Developer ID, Sparkle key) and the owner's confirmation. Do not publish a release, merge or close PRs unless asked. PRs here are rebase-merged. No Greptile reviews.
- Test builds should look like dev builds (DEV label, orange styling, already in Debug). The installed Mix and a debug build clash (same bundle id), so quit one.
