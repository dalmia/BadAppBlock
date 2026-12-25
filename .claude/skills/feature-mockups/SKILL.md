---
name: feature-mockups
description: Design the screens for a new or changed feature BEFORE writing UI code, using the BadAppBlock design system, then store the mockups in the repo (standalone HTML + PNG + index) and get them approved by one of the code owners. Use for any new screen, changed screen, new state, partner email, Accept or Approve web page, or copy change. Also use when showing screen options to choose between while brainstorming, even before mockups are asked for.
---

# Feature mockups

No UI code before the mockups are approved. This skill takes you from an idea to approved mockups stored in `design/mockups/<feature>/`.

## 0. Read first (every time)

- Everything in `design/system/`: principles, components, colours, sizes, fonts and copy rules
- `design/mockups/`: what exists. Reuse the existing components; do not invent new ones.
- `AGENTS.md` §2 (scope) and §7 (design rules)

If the feature isn't in scope (`AGENTS.md` §2), stop and ask one of the code owners.

## 1. List the flows and states before drawing

Write a short list, ask the person you are working with to confirm it if it is not obvious, and design from it:

- **One row per user flow**, named in plain words, e.g. "2 · Invite a partner, partner accepts".
- **Every state of every screen:**
  - first use, no blocks yet
  - normal
  - after the action
  - waiting for the partner
  - strict mode on, and what each locked control looks like
  - error or offline (if it can happen)
  - switch on and off
  - long text (a long block name, a block with 30 websites)
- **Screen titles say what just happened**: "After tapping Ask my partner to unlock", "Partner declined".

## 2. Make the mockups

**Always make mockups on a Claude Design canvas** (Design artifact type).

Artboard sizes:

| What | Size |
|---|---|
| Menu bar window (Blocks tab, Strict mode tab) | 360 × 560 |
| Partner email (invite, unlock request) | 560 wide, as tall as its content |
| Page after the partner taps a button | 390 wide (most partners open the email on a phone) |

- One row per flow, with a title note above each row (`N · Flow name`).
- Shared parts go in building-block artboards on a separate "blocks" page.
- Link the screens so the row plays as a prototype.

Only if the Claude Design tools are not in your session: write plain HTML, one `<figure class="screen" id="ScreenName">` per screen at the sizes above, inline styles. Put it directly into `design/mockups/<feature>/` and make the PNGs with the snippet in `reference.md`.

Rules while drawing:
- Use the design system's values only.
- One obvious next step per screen.
- Locked controls under strict mode are greyed out.
- **Copy:**
  - very few words
  - **no full stop on one-liners**
  - never expose internal rules (e.g. how often the app checks)
- **Dark only.** No light versions.
- **Visual, not wordy:** short labels, switches, a coloured dot and one word for status. No explaining sentences.

## 3. Self-review (before asking for approval)

Go through every screen and fix anything that fails:

- [ ] Only design system colours. No grey or low-contrast text.
- [ ] Every one-liner has no full stop. No jargon.
- [ ] The main action is obvious. Nothing extra on the screen.
- [ ] All states from step 1 are drawn.
- [ ] Each component matches the design system.
- [ ] Names and numbers are consistent across screens (the same block shows the same name and website count everywhere).

## 4. Export into the repo

Save into `design/mockups/<feature>/`:
- `NN-<flow>.html` (standalone, works offline)
- `png/NN-<Screen>.png`
- `index.md`: the list of flows with PNG links
- `source/`: the raw canvas (`canvas.json` and every `*.dc.html`), so it can be re-opened in Claude Design

If `design/tools/` has an export script, use it. Otherwise make the PNGs with the snippet in `reference.md`.

Check the export: open every PNG, and confirm that the number of screens matches the canvas.

## 5. Get approval

- Show one of the code owners the PNGs with one line per flow.
- Change things until they say yes. Re-export after every change, so the repo always matches the canvas.
- When they approve, add a line at the top of `design/mockups/<feature>/index.md`: `Approved by <name> on YYYY-MM-DD`.

## 6. Then build

- Only now write UI code (`build-feature` skill).
- The PR links `design/mockups/<feature>/index.md`.

See `reference.md` for the folder shape and the PNG snippet.
