---
name: verify
description: Run every local check this repo's CI runs, and fix failures before opening or updating a PR. Use before any push, PR, or when asked "is it ready" / "run the checks".
---

# Verify before a PR

1. Run `scripts/verify.sh`. It runs, in CI order, each step whose folder exists:
   1. `swift format lint --strict --recursive mac`. If this fails, run `swift format --in-place --recursive mac` and re-run.
   2. `swift test --package-path mac/Core`: the blocking and strict mode rules
   3. `xcodebuild test` for the project in `mac/`: builds the app and runs its tests
   4. `npm test --prefix server`: the server
2. Fix the cause of each failure. Never delete, skip or weaken tests.
3. A change to anything a person sees or does is not ready until it has been tried on the Mac, as the `build-feature` skill says in step 6.
4. Report in one line: "All checks pass", or which check fails and why, in plain words. Add what was tried on the Mac, and what was not.
