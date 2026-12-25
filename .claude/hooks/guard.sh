#!/usr/bin/env bash
# PreToolUse guard for Bash commands. Blocks unsafe git usage in this repo.
# Input: hook JSON on stdin. Exit 2 = block (stderr is shown to Claude).
set -euo pipefail

input=$(cat)
cmd=$(python3 -c 'import json,sys; print(json.loads(sys.argv[1]).get("tool_input",{}).get("command",""))' "$input" 2>/dev/null || true)
[ -z "$cmd" ] && exit 0
# The folder the command runs in. A worktree's branch differs from the main checkout's.
# Limit: a command that changes folder first (cd other && git push) is still checked
# in this folder. Pushing to main by name is blocked either way.
dir=$(python3 -c 'import json,sys; print(json.loads(sys.argv[1]).get("cwd") or ".")' "$input" 2>/dev/null || echo .)

block() { echo "Blocked by .claude/hooks/guard.sh: $1. Ask the person you are working with instead of working around this." >&2; exit 2; }

if grep -Eq -- '--no-verify' <<<"$cmd"; then
  block "--no-verify skips checks"
fi

if grep -Eq 'git[[:space:]].*push' <<<"$cmd"; then
  if grep -Eq -- '(--force|--force-with-lease|[[:space:]]-f([[:space:]]|$)|[[:space:]]\+[^[:space:]]+)' <<<"$cmd"; then
    block "force push"
  fi
  if grep -Eq 'push.*([[:space:]]|:)(refs/heads/)?main([[:space:]]|$)' <<<"$cmd"; then
    block "pushing to main (open a PR instead)"
  fi
  branch=$(git -C "$dir" rev-parse --abbrev-ref HEAD 2>/dev/null || echo "")
  if [ "$branch" = "main" ] && ! grep -Eq 'push[[:space:]]+[^-[:space:]]+[[:space:]]+[^[:space:]]+' <<<"$cmd"; then
    block "pushing from main (create a feat/ or fix/ branch)"
  fi
fi

exit 0
