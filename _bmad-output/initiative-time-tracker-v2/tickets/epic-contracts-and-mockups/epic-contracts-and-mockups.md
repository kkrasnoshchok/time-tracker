---
type: epic
title: "Contracts and mockups"
parent: initiative-time-tracker-v2
covers: [E01b, CAP-3, CAP-4]
okrs: [OKR-1, OKR-3]
invariants: [INV-12, INV-14, INV-15]
sources:
  - _bmad-output/initiative-time-tracker-v2/initiative-time-tracker-v2.md
  - _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md
companions:
  - docs/v2/DESIGN.md
  - docs/v2/EXPERIENCE.md
  - docs/v2/mockups/index.html
after: []
refined: true
risk: medium
---

# Contracts and mockups

## Description

Fixes the screen and behavior contracts that every UI epic builds on: HTML mockups of prototype B and Sally's EXPERIENCE.md. The product decisions D1–D3 of 2026-12-14 are drawn here, so UI stories start from one picture and one set of rules. Parent: [initiative-time-tracker-v2](../../initiative-time-tracker-v2.md), PRD section [Epic map](../../prd-time-tracker-v2/prd-time-tracker-v2.md#epic-map). This is E01b; the spikes half of the old E01 is [epic-spikes](../epic-spikes/epic-spikes.md).

## Outcome

Before the first E03a, E03b or E04 UI story, the author and the coding agents have prototype B mockups and an EXPERIENCE.md that agree with DESIGN.md.

## OKRs

| ID | Measure | Baseline | Passable | Good | Excellent | How Measured | Owning Stories |
| --- | --- | --- | --- | --- | --- | --- | --- |
| OKR-1 | User actions from hotkey to a running timer for a new activity | not measured | hotkey + typing + 2 confirmations | hotkey + typing + 1 Return | Good + note in the same line | Mockup route counted by hand (see Route counts); XCUITest later in E03a | S1 (entry 1) |
| OKR-3 | Actions to change time or note of a saved entry | not measured | ≤ 3 | 1 open + 1 save | Good, full keyboard path | Mockup route counted by hand (see Route counts); XCUITest later in E04 | S2 (entry 2) |

This epic moves no band directly; the mockups show the routes that OKR-1 and OKR-3 later measure. Bands are proposals (OQ-15).

## Invariants

- **INV-12 — Local only:** The app shall send no user data off the Mac.
- **INV-14 — Tokens only:** App views shall take colors, type sizes and motion only from the v2 token layer that `scripts/check-tokens.sh` guards.
- **INV-15 — English UI:** The app shall show interface strings only in English; user titles, notes and export columns stay untranslated.

## Requirements

