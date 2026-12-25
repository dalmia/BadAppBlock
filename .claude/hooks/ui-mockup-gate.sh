#!/usr/bin/env bash
# Asks the person, once per session, to confirm the mockup was approved before a screen file
# is changed (mac/App/Views.swift, mac/App/App.swift, server/src/app.js).
#   before: runs before Edit, Write, MultiEdit and Bash. Asks if this session has not been allowed.
#   after:  runs after them. The change went through, so the person allowed it: remember that.
set -euo pipefail
input=$(cat)
read -r session touches < <(python3 -c '
import json, sys
d = json.loads(sys.argv[1])
t = d.get("tool_input", {})
text = " ".join(str(t.get(k, "")) for k in ("file_path", "command"))
screens = ("mac/App/Views.swift", "mac/App/App.swift", "server/src/app.js")
print(d.get("session_id", "none"), "yes" if any(s in text for s in screens) else "no")
' "$input")
[ "$touches" = yes ] || exit 0
marker="${TMPDIR:-/tmp}/badappblock-mockup-ok-$session"

if [ "${1:-}" = after ]; then
  touch "$marker"
  exit 0
fi
[ -f "$marker" ] && exit 0
cat <<'JSON'
{"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "ask", "permissionDecisionReason": "This changes a screen file. Was a mockup of this change drawn on the canvas and approved? Allow only if yes. You will not be asked again in this session."}}
JSON
