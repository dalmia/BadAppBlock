Approved by Aman Dalmia on 2026-12-25

# BadAppBlock v1 mockups

Canvas: https://claude.ai/artifact/GtFpbzDAyL5Hcywhbw6edT

Dark only. The source of every screen is in `source/`.

## Screens
- `Main.dc.html`: Blocks tab
- `EditBlock.dc.html`: Blocks tab, editing a block
- `Strict.dc.html`: Strict mode tab
- `Email.dc.html`: the emails to the partner
- `Approve.dc.html`: the page the partner sees after tapping a button

## Flows (one row each on the canvas, `source/f<row>-<step>.dc.html`)
1. Make a block
2. Delete a block
3. Add a partner
4. Partner declines
5. Turn on strict mode
6. Ask to unlock, partner approves
7. Ask to unlock, partner denies
8. Blocker deleted while strict mode is on

## Colours
| Use | Colour |
|---|---|
| Background | `#0E1220` |
| Cards and fields | `#1A2034` |
| Lines | `#2A3150` |
| Text | `#F2F4FA` |
| Second text | `#A9B0C6` |
| Buttons and switches on | `#2F62F0` |
| Switch off | `#3A4260` |
| Pending | `#FFC56B` |
| Declined, denied, delete | `#FF8A8A` |
| Accepted, approved tick | `#3FCF8E` |

Font: Inter, falling back to the system font.

Approved by Aman Dalmia on 2026-12-25: `source/expired-link.dc.html`, the page a partner sees for an expired invite or unlock link
Approved by Aman Dalmia on 2026-12-25: the 480-wide window and `source/invite-sent-countdown`, `invite-spinner`, `invite-not-sent`, `partner-remove`, `remove-confirm`, `delete-confirm`, `unlock-spinner`, `spotlight-window` (.dc.html)
Approved by Aman Dalmia on 2026-12-25: partner emails from "<name> from BadAppBlock" at hello@badappblock.org, with the headings in `source/Email.dc.html` and `source/sender-c10` to `sender-c13` (.dc.html)
Approved by Aman Dalmia on 2026-12-25: warning emails to the owner at 80 of 100 daily emails and when an invite is refused, `source/warning-emails.dc.html`