Source: PRD [Epic map, E01b](../../prd-time-tracker-v2/prd-time-tracker-v2.md#e01b-contracts-and-mockups) "Saved for this epic", PRD Decisions D1–D3, DESIGN.md Open questions 2 and 3. Mockup clauses bind the files under `docs/v2/mockups/`; EXPERIENCE.md clauses bind `docs/v2/EXPERIENCE.md`.

- **E01B-REQ-01 — Palette line:** The palette mockup shall show the ghost category chip, a `-15m` shift and a `// note` in one input line.
- **E01B-REQ-02 — Palette closes:** The palette mockup shall show the palette closing at once after Return starts an entry (D3).
- **E01B-REQ-03 — Note paths:** The mockups shall show the four note paths: `//`, `⌃⌥N`, the 3 s nudge and "+ Add note" (D3).
- **E01B-REQ-04 — Popover:** The popover mockup shall show elapsed seconds, the always-visible note field, Stop `⌘.` and Switch `⌃⌥T`.
- **E01B-REQ-05 — Menu bar minutes:** The menu bar mockup shall show the category glyph, name and elapsed `h:mm` without seconds (review M1).
- **E01B-REQ-06 — No pause:** The mockups shall show no pause or resume state (review M1).
- **E01B-REQ-07 — Journal:** The journal mockup shall show the day strip, entries, a gap, the summary card and the inline composer of prototype B (D1).
- **E01B-REQ-08 — Full previous period:** The Stats mockup shall compare the period with the full previous period and show both exact ranges (D2).
- **E01B-REQ-09 — So far:** WHILE the shown period is current, the Stats mockup shall show "so far" and "Week in progress · day N of 7" (D2).
- **E01B-REQ-10 — English copy:** The mockups shall show interface strings only in English (INV-15).
- **E01B-REQ-11 — Luminous tokens:** The mockups shall take colors, type sizes and radii only from the Luminous tokens and the 6-step scale of DESIGN.md.
- **E01B-REQ-12 — Both themes:** The mockups shall render every screen in the light theme and the blue-black dark theme.
- **E01B-REQ-13 — Offline files:** The mockups shall open from disk by double click and send no network request (INV-12).
- **E01B-REQ-14 — Palette grammar:** EXPERIENCE.md shall define the palette grammar, including how `#` text reads now that tags are gone.
- **E01B-REQ-15 — Palette errors:** EXPERIENCE.md shall define the palette errors for a bad shift such as `-15h` and for a start before the previous end.
- **E01B-REQ-16 — Empty states:** EXPERIENCE.md shall define the empty states of the palette, the popover, the journal and Stats.
- **E01B-REQ-17 — Cheat sheet:** EXPERIENCE.md shall define the syntax cheat sheet that `⌘/` opens in the palette.
- **E01B-REQ-18 — Undo and overlap:** EXPERIENCE.md shall define undo after delete and the overlap warning with "Trim".
- **E01B-REQ-19 — Keyboard map:** EXPERIENCE.md shall hold the keyboard map of the palette, the popover, the journal, the composer and Stats.
- **E01B-REQ-20 — Hotkey check:** EXPERIENCE.md shall record the system-conflict check of `⌘.` and `⌃⌥N` with its method and result.
- **E01B-REQ-21 (OKR-1) — Capture route count:** The epic shall record the user actions from hotkey to a running timer, counted on the mockups.
- **E01B-REQ-22 (OKR-3) — Correction route count:** The epic shall record the user actions to change the time or note of a saved entry, counted on the mockups.
- **E01B-REQ-23 — Design conflicts:** IF a mockup or EXPERIENCE.md rule contradicts DESIGN.md, THEN the epic shall record the conflict as an open question for the author.
- **E01B-REQ-24 — Author sign-off:** The author shall sign off each mockup set and its EXPERIENCE.md sections before a UI story that uses them starts.

## Story Coverage Matrix

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **S1** (entry 1) | Capture contract: palette, menu bar, nudge and popover mockups plus the EXPERIENCE.md capture sections; E03a and E03b wait on it | E01B-REQ-01..06, 10..15, 17, 19..21, 23, 24 | INV-12, INV-14, INV-15 | — (counts OKR-1 route) |
| **S2** (entry 2) | Correct-and-review contract: journal and Stats mockups plus the EXPERIENCE.md empty states, undo and overlap; E04 and E05 wait on it | E01B-REQ-07..09, 16, 18, 22, 24 | INV-12, INV-14, INV-15 | — (counts OKR-3 route) |

## Route counts

Counted by hand on the mockups (2026-12-16, Sally, headless); an action is one key press or chord, one click, or one typing run. XCUITest counts in E03a and E04 replace these numbers.

| Route | Path on the mockups | Actions | OKR band it shows |
| --- | --- | --- | --- |
| OKR-1, new activity in the default category | `⌃⌥T` → type `Reading` → `↩` | 3 (hotkey + typing + 1 Return) | Good |
| OKR-1, new activity with note and shift | `⌃⌥T` → type `Reading -15m // ch. 4` → `↩` | 3, note in the same line | Excellent |
| OKR-1, other category by completion | `⌃⌥T` → type `wri` → `⇥` → type `Spec draft` → `↩` | 5 (hotkey + 2 typing runs + ⇥ + Return) | Passable (⇥ is a second confirmation) |
| OKR-1, note after start without palette | `⌃⌥N` → type note (autosaves) | 2 | — (note path, D3) |
| OKR-3, change the note of a saved entry (mouse) | click the entry → type in note → `⌘↩` | 3 (1 open + typing + 1 save) | Good |
| OKR-3, change the end time (keyboard) | `⌃⌥J` → `↓` to the entry → `↩` opens the composer → `⇥` to End → `↑` ×2 (+10 min) → `⌘↩` | 7 key presses (one `↓`), full keyboard | Passable by keyboard, Good by mouse (1 open + edit + 1 save) |
| OKR-3, add a missing note ("+ Add note") | hover → click "+ Add note" → type → `⌘↩` | 3 | Good |

Reading: "1 open + 1 save" (Good) is met with the mouse; the full keyboard path (Excellent) costs list navigation steps that OKR-3 does not count today. Open question OQ-29 asks how to count them.

## Done when

- HTML mockups of prototype B cover palette, popover, journal and stats, in English, with no pause or resume states, minutes in the menu bar and seconds in the popover (D1, review M1).
- The palette mockup closes at once after start and shows the note paths `//`, `⌃⌥N`, the 3 s nudge and "+ Add note" (D3).
- The Stats mockup compares with the full previous period and shows "so far" and "Week in progress · day N of 7" (D2).
- EXPERIENCE.md covers palette grammar (incl. how `#` text reads now that tags are gone), errors such as `-15h` and a start before the previous end, empty states, cheat sheet (`⌘/`), undo, overlap and the keyboard map.
- The `⌘.` and `⌃⌥N` system-conflict check is recorded in EXPERIENCE.md.
- Mockups use only the Luminous tokens and the confirmed 6-step type scale from DESIGN.md.
- The OKR-1 and OKR-3 route counts are in this file, and the author has signed off S1 before the first E03a UI story and S2 before the first E04 UI story.

## Boundaries

- Non-goal: Swift UI code, tokens in `App/Design/` — epic-palette-note-luminous (E03a).
- Non-goal: changes to DESIGN.md decisions; a conflict found here goes back to the author.
- Non-goal: categories screen, settings screen and onboarding mockups — they stay as prototype B; E03b and E04 draw them if needed.
- Touch point: `docs/v2/DESIGN.md` — read here; owner: author with Sally.

## References

- parent — _bmad-output/initiative-time-tracker-v2/initiative-time-tracker-v2.md, section Capabilities
- prd — _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md, section Epic map (E01b)
- prd — _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md, section Decisions, deferred questions and risks (D1–D3, OQ-13)
- design — docs/v2/DESIGN.md, section Components
- design — docs/v2/DESIGN.md, section Open questions (EXPERIENCE.md, palette error states)
- experience — docs/v2/EXPERIENCE.md
- mockups — docs/v2/mockups/index.html

## Notes

- Decision: 2026-12-14 — E01 is split; this epic is E01b (contracts and mockups).
- Decision: 2026-12-14 — D1 prototype B everywhere, D2 full previous period with "so far", D3 palette closes at once; the mockups draw these, not the decision-pack alternatives.
- Decision: 2026-12-16 — Sofia (headless) refined the epic without a `prd-epic`: the PRD "Saved for this epic" lines, D1–D3 and DESIGN.md settle the scope at personal stakes; Sally's UX work is the epic's own deliverable, so no separate `ux-epic` offer.
- Decision: 2026-12-16 — requirement ids are `E01B-REQ-NN` (uppercase B), as in E01a: `tickets.py` and `spec_lint.py` do not parse `E01b-REQ-NN`.
- Decision: 2026-12-16 — slicing: two stories by journey, not by artifact. S1 is the capture contract (UJ-1) that E03a and E03b wait on; S2 is the correct-and-review contract (UJ-2, UJ-3) that E04 and E05 wait on. Shared mockup rules (English, tokens, themes, offline) land in S1, which builds the shared stylesheet.
- Decision: 2026-12-16 — both stories were drafted in the same run by Sally (headless, BMAD 7 `bmad-agent-ux-designer`): `docs/v2/mockups/` and `docs/v2/EXPERIENCE.md`. Author sign-off: PENDING (Vadim).
- Decision: 2026-12-16 — the OQ numbers 16–22 are taken by the arch spine; new questions from this slice start at OQ-23.
- Assumption: the categories, settings and onboarding screens stay as prototype B and are not part of these mockups (PRD names only palette, popover, journal and stats).
- Open question: estimate unit of the plan's 4–6 days for E01 (both halves) is unknown — the author does not know (OQ-7).
- Open question: OQ-29 — OKR-3 counts "1 open + 1 save"; should list navigation keys (`↓` to the entry, `⇥` between fields) count as actions for the keyboard path? Author; before E04 reads OKR-3.
- Open question: OQ-23..OQ-28 — palette grammar, shift limits, `⌘.` inside text fields, `⌃⌥N` with no timer, type-role mapping and the idle popover are drawn as Sally's proposals in EXPERIENCE.md and the mockups; the author confirms or changes each at sign-off (listed in EXPERIENCE.md, Open questions).
