#!/usr/bin/env bash
# Runs every check in the same order as CI. Run before opening a PR.
# A step whose folder does not exist yet is skipped.
set -euo pipefail
cd "$(dirname "$0")/.."

step() { printf '\n==> %s\n' "$1"; }

step "Screen changes have an approved mockup"
scripts/test-check-ui-mockups.sh > /dev/null
if git rev-parse -q --verify origin/main > /dev/null; then scripts/check-ui-mockups.sh origin/main; else echo "Skipped: no origin/main"; fi

step "Swift format"
if [ -d mac ]; then swift format lint --strict --recursive mac; else echo "Skipped: no mac/ folder"; fi

step "Rules tests (mac/Core)"
if [ -f mac/Core/Package.swift ]; then swift test --package-path mac/Core; else echo "Skipped: no mac/Core/Package.swift"; fi

step "Mac app build"
project=$(ls -d mac/*.xcodeproj 2>/dev/null | head -1 || true)
if [ -n "$project" ]; then
  scheme=$(basename "$project" .xcodeproj)
  # The rules are tested in mac/Core. Unsigned, so it builds in CI without a signing certificate.
  xcodebuild build -project "$project" -scheme "$scheme" -configuration Debug CODE_SIGNING_ALLOWED=NO -quiet
else
  echo "Skipped: no mac/*.xcodeproj"
fi

step "Server tests"
if [ -f server/package.json ]; then npm test --prefix server; else echo "Skipped: no server/package.json"; fi

printf '\nAll checks passed\n'
