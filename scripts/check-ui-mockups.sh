#!/usr/bin/env bash
# Fails when a branch changes what a person sees without an approved mockup.
# A screen change is: any change to mac/App/Views.swift or mac/App/App.swift, or a changed
# HTML line in server/src/app.js (the partner's pages). It needs a line added under
# design/mockups/ that reads "Approved by <name> on <date>".
# Usage: scripts/check-ui-mockups.sh [base-ref]   (default: origin/main)
set -euo pipefail
cd "$(dirname "$0")/.."
BASE="$(git merge-base "${1:-origin/main}" HEAD)"

screens=$(git diff --name-only "$BASE"...HEAD -- mac/App/Views.swift mac/App/App.swift)
if git diff "$BASE"...HEAD -- server/src/app.js | grep -E '^[+-].*<(h1|div|main|figure|button|a |p>|svg|style|blockquote)' >/dev/null; then
  screens="$screens server/src/app.js"
fi
if [ -z "${screens// /}" ]; then
  echo "No screen changes"
  exit 0
fi

if git diff "$BASE"...HEAD -- design/mockups/ | grep -E '^\+.*Approved by .+ on [0-9]{4}-[0-9]{2}-[0-9]{2}' >/dev/null; then
  echo "Screen changes have an approved mockup"
  exit 0
fi
echo "::error::These screen files changed without an approved mockup: $screens"
echo "Draw the change on the canvas, get it approved, and add 'Approved by <name> on <date>' under design/mockups/." >&2
exit 1
