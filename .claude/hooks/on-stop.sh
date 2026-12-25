#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Stop hook: in cloud sessions, send Claude back if scripts/check.sh fails.
# Exit 0 lets Claude stop, exit 2 sends it back with stderr. Gives up after three tries.

# Only do this in a cloud session
[ "$CLAUDE_CODE_REMOTE" = "true" ] || exit 0

# Hook input is JSON on stdin: use the session's own cwd (worktrees) and id (try counter).
input=$(cat 2>/dev/null || true)
dir=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
sid=$(printf '%s' "$input" | jq -r '.session_id // empty' 2>/dev/null | tr -cd 'A-Za-z0-9_-')
tries="/tmp/mix-check-tries.${sid:-nosession}"
cd "${dir:-$CLAUDE_PROJECT_DIR}" || exit 0

# Your checks pass, so Claude can stop
if bash scripts/check.sh > /tmp/check.log 2>&1 < /dev/null; then
  rm -f "$tries"; exit 0
fi

# Still failing after three tries, so let Claude stop
echo try >> "$tries"
if [ "$(wc -l < "$tries")" -gt 3 ]; then
  rm -f "$tries"
  echo '{"systemMessage": "scripts/check.sh is still failing after three tries"}'
  exit 0
fi

# Show Claude what failed, and send it back
echo "scripts/check.sh failed:" >&2
tail -n 80 /tmp/check.log | tail -c 8000 >&2
echo "If a check is wrong or you can't reach something, don't work around it. Say what's blocking you." >&2
echo "Checks failed" # keep: a blocking exit 2 with empty stdout can be treated as a missing script
exit 2
