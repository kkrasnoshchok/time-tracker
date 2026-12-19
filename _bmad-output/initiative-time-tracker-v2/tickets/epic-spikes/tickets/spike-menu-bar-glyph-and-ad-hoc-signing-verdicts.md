---
id: 4
type: spike
title: "Menu bar glyph and ad-hoc signing verdicts"
parent: epic-spikes
covers: [E01A-REQ-21, E01A-REQ-22, E01A-REQ-23, E01A-REQ-24, E01A-REQ-25, E01A-REQ-26]
invariants: [INV-12]
context: [docs/v2/DESIGN.md, _bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md, project.yml]
after: []
refined: true
hitl: true
risk: medium
---

# Menu bar glyph and ad-hoc signing verdicts

## Description

Questions: can the menu bar show a colored category glyph through `MenuBarExtra`, or does E03b need the `NSStatusItem` fallback (OQ-5)? Can an ad-hoc signed build (`CODE_SIGN_IDENTITY: "-"`) post local notifications and register a login item, or does the author need a development identity (OQ-9)? The E03b menu bar story and any R11 Should work wait on the answers. The author runs the prototype on the author's Mac, looks at the menu bar in light and dark mode, answers the system prompts, and chooses. Answers go to `Decision:` lines in the [epic Notes](_bmad-output/initiative-time-tracker-v2/tickets/epic-spikes/epic-spikes.md).

## Approach

1. Build a throwaway prototype on a branch; v1 already uses `MenuBarExtra`.
2. Draw a colored SF Symbol glyph with a category color; try `NSStatusItem` only if `MenuBarExtra` fails.
3. Request notification permission and post one local notification from the ad-hoc signed build.
4. Register a login item, log out and in, and check whether the app starts.
5. Time box: one working session with the author.

## Acceptance Criteria

1. **E01A-REQ-21 — Colored glyph:** The menu bar spike shall show a colored category glyph through `MenuBarExtra` in light and dark menu bars.
   Verify: Two screenshots (light, dark) in the spike Notes.
2. **E01A-REQ-22 — AppKit fallback:** IF `MenuBarExtra` cannot show the colored glyph, THEN the menu bar spike shall show the glyph through `NSStatusItem`.
   Verify: Fallback screenshots, or the Notes record "fallback not needed".
3. **E01A-REQ-23 — Menu bar verdict:** The menu bar spike shall record the chosen technology with screenshots for the E03b menu bar story (OQ-5).
   Verify: A dated `Decision:` line for OQ-5 in the epic Notes.
4. **E01A-REQ-24 — Notifications:** The signing spike shall record whether an ad-hoc signed build can request permission and post a local notification.
   Verify: The Notes record the permission prompt result and whether the notification appeared.
5. **E01A-REQ-25 — Login item:** The signing spike shall record whether an ad-hoc signed build can register a login item that starts the app at login.
   Verify: The Notes record the registration result and the app state after logout and login.
6. **E01A-REQ-26 — Signing options:** The signing spike shall give the author each OQ-9 option with its observed consequences.
   Verify: The author's choice is a dated `Decision:` line for OQ-9 in the epic Notes.

## Invariants & Boundaries

- Binding invariants: `INV-12` (local only).
- Must not change: the v1 menu bar of the main branch; the glyph's final look and states belong to E01b mockups and E03b.

## References

- parent — _bmad-output/initiative-time-tracker-v2/tickets/epic-spikes/epic-spikes.md, section Requirements
- design — docs/v2/DESIGN.md, section Components
- prd — _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md, section Decisions, deferred questions and risks (OQ-5, OQ-9)
- config — project.yml

## Notes

- Assumption: the prototype is not merged; only the verdicts and screenshots stay.
- Result (2026-12-16): prototype `spikes/menubar-glyph/` (not merged), verdict note `docs/v2/menubar-signing-verdict.md`. Real screenshots, notification dialog and login-at-logon are PENDING author run (6-step script in the note). Author sign-off: PENDING (Vadim).
