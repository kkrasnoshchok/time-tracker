---
type: epic
title: "Menu bar, popover and settings"
parent: initiative-time-tracker-v2
covers: [E03b, CAP-4]
okrs: [OKR-1, OKR-6]
invariants: [INV-1, INV-2, INV-3, INV-9, INV-12, INV-14, INV-15]
sources:
  - _bmad-output/initiative-time-tracker-v2/initiative-time-tracker-v2.md
  - _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md
companions:
  - docs/v2/DESIGN.md
  - docs/v2/EXPERIENCE.md
  - docs/v2/mockups/popover.html
  - _bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md
after: [epic-palette-note-luminous, epic-spikes, epic-contracts-and-mockups]
refined: false
risk: medium
---

# Menu bar, popover and settings

## Description

The always-present half of capture: the menu bar item with the category glyph, name and minutes, a 3 s nudge after a start, the popover with seconds and an always-visible note that `⌃⌥N` opens from anywhere, hotkey and theme settings, and the English-only UI. Parent: [initiative-time-tracker-v2](../../initiative-time-tracker-v2.md), PRD section [Epic map](../../prd-time-tracker-v2/prd-time-tracker-v2.md#epic-map). This is E03b; the palette half of the old E03 is [epic-palette-note-luminous](../epic-palette-note-luminous/epic-palette-note-luminous.md).

## Outcome

The author sees what runs at a glance, adds a note after a start without the palette, and uses an English-only app whose state survives a relaunch.

## OKRs

| ID | Measure | Baseline | Passable | Good | Excellent | How Measured | Owning Stories |
| --- | --- | --- | --- | --- | --- | --- | --- |
| OKR-1 | User actions from hotkey to a running timer for a new activity | not measured | hotkey + typing + 2 confirmations | hotkey + typing + 1 Return | Good + note in the same line | XCUITest action count incl. the `⌃⌥N` note path | S2 (entry 2) |
| OKR-6 | Consecutive days of real use as the only tracker | 0 | 5 working days, 0 lost entries | 7 days, ≤ 3 blocking remarks | 14 days, no blocking remark | Author's daily log; read at E07 | S4 (entry 4: daily-use readiness) |

## Invariants

- **INV-1 — One running entry:** TimeStore shall keep at most one TimeEntry with `end == nil`.
- **INV-2 — Running flag:** The app shall decide that a timer runs only from `end == nil`.
- **INV-3 — Injected clock:** TimeTrackerCore shall read the current time only through `TimeProvider`.
- **INV-9 — Draft survives errors:** IF a save fails, THEN the app shall keep the user's typed text in the open field.
- **INV-12 — Local only:** The app shall send no user data off the Mac.
- **INV-14 — Tokens only:** App views shall take colors, type sizes and motion only from the v2 token layer that `scripts/check-tokens.sh` guards.
- **INV-15 — English UI:** The app shall show interface strings only in English; user titles, notes and export columns stay untranslated.

## Requirements

Source: PRD [Epic map, E03b](../../prd-time-tracker-v2/prd-time-tracker-v2.md#e03b-menu-bar-popover-and-settings) "Saved for this epic", PRD table "What stays, changes, is added", DESIGN.md (Components: menu bar item, popover, feedback), the [arch spine](../../arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md) AD-9, AD-15, AD-17, and [EXPERIENCE.md](../../../../docs/v2/EXPERIENCE.md#keyboard-map). The menu bar technology comes from spike 1.4 (OQ-5).

- **E03B-REQ-01 — Menu bar running:** WHILE a timer runs, the menu bar item shall show the category glyph, name and elapsed time as `h:mm` (R08).
- **E03B-REQ-02 — Menu bar idle:** WHILE no timer runs, the menu bar item shall show the outline clock glyph only.
- **E03B-REQ-03 — Popover seconds:** WHILE the popover is open, the popover shall show the elapsed time with seconds.
- **E03B-REQ-04 — Popover actions:** The popover live card shall offer Stop `⌘.` and Switch `⌃⌥T`.
- **E03B-REQ-05 — Idle popover:** WHILE no timer runs, the popover shall show a "Start ⌃⌥T" row and the last 3 entries to resume.
- **E03B-REQ-06 — One tick:** The menu bar minutes and the popover seconds shall come from the one App tick (AD-15).
- **E03B-REQ-07 — Window close:** WHEN the user closes an app window, the app shall keep the timer running.
- **E03B-REQ-08 — Start nudge:** WHEN an entry starts without a note, the app shall show "Started … · Add note ⌃⌥N" under the menu bar for 3 s.
- **E03B-REQ-09 — Noted nudge:** WHEN an entry starts with a note, the app shall show "note saved" in the nudge instead.
- **E03B-REQ-10 — Note hotkey:** WHEN the user presses `⌃⌥N`, the app shall open the popover with focus in the note field (D3).
- **E03B-REQ-11 — Note autosave:** The popover note field shall stay visible and save the note automatically after typing settles.
- **E03B-REQ-12 — Note without timer:** IF the user presses `⌃⌥N` while no timer runs, THEN the app shall open the idle popover as EXPERIENCE.md defines.
- **E03B-REQ-13 — Note save fails:** IF a note save fails, THEN the popover shall keep the typed note and show the error (INV-9).
- **E03B-REQ-14 — Hotkey conflict:** IF a new hotkey conflicts, THEN Settings shall keep the previous working combination (R09).
- **E03B-REQ-15 — Note hotkey setting:** Settings shall let the user change the note hotkey beside the palette and journal hotkeys.
- **E03B-REQ-16 — Theme setting:** Settings shall switch between light, dark and system themes, with blue-black as the dark theme.
- **E03B-REQ-17 — Relaunch:** WHEN the app relaunches, the app shall restore the running entry, the hotkeys and the theme.
- **E03B-REQ-18 — English strings:** The App shall show the about 250 v1 interface strings in English from the `en` String Catalog (INV-15).
- **E03B-REQ-19 — Cyrillic guard:** The guard test shall fail when an App interface string contains a Cyrillic character.
- **E03B-REQ-20 (OKR-1) — Note path count:** The UI test shall count the user actions of the `⌃⌥N` note path after a start.
- **E03B-REQ-21 (OKR-6) — Keyboard journey:** The author shall run UJ-1 end to end by keyboard in light and dark themes.

## Story Coverage Matrix

Preliminary: sliced from DESIGN.md and the E01b popover mockup drafts before the author signed them off.

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **S1** (entry 1) | Menu bar item and popover show what runs (glyph, name, minutes; seconds, Stop, Switch, idle) | E03B-REQ-01..07 | INV-1, INV-2, INV-3, INV-12, INV-14 | — |
| **S2** (entry 2) | Note after start: 3 s nudge, `⌃⌥N`, autosaved note | E03B-REQ-08..13, 20 | INV-3, INV-9, INV-12, INV-14, INV-15 | OKR-1 |
| **S3** (entry 3) | Settings: hotkeys with conflict fallback and theme, state survives a relaunch | E03B-REQ-14..17 | INV-1, INV-2, INV-14, INV-15 | — |
| **S4** (entry 4) | English-only UI with the Cyrillic guard; UJ-1 end to end by keyboard | E03B-REQ-18, 19, 21 | INV-15 | OKR-6 (readiness) |

## Done when

- While a timer runs, the menu bar item shows the category glyph, name and elapsed minutes; the popover shows seconds (R08).
- After a start, a nudge under the menu bar shows "Started … · Add note ⌃⌥N" for 3 s, or "note saved" when the entry has a note (D3).
- `⌃⌥N` opens the popover with focus in the always-visible note field, which saves automatically (D3).
- A conflicting new hotkey leaves the previous working combination in place (R09); the theme setting switches themes, with blue-black as the default dark theme.
- About 250 Russian v1 strings are translated into the `en` String Catalog, and a "no Cyrillic in UI" guard test passes.
- The author runs UJ-1 end to end by keyboard and the state survives a relaunch, in light and dark themes.

## Boundaries

- Non-goal: palette and tokens — epic-palette-note-luminous (E03a).
- Non-goal: reminders and login item — Should, after the signing decision (OQ-9).
- Touch point: KeyboardShortcuts 1.10.0 — global hotkeys, consumed; owner: this epic.
- Touch point: macOS menu bar technology — chosen by the epic-spikes spike 2 verdict.

## References

- parent — _bmad-output/initiative-time-tracker-v2/initiative-time-tracker-v2.md, section Capabilities
- prd — _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md, section Epic map (E03b)
- design — docs/v2/DESIGN.md, section Components (menu bar item, popover, feedback)
- experience — docs/v2/EXPERIENCE.md, sections Note after start, Keyboard map, Hotkey conflict check
- mockups — docs/v2/mockups/popover.html
- architecture — _bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md, AD-9, AD-15, AD-17

## Notes

- Decision: 2026-12-14 — E03 is split; this epic is E03b (menu bar, popover, settings). No stories yet.
- Waits on epic-palette-note-luminous because: the token layer and the palette start path come first.
- Waits on epic-spikes because: spike 2 picks `MenuBarExtra` or `NSStatusItem`; spike 3 decides what signing allows.
- Assumption: the theme setting offers light, dark and system; Deep Green stays an experiment outside the setting.
- Decision: 2026-12-16 — Sofia (headless) wrote the requirements without a `prd-epic`; the epic stays `refined: false` until spike 1.4 gives OQ-5 and the author answers OQ-25, OQ-26 and OQ-28.
- Decision: 2026-12-16 — slicing is preliminary: it rests on DESIGN.md and the E01b popover mockup drafts, which the author has not signed off; re-check after sign-off of E01b S1 and the spike 1.4 verdict.
- Decision: 2026-12-16 — four stories: what runs (menu bar and popover), the note path, settings with relaunch, then the translation pass last, so it translates only the strings the earlier stories did not rewrite. UJ-1 end to end sits in S4 as the closing check.
- Decision: 2026-12-16 — requirement ids are `E03B-REQ-NN` (uppercase B), as in E01a.
- Open question: OQ-25 — `⌘.` is the macOS "cancel" key in text fields; when focus is in the popover note, does `⌘.` stop the timer or only leave the field? Sally proposes: leave the field first, a second `⌘.` stops. Author; before S1.
- Open question: OQ-26 — `⌃⌥N` with no running timer: Sally proposes the idle popover with the hint "Start a timer first · ⌃⌥T" and no note field. Author; before S2.
- Open question: OQ-28 — the idle popover layout (DESIGN.md assumption, drawn in the mockup as a proposal). Author; before S1.
- Open question: Rectangle Pro runs at login on the author's Mac; its default key map is believed to use `⌃⌥T` and `⌃⌥J` (not verified on this Mac). Check by pressing both with Rectangle Pro running; see EXPERIENCE.md, Hotkey conflict check. Author; before S3.
- Open question: estimate unit of the plan's 6–9 days for E03 (both halves) is unknown — the author does not know (OQ-7).
- Done 2026-12-17 (night run, uncommitted): S4 strings part — v1 Russian interface strings in App and Core messages replaced by English literals; `scripts/check-no-cyrillic.sh` + fixture tests `scripts/test-check-no-cyrillic.sh` run in `scripts/ci-local.sh`; `developmentLanguage: en` in `project.yml`. Starter categories for a fresh install are now Work / Study / Personal (existing stores keep their names). Not done: the `en` String Catalog file and the author's UJ-1 keyboard pass.
