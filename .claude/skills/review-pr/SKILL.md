---
name: review-pr
description: Review a pull request in this repo against AGENTS.md - tests for every changed behaviour, mockups match, design and copy rules, architecture, safety. Used by the CI Claude review and when asked to review a PR.
---

# Review a PR

You are reviewing for the code owners, who read at a PM level. Be precise and short. Flag only real problems.

## 1. Gather
- `gh pr view <N>`: title, description, labels.
- `gh pr diff <N>`: the full diff.
- Read `AGENTS.md`, plus `design/mockups/<feature>/index.md` and its PNGs for any UI change.
- Read the changed files in full when the diff alone is unclear.
- On a PR from a fork, the PR's files are in `pr-head/`. Read the changed files there.

## 2. Check, in this order

**A. Correctness of rules**
- Blocking `youtube.com` blocks `youtube.com` and every subdomain (`m.youtube.com`, `a.b.youtube.com`).
- It never blocks a look-alike: `notyoutube.com`, `youtube.com.evil.net`.
- Matching ignores upper and lower case and a trailing dot (`YouTube.com.`).
- Apple's own domains are never blocked, even when a block lists them.
- A block that is switched off blocks nothing.
- While strict mode is on, every change is refused: add, edit, delete or switch a block, change the partner, and switch off strict mode.
- Strict mode can only be turned on after a partner accepted.
- Invite and unlock links work once, and stop working after they expire. A Deny or Decline can never unlock.
- Re-sending an invite is refused within 10 minutes of the last one. Asking to unlock again after a Deny is allowed at once.
- Only an Approve signed with the partner's passkey unlocks. The Mac app checks the signature itself, so a reply from the server alone never unlocks.
- While strict mode is on, 24 hours with no check-in from the Mac sends the partner one email, not one per hour.
- Editing a block changes nothing until Save. Delete asks to confirm.
- Look for edge cases: a link clicked twice, an old link after a new request, the Mac offline, the clock changed.

**B. Tests for every changed behaviour**
- For each behaviour the diff adds or changes, name the test that proves it. If there is none, that's a **blocking** comment.
- Bug fixes need a test that would have failed before the fix.
- Tests must assert outcomes. A test that only runs code without asserting anything isn't enough.
- Tests use the fake email sender and the fake filter. A test that could send real email is **blocking**.
- No tests deleted, skipped or weakened without a reason in the PR description.

**C. Matches the mockups**
- Screens, emails, web pages, states, copy and order match `design/mockups/<feature>/`.
- Copy:
  - very few words
  - no full stops on one-liners
  - no internal rules exposed (e.g. how often the app checks)
- High contrast; no low-contrast gray text.
- Dark only. No light theme.
- No explaining sentences on screens: short labels, switches, a dot and one word for status.

**D. Architecture**
- `mac/Core` has no `AppKit`, `SwiftUI` or `NetworkExtension` imports.
- No rules in screens. Screens call `mac/Core`.
- The server gets the email sender passed in.

**E. Safety and scope**
- No secrets: the Resend key, Cloudflare API tokens, `.dev.vars`, `*.p12`.
- No network calls from the app other than to our own server. Nothing that tracks people: no cookies, nothing that identifies a person. The only analytics is Cloudflare Web Analytics on the website, and its token in `site/index.html` is public on purpose.
- New dependencies have a reason in the PR.
- No features outside `AGENTS.md` §2.

**F. Mac pitfalls**
- Work on the main thread that can freeze the menu bar.
- The filter extension must keep working when the app is closed.
- Missing entitlements for the content filter or the system extension.

**G. Simpler and not repeated**
- What can be deleted or done more simply: code nobody needs yet, a helper the standard library or an existing dependency already gives, an abstraction with only one use.
- Code that already exists in the repo. Search for it (grep for similar function names and logic) and point to the existing code.

## 3. Comment
- **Inline comments** only for real problems, on the exact line.
  - Each comment gives: what is wrong, why it matters, and a concrete fix.
  - Prefix each one with **[blocking]** or **[suggestion]**.
- No praise. No style nits that `swift format` already catches. No repeating the diff back.
- In CI, use the inline comment tool for line comments and `gh pr comment` for the summary.

## 4. Summary comment (always, short)
```
## Claude review

**Tests:** <each changed behaviour → its test, or "missing: …">
**Mockups:** <matches / differences>
**Problems:** <n blocking, m suggestions, or "none">

**Verdict: APPROVE** | **Verdict: CHANGES NEEDED: <one-line reason>**
```
- Give **CHANGES NEEDED** if there is any blocking issue, including a missing test for a changed behaviour.
- Otherwise give **APPROVE**.
- Never approve or merge through GitHub's review state. One of the code owners merges.
