---
type: epic
title: "Palette, note and Luminous"
parent: initiative-time-tracker-v2
covers: [E03a, CAP-3, CAP-4]
okrs: [OKR-1, OKR-2]
invariants: [INV-1, INV-2, INV-3, INV-8, INV-9, INV-12, INV-14, INV-15]
sources:
  - _bmad-output/initiative-time-tracker-v2/initiative-time-tracker-v2.md
  - _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md
companions:
  - docs/v2/DESIGN.md
  - docs/v2/EXPERIENCE.md
  - docs/v2/mockups/palette.html
  - _bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md
after: [epic-store-and-upgrade, epic-contracts-and-mockups]
refined: false
risk: medium
---

# Palette, note and Luminous

## Description

The Luminous token layer and the palette path: start a new or repeated activity with a ghost category chip, completion, a `-15m` shift and a `// note` in the same line; the palette closes at once after start. Parent: [initiative-time-tracker-v2](../../initiative-time-tracker-v2.md), PRD section [Epic map](../../prd-time-tracker-v2/prd-time-tracker-v2.md#epic-map). This is E03a; the menu bar, popover and settings half of the old E03 is [epic-menu-bar-popover-settings](../epic-menu-bar-popover-settings/epic-menu-bar-popover-settings.md).

## Outcome

The author starts a new activity with a note by keyboard only, in one line, and the palette is out of the way at once, in light and dark themes.

## OKRs

| ID | Measure | Baseline | Passable | Good | Excellent | How Measured | Owning Stories |
| --- | --- | --- | --- | --- | --- | --- | --- |
| OKR-1 | User actions from hotkey to a running timer for a new activity | not measured | hotkey + typing + 2 confirmations | hotkey + typing + 1 Return | Good + note in the same line | XCUITest action count; E03a done | S2 (entry 2) |
| OKR-2 | p95 hotkey → focused palette field, 50k synthetic entries | not measured | ≤ 300 ms | ≤ 150 ms | ≤ 100 ms | E01a method; 50 runs on the author's Mac | S2 (entry 2) |

## Invariants

- **INV-1 — One running entry:** TimeStore shall keep at most one TimeEntry with `end == nil`.
- **INV-2 — Running flag:** The app shall decide that a timer runs only from `end == nil`.
- **INV-3 — Injected clock:** TimeTrackerCore shall read the current time only through `TimeProvider`.
- **INV-8 — Atomic operations:** IF a start, stop, switch, edit or delete write fails, THEN TimeStore shall roll back every change of that operation.
- **INV-9 — Draft survives errors:** IF a save fails, THEN the app shall keep the user's typed text in the open field.
- **INV-12 — Local only:** The app shall send no user data off the Mac.
- **INV-14 — Tokens only:** App views shall take colors, type sizes and motion only from the v2 token layer that `scripts/check-tokens.sh` guards.
- **INV-15 — English UI:** The app shall show interface strings only in English; user titles, notes and export columns stay untranslated.

## Requirements

Source: PRD [Epic map, E03a](../../prd-time-tracker-v2/prd-time-tracker-v2.md#e03a-palette-note-and-luminous) "Saved for this epic", DESIGN.md (Colors, Typography, Motion, Components: palette), the [arch spine](../../arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md) AD-9..AD-13, AD-17, AD-19. Palette grammar and errors follow [EXPERIENCE.md](../../../../docs/v2/EXPERIENCE.md#palette-grammar); its rules marked as proposals wait for the author (OQ-23, OQ-24).

- **E03A-REQ-01 — Color roles:** The token layer shall hold every Luminous color role of DESIGN.md with a light and a dark value.
- **E03A-REQ-02 — Type scale:** The token layer shall map every type role of DESIGN.md to one step of the scale 11 · 13 · 16 · 20 · 30 · 44.
- **E03A-REQ-03 — Contrast table:** The token story shall re-run the contrast table on the Luminous values for every text role pair in both themes.
- **E03A-REQ-04 — Dark default:** The token layer shall offer blue-black as the only dark theme, without Deep Green.
- **E03A-REQ-05 — Motion tokens:** The token layer shall hold the motion tokens of DESIGN.md.
- **E03A-REQ-06 — Reduce Motion:** WHILE Reduce Motion is on, the App shall replace every token animation with an opacity change or no animation.
- **E03A-REQ-07 — Token guard:** `scripts/check-tokens.sh` shall pass on `App/` with the v2 token layer in place (INV-14).
- **E03A-REQ-08 — Category slot:** The App shall map the stored raw `colorHex` of a category to a category slot at render time (OQ-19).
- **E03A-REQ-09 — Focus:** WHEN the user presses the palette hotkey, the palette shall focus the activity field (R01).
- **E03A-REQ-10 — Ghost chip:** The palette shall show the default category as a ghost chip before any typing.
- **E03A-REQ-11 — Completion:** WHEN typed text prefixes a known category name, the palette shall show the ghost completion that ⇥ accepts.
- **E03A-REQ-12 — Armed backspace:** WHEN the user presses ⌫ twice at the start of the field, the palette shall arm the chip, then turn it into text.
- **E03A-REQ-13 — Start time fixed:** WHEN the user starts an entry, TimeStore shall fix the start time before any note input (R03).
- **E03A-REQ-14 — Return closes:** WHEN the user presses Return on a valid input, the palette shall start the entry and close at once (D3).
- **E03A-REQ-15 — Inline note:** WHERE the input contains `//`, the palette shall save the text after the first `//` as the note of the new entry (D3).
- **E03A-REQ-16 — Shift:** WHERE the input ends its title with a shift such as `-15m`, the palette shall start the entry that long before now.
- **E03A-REQ-17 — Bad shift:** IF a shift breaks a Palette errors rule of EXPERIENCE.md, such as `-15h`, THEN the palette shall show the error and start nothing.
- **E03A-REQ-18 — Hash is text:** The palette shall keep `#` tokens as plain title text, never as tags.
- **E03A-REQ-19 — Parse row:** The palette shall show the parsed start, shift and note in the action row before Return.
- **E03A-REQ-20 — New category:** WHEN the first word matches no category, the palette shall offer a new category with the next free color slot.
- **E03A-REQ-21 — Draft kept:** IF the start save fails, THEN the palette shall keep the typed text and show the error (INV-9).
- **E03A-REQ-22 — One entry per intent:** WHEN the user presses Return twice on one input, TimeStore shall create one entry (AD-10).
- **E03A-REQ-23 — English strings:** The palette shall take every new interface string from the `en` String Catalog (R15).
- **E03A-REQ-24 (OKR-1) — Capture count:** The UI test shall count the user actions from the palette hotkey to a running timer with a note.
- **E03A-REQ-25 (OKR-2) — Palette latency:** The palette shall emit the `palette.open` signpost that the E01a method reads for the p95 on 50k entries.
- **E03A-REQ-26 — Themes:** The palette shall render in the light theme and the blue-black dark theme from the token layer.

## Story Coverage Matrix

Preliminary: sliced from DESIGN.md and the E01b palette mockup drafts before the author signed them off.

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **S1** (entry 1) | Luminous tokens: v1 screens re-skinned in light and blue-black dark, guard green | E03A-REQ-01..08 | INV-14 | — |
| **S2** (entry 2) | Start a new activity with a shift and a `// note` in one line; palette closes at once | E03A-REQ-09, 10, 13..19, 21..26 | INV-1, INV-2, INV-3, INV-8, INV-9, INV-12, INV-14, INV-15 | OKR-1, OKR-2 |
| **S3** (entry 3) | Category chip by keyboard: completion, armed ⌫, picker, new category from the palette | E03A-REQ-11, 12, 20 | INV-8, INV-9, INV-14, INV-15 | — |

## Done when

- The palette focuses the activity field on the hotkey and shows the default category as a ghost chip before typing (R01).
- Return on a valid input starts the entry with the start time fixed before any note, and the palette closes at once (R03, D3).
- Text after `//` in the same line is saved as the note of the new entry (D3); `#` tokens are not parsed as tags.
- An unknown word offers a new category with the next free color.
- The token layer holds the Luminous colors, the confirmed 6-step type scale 11 · 13 · 16 · 20 · 30 · 44 with a re-run contrast table, blue-black as the default dark theme, and the motion tokens; `scripts/check-tokens.sh` passes.
- OKR-1 and OKR-2 are read with the E01a method on 50k synthetic entries.
- The palette error states and the `#` text rule match EXPERIENCE.md as signed off by the author.

## Boundaries

- Non-goal: menu bar item, nudge, popover, `⌃⌥N`, settings and the translation of v1 strings — epic-menu-bar-popover-settings (E03b).
- Non-goal: journal "+ Add note" — E04.
- Touch point: `App/Design/` token layer — owned here; E03b and E04 consume it.
- Touch point: `Packages/TimeTrackerCore/Sources/TimeTrackerCore/Palette/` parser and view model — changed here (`#` text read per EXPERIENCE.md; the tag plumbing is already gone in epic-store-and-upgrade).

## References

- parent — _bmad-output/initiative-time-tracker-v2/initiative-time-tracker-v2.md, section Capabilities
- prd — _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md, section Epic map (E03a)
- design — docs/v2/DESIGN.md, section Typography
- design — docs/v2/DESIGN.md, section Components (palette)
- experience — docs/v2/EXPERIENCE.md, sections Palette grammar, Palette errors, Keyboard map
- mockups — docs/v2/mockups/palette.html
- architecture — _bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md, AD-9..AD-13, AD-17, AD-19

## Notes

- Decision: 2026-12-14 — E03 is split; this epic is E03a (palette, note, Luminous). No stories yet.
- Decision: 2026-12-14 — the palette closes right after start; the in-line `//` note is the main note path (D3).
- Decision: 2026-12-14 — the 6-step type scale and the blue-black dark default are confirmed.
- Waits on epic-contracts-and-mockups because: EXPERIENCE.md fixes the palette grammar and errors before the first UI story.
- Decision: 2026-12-14 — new palette strings go into the `en` String Catalog from the first story; the translation of the remaining v1 strings is E03b (author confirmed).
- Decision: 2026-12-16 — Sofia (headless) refined the epic without a `prd-epic`: PRD saved lines, DESIGN.md, the arch spine and EXPERIENCE.md settle scope at personal stakes; the grammar details EXPERIENCE.md marks as proposals stay open questions.
- Decision: 2026-12-16 — the epic stays `refined: false` until OQ-23, OQ-24 and OQ-27 are answered; slicing is preliminary: it rests on DESIGN.md and the E01b palette mockup drafts, which the author has not signed off; re-check the split after sign-off of E01b S1.
- Decision: 2026-12-16 — three stories: tokens first (visible on v1 screens, no store change, so it can run in parallel with E02 when the author opens it), then the start path (OKR-1, OKR-2), then the chip interactions. The chip story is split from the start path because the start path already reaches Good with the ghost chip alone.
- Decision: 2026-12-16 — requirement ids are `E03A-REQ-NN` (uppercase A), as in E01a.
- Source conflict: v1 `PaletteParser` reads `#word` as a tag and accepts any `-Nh` shift (for example `-15h`) without a limit — PRD E03a says `#` is not a tag and EXPERIENCE.md makes `-15h` an error. Planned change, owned by S2; no PRD edit needed.
- Assumption: the epic-wide gate on epic-store-and-upgrade in the initiative `tickets.toml` holds S1 too; the author may start S1 earlier by hand, since S1 touches only `App/Design/` and the asset catalog.
- Open question: OQ-19 — amend DESIGN.md "stored by slot, not by hex" to "raw hex stored, slot mapped at render"? Author with Sally; before S1.
- Open question: OQ-23 — palette grammar for a first word that matches no category: title in the ghost category (Sally's proposal) or new category by default? Author; before S2.
- Open question: OQ-24 — shift limits: Sally proposes no upper cap but an error when the start falls before the previous entry's start, and `-Nh` above 12 h as an error. Author; before S2.
- Open question: OQ-27 — mapping of DESIGN.md roles (12, 14, 15, 17, 38, 46) onto the 6-step scale; the mockups use Sally's proposal in EXPERIENCE.md. Author with Sally; before S1.
- Open question: OKR-1 bands are proposals (OQ-15); E03a reads OKR-1. Author; before S2 closes.
- Open question: estimate unit of the plan's 6–9 days for E03 (both halves) is unknown — the author does not know (OQ-7).
- Done 2026-12-17 (night run, uncommitted, branch `v2/day-push`): S2 start path and the Core half of S3 — `PaletteGrammar` (`//` note verbatim, `-Nm/-Nh/-NhMm`, 12 h cap, `-0m`/`-5x` as text, `#` as text), `PaletteResolver` (typed category → known activity → ghost; "New category" second option, OQ-23 as decided), `PaletteTiming` (earliest start, OQ-24 as decided), English copy in `PaletteText`, `startTimer(… notes:)` in one save; App palette rebuilt on it (ghost chip, completion suffix, armed ⌫, ⌥↩, error row). Report: personal-orchestrator `.atlas/results/2026-12-17-time-tracker-v2.md`.
- Done 2026-12-17: S1 token layer — Luminous light + blue-black dark as dynamic colors, 6-step type scale, motion tokens with Reduce Motion, 8 v2 category slots; contrast table re-run (`docs/v2/contrast-table.md`) and pinned in `DesignTokenTests`.
- Assumption: 2026-12-17 — OQ-27 taken as Sally's mapping in EXPERIENCE.md (reversible, one file: `App/Design/Typography.swift`). OQ-19 taken as "raw hex stored, slot mapped at render"; v1 tone hexes get an explicit slot map so lagoon/slate/plum do not all fall to Graphite.
- Decision: 2026-12-17 — Return on an empty palette restarts the selected recent activity (EXPERIENCE.md, P1) instead of v1's "stop the running timer"; stop stays in the menu bar popover until E03b S1.
- Open: OKR-1 action count by XCUITest (E03A-REQ-24) and the ← category list of S3 are not built; String Catalog (E03A-REQ-23) not added — strings are English literals.
