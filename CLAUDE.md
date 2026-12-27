# Mix

- Mix is a macOS-only menu-bar app. Cloud sessions are Linux: you cannot build or run it there. Run `bash scripts/check.sh` and say which checks it skipped; follow `.claude/skills/verify/SKILL.md`.
- Read `CONTRIBUTING.md` (house rules) and `DESIGN.md` before changing code or UI.
- Releases need the owner's Mac (Developer ID, Sparkle key) and the owner's confirmation. Do not publish a release, merge or close PRs unless asked. PRs here are usually rebase-merged, so keep branches linear: rebase onto main, never merge main in (PR 6 had to be replayed as PR 9 over this). Pushing, merging and releasing need the owner's own word; force-pushes, `gh pr merge/close` and `gh release` are denied in `.claude/settings.json`, so a rebased branch that needs a force-push is left for the owner. No Greptile reviews.
- Test builds should look like dev builds (DEV label, orange styling, already in Debug). The installed Mix and a debug build clash (same bundle id), so ask the owner to quit the installed one.
- Never quit or modify /Applications/Mix.app; only open or close the Debug build by its path.
- The cloud can't compile Swift, so say new Swift code is unbuilt and don't add throwaway CI workflows to compile it.
- Notarize through Xcode's signed-in Apple account; never ask for or handle an Apple password.

## Design decisions
While implementing something, keep a running list of the taste and design decisions you run into that weren't in my prompt. Output them for me at the end, along with the other options you considered for each one.
