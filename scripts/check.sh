#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Runs every check that must pass before a PR. Exits non-zero if any failed.
#
# Mix is a macOS app, so the engine tests need swiftc and CoreAudio and only
# run on a Mac. Anywhere else (cloud sessions, Linux CI) this script runs the
# checks that don't need macOS and says plainly which checks it skipped. A skip
# is not a pass: read the SKIPPED lines.
set -uo pipefail
cd "$(dirname "$0")/.."

failed=()
skipped=()
ran=0

step() { # step "name" command...
    local name="$1"; shift
    ran=$((ran + 1))
    echo "== $name"
    if "$@"; then echo "   ok"; else echo "   FAILED"; failed+=("$name"); fi
}

# --- Checks that run anywhere -------------------------------------------------

shell_syntax() {
    local f rc=0
    for f in scripts/*.sh .claude/hooks/*.sh; do
        bash -n "$f" || { echo "   syntax error in $f"; rc=1; }
    done
    return $rc
}
step "shell scripts parse (bash -n)" shell_syntax

spdx_headers() { # CONTRIBUTING.md: new source files need the SPDX header
    local f rc=0
    while IFS= read -r f; do
        head -3 "$f" | grep -q 'SPDX-License-Identifier: GPL-3.0-or-later' || { echo "   missing SPDX header: $f"; rc=1; }
    done < <(git ls-files '*.swift' '*.sh')
    return $rc
}
step "SPDX header on every Swift and shell file" spdx_headers

hal_only() { # CONTRIBUTING.md: read CoreAudio properties through HAL
    # Devices.swift reads one volume per channel, which HAL.get can't express.
    local hits
    hits=$(grep -rn 'AudioObjectGetPropertyData(' Mix --include='*.swift' | grep -v 'Mix/Engine/HAL.swift' | grep -v 'Mix/Engine/Devices.swift' || true)
    [ -z "$hits" ] || { echo "$hits"; echo "   call HAL.get / HAL.flag / HAL.getArray instead"; return 1; }
}
step "CoreAudio properties are read through HAL" hal_only

linear_history() { # the repo rebase-merges, so a merge commit on a branch can't land cleanly
    git rev-parse --verify -q origin/main >/dev/null || { echo "   origin/main not found, cannot compare"; return 0; }
    local m
    m=$(git rev-list --merges origin/main..HEAD)
    [ -z "$m" ] || { echo "$m"; echo "   merge commits on this branch: rebase onto main instead of merging main in"; return 1; }
}
step "branch history is linear (no merge commits)" linear_history

plists_valid() {
    command -v python3 >/dev/null || { echo "   python3 missing"; return 1; }
    python3 - <<'PY'
import plistlib, sys
bad = 0
for f in ("Mix/Info.plist", "Mix/Mix.entitlements"):
    try:
        plistlib.load(open(f, "rb"))
    except Exception as e:
        print(f"   {f}: {e}"); bad = 1
sys.exit(bad)
PY
}
step "Info.plist and entitlements are valid" plists_valid

json_valid() {
    command -v jq >/dev/null || { echo "   jq missing"; return 1; }
    jq empty .claude/settings.json
}
step ".claude/settings.json is valid JSON" json_valid

# --- Checks that need a Mac ---------------------------------------------------

if command -v swiftc >/dev/null && [ "$(uname -s)" = "Darwin" ]; then
    out=$(mktemp -d)
    trap 'rm -rf "$out"' EXIT
    engine_checks() {
        swiftc -swift-version 5 -parse-as-library Mix/Models.swift Mix/Engine/*.swift scripts/Checks.swift -o "$out/checks" && "$out/checks"
    }
    step "engine checks (scripts/Checks.swift)" engine_checks
else
    skipped+=("engine checks (scripts/Checks.swift): needs macOS and swiftc, so the ducking maths, call-app filter and dictation pause logic were NOT run")
fi
skipped+=("xcodebuild build, running the app, audio routing: needs a Mac with a signed-in Apple ID, never run by this script")

# --- Summary ------------------------------------------------------------------

echo
echo "ran $ran checks, ${#failed[@]} failed, ${#skipped[@]} not run"
for s in "${skipped[@]}"; do echo "SKIPPED: $s"; done
if [ ${#failed[@]} -gt 0 ]; then
    for f in "${failed[@]}"; do echo "FAILED: $f"; done
    exit 1
fi
echo "checks passed (see SKIPPED above for what this machine could not check)"
