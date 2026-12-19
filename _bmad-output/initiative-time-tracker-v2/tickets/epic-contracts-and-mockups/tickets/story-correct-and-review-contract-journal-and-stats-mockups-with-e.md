---
id: 2
type: story
title: "Correct-and-review contract: journal and Stats mockups with EXPERIENCE.md"
parent: epic-contracts-and-mockups
covers: [E01B-REQ-07, E01B-REQ-08, E01B-REQ-09, E01B-REQ-16, E01B-REQ-18, E01B-REQ-22, E01B-REQ-24]
okrs: [OKR-3]
invariants: [INV-12, INV-14, INV-15]
context: [docs/v2/DESIGN.md, docs/v2/EXPERIENCE.md, docs/v2/mockups/journal.html, docs/v2/mockups/stats.html]
after: [1]
refined: false   # author sign-off: PENDING (Vadim)
hitl: true
risk: low
---

# Correct-and-review contract: journal and Stats mockups with EXPERIENCE.md

## Description

The author and coding agents see the prototype B journal (day strip, gap, composer, overlap, + Add note) and Stats (full previous period, so far) in light and dark, with empty states, undo and overlap rules in EXPERIENCE.md. E04 and E05 start their UI stories from it.

## Requirements

- **E01B-REQ-07 — Journal:** The journal mockup shall show the day strip, entries, a gap, the summary card and the inline composer of prototype B (D1).
- **E01B-REQ-08 — Full previous period:** The Stats mockup shall compare the period with the full previous period and show both exact ranges (D2).
- **E01B-REQ-09 — So far:** WHILE the shown period is current, the Stats mockup shall show "so far" and "Week in progress · day N of 7" (D2).
- **E01B-REQ-16 — Empty states:** EXPERIENCE.md shall define the empty states of the palette, the popover, the journal and Stats.
- **E01B-REQ-18 — Undo and overlap:** EXPERIENCE.md shall define undo after delete and the overlap warning with "Trim".
- **E01B-REQ-22 (OKR-3) — Correction route count:** The epic shall record the user actions to change the time or note of a saved entry, counted on the mockups.
- **E01B-REQ-24 — Author sign-off:** The author shall sign off each mockup set and its EXPERIENCE.md sections before a UI story that uses them starts.

## Invariants & Boundaries

- Binding invariants: `INV-12` (local only), `INV-14` (tokens only), `INV-15` (English UI).
- Must not change: the shared stylesheet and screens from S1 except for fixes; DESIGN.md decisions.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E01B-REQ-07 | Open `journal.html`, both themes | Day strip, entries with rails, running entry, gap "20m untracked" and "+ Log 20m", "+ Add note", summary card, composer with overlap warning and "Trim" | Screenshot review |
| E01B-REQ-08, 09 | Open `stats.html` | Hero total, pill "+1h 05m vs full Nov 30 – Dec 6", "so far", "Week in progress · day 4 of 7", stacked bars, table toggle | Screenshot review |
| E01B-REQ-16 | EXPERIENCE.md, mockup empty frames | Empty states of palette, popover, journal and Stats | Read and screenshot |
| E01B-REQ-18 | EXPERIENCE.md | Undo toast rules and overlap warning with "Trim" | Read |
| E01B-REQ-22 | Epic Route counts | OKR-3 rows with action counts | Read |
| E01B-REQ-24 | Epic Notes | Author sign-off line before the first E04 UI story | Author signs |

Verify: The author opens `docs/v2/mockups/journal.html` and `stats.html` offline in both themes, reads EXPERIENCE.md sections Empty states and Undo and overlap, and signs off (or lists changes).

## References

- parent — _bmad-output/initiative-time-tracker-v2/tickets/epic-contracts-and-mockups/epic-contracts-and-mockups.md
- design — docs/v2/DESIGN.md, section Components
- experience — docs/v2/EXPERIENCE.md#empty-states
- experience — docs/v2/EXPERIENCE.md#undo-and-overlap
- mockups — docs/v2/mockups/journal.html
- mockups — docs/v2/mockups/stats.html
- prd — _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md, section E01b: Contracts and mockups

## Notes

- Decision: 2026-12-16 — drafted by Sally (headless) in the slicing run; files exist, author sign-off: PENDING (Vadim).
