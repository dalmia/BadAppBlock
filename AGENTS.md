# AGENTS.md

Rules for any AI agent (Claude, Codex, Cursor, …) or person working in this repo.
Read this first.

## 1. What this is

BadAppBlock is a Mac menu bar app that blocks websites in every browser on the Mac.
It is open source under the MIT Non-AI license (see `LICENSE`): MIT, plus no use for training AI.

- **Mac only.** No iPhone app.
- **Websites only.** It does not block Mac apps.

## 2. v1 scope (short)

- **Two tabs** in one small menu bar window: **Blocks** and **Strict mode**. Dark only.
- **Blocks:** the person makes several blocks. Each block has a name, a list of websites and an on/off switch. Editing a block is saved only on **Save**. Deleting a block asks to confirm first. No schedules, no time limits, no pause.
- **Websites:** blocking `youtube.com` also blocks every subdomain, such as `m.youtube.com`. It never blocks a look-alike such as `notyoutube.com`.
- **Every browser:** blocking is done by a content filter (`NEFilterDataProvider`) inside a system extension, so Safari, Chrome, Firefox and the rest are all covered.
- **Opens at login:** the first time the app opens from Applications, it adds itself to Open at Login. If the person removes it there, it stays removed. When it opens at login, only the menu bar icon shows, not the window.
- **Apple's own domains can never be blocked**, so the Mac keeps working.
- **Accountability partner:**
  - The person types a partner email and taps Invite. The partner gets an email with Accept and Decline.
  - Tapping Accept opens a page from our server. The partner's phone asks for their fingerprint (or face, or screen lock) once. This saves a passkey for them on our server.
  - Only after Accept are they the partner. While the invite waits, the tab shows Pending. If they decline, it shows Declined. Once accepted, no status is shown.
  - After an invite is sent, the email box is locked and shows the address that was sent. It unlocks when Resend is allowed again, so a typo can be fixed.
  - While strict mode is off, the partner can be removed (it asks to confirm first), so someone else can be invited.
- **Strict mode:**
  - Can only be turned on once a partner has accepted.
  - While it is on, no block can be added, edited, deleted or switched on or off, the partner cannot be changed, and strict mode itself cannot be switched off. Locked controls are shown greyed out.
  - To unlock, the person taps "Ask to unlock". The partner gets an email with Approve and Deny. Approve asks for their fingerprint again. Only an Approve signed with the partner's passkey unlocks.
  - The app checks for the partner's answer every minute. While it waits, the tab shows Pending and no button.
  - If the partner denies, "Your request was denied" shows above the Ask to unlock button for 5 seconds. The person can ask again straight away.
  - The person can re-send an invite at most once every 10 minutes.
  - While strict mode is on, the Mac checks in with the server every minute. If the server hears nothing for 3 days, it emails the partner that the blocker stopped. This catches the app being deleted or the blocker being switched off. It also fires if the Mac is simply off for 3 days.
- **Release:** a signed and notarized `.dmg` on the GitHub Releases page, built by GitHub when a version is tagged.
- **Not in v1:** schedules, time limits, pause, Mac app blocking, iPhone, accounts, analytics in the app, light theme.

## 3. Architecture

| Folder | What goes there | Rules |
|---|---|---|
| `mac/` | The Xcode project: the menu bar app and the filter system extension | Screens call `mac/Core` for every rule |
| `mac/Core` | A local Swift package with the rules that need no Apple frameworks: does this hostname match a block, may this change happen under strict mode | No `AppKit`, `SwiftUI` or `NetworkExtension` imports. Tested with `swift test` |
| `server/` | The Cloudflare Worker, plain JavaScript. It sends the partner emails, serves the Accept and Approve pages and the blocked-site quote page (`/blocked#<site>`, quotes in `server/src/quotes.js`), saves the partner's passkey, and stores invite and unlock state in Workers KV | The email sender is passed in, so tests use a fake sender. Tested with `node --test` |
| `design/` | Design system and approved mockups | Owned by the code owners. The source of truth for every screen |

