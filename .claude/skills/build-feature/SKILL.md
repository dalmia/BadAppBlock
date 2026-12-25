---
name: build-feature
description: Build one feature or v1 slice end to end in this repo, from approved mockups to a PR. Use when asked to build, implement or add a feature, screen or slice.
---

# Build a feature

Follow these steps in order. Don't skip any.

## 0. Check scope and mockups
- The feature must be in `AGENTS.md` §2. If it isn't, stop and ask one of the code owners.
- If it changes anything a person sees (a screen, an email, a web page), approved mockups must exist in `design/mockups/<feature>/`. If they don't, run the `feature-mockups` skill first and wait for approval.
- Read `design/system/` and the mockups' `index.md`.

## 1. Branch
`git checkout -b feat/<slice-name>` from an up-to-date `main`.

## 2. Plan in plain words (in your reply)
- The rules, server routes, screens and flows you'll touch.
- Which parts are independent. Those can go to parallel agents.

## 3. Rules in `mac/Core`, tests first
- Write the failing tests in `mac/Core/Tests/` first.
- Then write the code in `mac/Core/Sources/` until `swift test --package-path mac/Core` passes.
- No `AppKit`, `SwiftUI` or `NetworkExtension` imports in `mac/Core`.

## 4. Server, tests first
- Write the failing tests in `server/` first (`node --test`).
- Then write the Worker code until `npm test --prefix server` passes.
- Pass the email sender in. Tests use a fake sender that records what would have been sent, and check it.

## 5. UI
- The menu bar app and the filter extension in `mac/`. They call `mac/Core` for every rule.
- Copy must match the mockups exactly. Very few words, no full stops on one-liners.

## 6. Verify
- Run the `verify` skill (`scripts/verify.sh`). Fix everything it reports.
- Try the change yourself on the Mac before opening the PR. Passing tests are not enough. Do not wait to be asked, and do not hand this step to the person you are working with.
  - Build and run the app from `mac/`, then click through every row of the mockups and compare the screens with the PNGs.
  - A change to blocking: open a blocked website in Safari and in Chrome, and check it does not load. Open a website that is not blocked, and check it does.
  - A change that saves something: quit the app completely, open it again, and check it is still there.
  - A change to the server: run it with `npx wrangler dev` in `server/`, and click the links yourself.
  - Never sign in to anything, and never send real email to anyone except the person you work with.
  - Approving the system extension in System Settings is a step to ask the person for.
  - Switch off any block you made for the test, and put back every setting you changed.
  - In the PR description, tick what you tried, and say plainly what you could not try and why.

## 7. PR
- Push the branch.
- `gh pr create`, filling in `.github/PULL_REQUEST_TEMPLATE.md` completely: link to the mockups, one line per tested behaviour, and steps to try it on a Mac.
- Never merge. Report to the person you are working with in one or two lines: what changed, the PR link, what to try on the Mac.

## 8. After CI
- Read the CI results and the Claude review.
- Fix real problems. If a fix is large or changes scope, explain it to the person you are working with in plain words first.
