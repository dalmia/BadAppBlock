@AGENTS.md

## Claude Code notes

### Skills (in `.claude/skills/`)

| Skill | Use when |
|---|---|
| `feature-mockups` | Any new or changed screen, email or web page, and any screen options shown while brainstorming. Always first, before code |
| `build-feature` | Building a slice or feature end to end |
| `verify` | Before opening or updating a PR |
| `review-pr` | Reviewing a PR (CI uses this too) |

### Hooks

`.claude/hooks/guard.sh` runs before every Bash command. It blocks:
- `--no-verify`
- force pushes
- pushes to `main`

If it blocks you, don't work around it. Tell the person you are working with.

It also blocks any single command that contains both `push` and `main`, even `git push origin my-branch && gh pr create --base main`. Run the push and `gh pr create` as two separate commands.

`.claude/hooks/ui-mockup-gate.sh` runs before and after every edit or command. The first time a session touches a screen file (`mac/App/Views.swift`, `mac/App/App.swift`, `server/src/app.js`), it asks the person to confirm the mockup was approved. Never ask them to allow it unless they have approved a drawn mockup of that change.

### Style of replies

- Short, plain, PM-level. Lead with the answer.
- When you finish a PR, give one line on what changed, the PR link, and what to try on the Mac.