The server sends the partner emails through Resend, from the address in `EMAIL_FROM` in `server/wrangler.toml`. The sender name is the person's first name, as in "Aman from BadAppBlock". The Resend key lives in Cloudflare secrets, never in the repo.

The Mac app checks every Approve itself: it must be signed with the partner's passkey. So a copy of the email, or a change to the server, cannot unlock strict mode.

## 4. Commands

| Command | Does |
|---|---|
| `scripts/verify.sh` | Runs every check below in CI order, skipping the ones whose folder does not exist yet. **Run before every PR.** |
| `swift format lint --strict --recursive mac` | Checks Swift formatting. `swift format --in-place --recursive mac` fixes it |
| `swift test --package-path mac/Core` | Tests the rules in `mac/Core` |
| `xcodebuild test -project mac/<name>.xcodeproj -scheme <scheme>` | Builds the app and runs its tests |
| `npm test --prefix server` | Tests the server |
| `git config core.hooksPath scripts/hooks` | Turns on the check that runs before each commit (needs gitleaks) |

## 5. Definition of done (every PR)

- [ ] Mockups for any UI change are in `design/mockups/<feature>/` and one of the code owners approved them
- [ ] Every changed behaviour has a test (rules in `mac/Core` and `server/` get tests first)
- [ ] `scripts/verify.sh` passes locally
- [ ] The agent tried the change itself on the Mac before opening the PR (`build-feature` skill)
- [ ] PR template filled in
- [ ] CI is green and Claude review has no open blocking comments

## 6. Testing rules

- **Every changed behaviour gets a test.**
- **Fixing a bug?** First write a test that fails because of the bug, then fix it.
- Rules are tested in `mac/Core` and `server/`, not through the screens.
- Tests use fakes for the email sender and the content filter. Tests never send real email and never install a real filter.
- Use test names that read as sentences, e.g. `blocking youtube.com also blocks m.youtube.com`.
- Never delete or weaken a test just to make CI pass. If a test is wrong, explain why in the PR.

## 7. Design rules

- Source of truth: `design/` (the design system and `design/mockups/<feature>/`).
- **Mockups first.** Any screen you show for review goes through the `feature-mockups` skill. No UI code until one of the code owners approves the mockups.
- **Enforced on every pull request:** `scripts/check-ui-mockups.sh` fails when screen files change without a line `Approved by <name> on <date>` added under `design/mockups/`. Small tweaks described in chat count too: draw them first.
- That includes the menu bar window, the partner emails and the Accept and Approve pages.
- **Dark only.** There is no light theme.
- **Visual, not wordy:** short labels on buttons, switches for on and off, a coloured dot and one word for a status. No explaining sentences.
- **Copy:**
  - Very few words.
  - No full stop on one-liners.
  - Never expose internal rules (e.g. how often the app checks).
- **Contrast:** high everywhere. No low-contrast gray text.
- **Every button that waits on something** (the server, a browser) shows a spinner in place of its label from the click until the answer, and stays the same width. Then the result shows: a status dot, or a red "Not sent" for a few seconds when it failed. Never leave a click with no visible effect.
- **A button that is disabled for a while says when it works again**, counting down: `Resend in 9:41`. Never a greyed-out button with no reason.
- **Window width:** the menu bar window and the app window are 480 wide.
- **Every button, switch and clickable row shows the hand pointer** on hover (`.handCursor()`).
- **Confirm questions** (Delete block, Remove partner) appear on top of the whole window with the rest dimmed (`ConfirmBox`), never below the content.

## 8. Git and PR rules

- Branch from `main`: `feat/<slice>`, `fix/<thing>`, `chore/<thing>`.
- **Never push to `main`. Never merge.** Only the code owners merge.
- Keep PRs small: one slice or one fix each.
- Write commits in the imperative, e.g. `Add subdomain matching rule`.
- Fill in `.github/PULL_REQUEST_TEMPLATE.md` fully. Link the mockups.
- Every PR gets a Claude review. PRs from forks get it after one of the code owners adds the `review` label. Fix or answer every comment.
- Never use `--no-verify` and never force-push.

## 9. Working with the person you are helping

- Use simple, PM-level language. Short answers. No jargon unless asked.
- **Ask before:** big or hard-to-undo decisions (new library, scope change), and anything that costs money, publishes something or sends an email.
- When CI fails on a PR, explain the failure in plain words. Ask before making large fixes.
- Don't add features outside the agreed scope.

## 10. Don'ts

- Don't commit secrets: the Resend key, Cloudflare API tokens, `.dev.vars`, signing certificates (`*.p12`).
- Don't track people: no cookies, nothing that identifies a person. The only analytics is Cloudflare Web Analytics on the website, which counts visits. Its token in `site/index.html` is public on purpose.
- Don't add network calls from the app other than to our own server.
- Don't add dependencies without a reason in the PR description.
- Don't skip or disable tests.

## 11. Things that went wrong before

Each one cost real time once. Check this list before releasing, deploying or changing the server address.

**Building and releasing**
- **GitHub builds with an older Xcode (26.6) than a dev Mac may have.** Code can build on your Mac and fail on GitHub. Wait for the `scripts/verify.sh passes` check on the PR to go green before merging or tagging. A local pass is not enough.
- **Test the release build, not the Xcode build.** Build with `scripts/release.sh`, install that `.app`, and check the blocker shows `activated enabled` in `systemextensionsctl list`. A fault once showed only in the release build: the blocker's service name was missing the team ID, so macOS refused to install it.
- **Raise `CURRENT_PROJECT_VERSION` in `mac/project.yml` for every build you install**, or macOS keeps running the old blocker.
- **GitHub sometimes has no free Mac.** A release run can wait 15 minutes and then fail with "The job was not acquired by Runner". Then build on a Mac from the tag (`git worktree add <folder> v0.1.2`, then `scripts/release.sh` there) and run `gh release create v0.1.2 <dmg> --verify-tag --generate-notes`.
- **A release only matters when `mac/` changed.** Server changes go live on merge. Check with `git diff --stat <last tag> origin/main -- mac`.
- **After a merge, check the content on `main`, not the commits.** PRs are squash-merged, so a branch's commits never appear on `main`.

**Server**
- **The server goes live from `main` on every merge** (`.github/workflows/deploy-server.yml`, needs the `CLOUDFLARE_API_TOKEN` GitHub secret). Never deploy an unmerged branch by hand.
- **Partner passkeys belong to the server's address.** Changing the address (`SERVER_URL`, `routes` in `server/wrangler.toml`) means every partner must accept again.
- **Workers KV reads can be up to a minute old.** Do not time a test by reading a value back from KV. To see when the Mac checks the server, read the app's log: `log show --predicate 'subsystem == "BadAppBlock"'` shows `Checking the server`.
- **Personal data never goes in the repo**, which is public. The owner's address is the `ALERT_EMAIL` secret, not a setting in `wrangler.toml`.
- **Email limits:** Resend's free plan sends 100 emails a day. The server warns `ALERT_EMAIL` at 80, and when the 20-invites-an-hour limit refuses an invite.

**Emails and pages**
- **A drawing of an email shows the sender, the subject and the body, each labelled.** A drawing of only the inbox line or only the heading is not enough to approve.

**Git**
- **To update a PR with `main`, merge `main` into the branch.** Rebasing needs a force-push, which is blocked.

## 12. Map

```
mac/                     Xcode project: menu bar app and filter system extension
  Core/                  Swift package: blocking and strict mode rules, tested with swift test
server/                  Cloudflare Worker (JavaScript), tested with node --test
design/                  design system and approved mockups (owned by the code owners)
scripts/                 verify.sh, hooks/pre-commit
.claude/                 Claude Code skills, hooks, settings
.github/                 workflows, PR template
```
