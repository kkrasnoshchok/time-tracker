---
id: 1
type: story
title: "Capture contract: palette, menu bar, nudge and popover mockups with EXPERIENCE.md"
parent: epic-contracts-and-mockups
covers: [E01B-REQ-01, E01B-REQ-02, E01B-REQ-03, E01B-REQ-04, E01B-REQ-05, E01B-REQ-06, E01B-REQ-10, E01B-REQ-11, E01B-REQ-12, E01B-REQ-13, E01B-REQ-14, E01B-REQ-15, E01B-REQ-17, E01B-REQ-19, E01B-REQ-20, E01B-REQ-21, E01B-REQ-23, E01B-REQ-24]
okrs: [OKR-1]
invariants: [INV-12, INV-14, INV-15]
context: [docs/v2/DESIGN.md, docs/v2/EXPERIENCE.md, docs/v2/mockups/index.html, docs/v2/mockups/palette.html, docs/v2/mockups/popover.html]
after: []
refined: false   # author sign-off: PENDING (Vadim)
hitl: true
risk: medium
---

# Capture contract: palette, menu bar, nudge and popover mockups with EXPERIENCE.md

## Description

The author and coding agents see the capture route of prototype B in light and dark (palette with ghost chip, -15m and // note that closes at once, menu bar minutes, 3 s nudge, popover seconds and note) and read its rules in EXPERIENCE.md. E03a and E03b start their UI stories from it.

## Requirements

- **E01B-REQ-01 — Palette line:** The palette mockup shall show the ghost category chip, a `-15m` shift and a `// note` in one input line.
- **E01B-REQ-02 — Palette closes:** The palette mockup shall show the palette closing at once after Return starts an entry (D3).
- **E01B-REQ-03 — Note paths:** The mockups shall show the four note paths: `//`, `⌃⌥N`, the 3 s nudge and "+ Add note" (D3).
- **E01B-REQ-04 — Popover:** The popover mockup shall show elapsed seconds, the always-visible note field, Stop `⌘.` and Switch `⌃⌥T`.
- **E01B-REQ-05 — Menu bar minutes:** The menu bar mockup shall show the category glyph, name and elapsed `h:mm` without seconds (review M1).
- **E01B-REQ-06 — No pause:** The mockups shall show no pause or resume state (review M1).
- **E01B-REQ-10 — English copy:** The mockups shall show interface strings only in English (INV-15).
- **E01B-REQ-11 — Luminous tokens:** The mockups shall take colors, type sizes and radii only from the Luminous tokens and the 6-step scale of DESIGN.md.
- **E01B-REQ-12 — Both themes:** The mockups shall render every screen in the light theme and the blue-black dark theme.
- **E01B-REQ-13 — Offline files:** The mockups shall open from disk by double click and send no network request (INV-12).
- **E01B-REQ-14 — Palette grammar:** EXPERIENCE.md shall define the palette grammar, including how `#` text reads now that tags are gone.
- **E01B-REQ-15 — Palette errors:** EXPERIENCE.md shall define the palette errors for a bad shift such as `-15h` and for a start before the previous end.
- **E01B-REQ-17 — Cheat sheet:** EXPERIENCE.md shall define the syntax cheat sheet that `⌘/` opens in the palette.
- **E01B-REQ-19 — Keyboard map:** EXPERIENCE.md shall hold the keyboard map of the palette, the popover, the journal, the composer and Stats.
- **E01B-REQ-20 — Hotkey check:** EXPERIENCE.md shall record the system-conflict check of `⌘.` and `⌃⌥N` with its method and result.
- **E01B-REQ-21 (OKR-1) — Capture route count:** The epic shall record the user actions from hotkey to a running timer, counted on the mockups.
- **E01B-REQ-23 — Design conflicts:** IF a mockup or EXPERIENCE.md rule contradicts DESIGN.md, THEN the epic shall record the conflict as an open question for the author.
- **E01B-REQ-24 — Author sign-off:** The author shall sign off each mockup set and its EXPERIENCE.md sections before a UI story that uses them starts.

## Invariants & Boundaries

- Binding invariants: `INV-12` (local only), `INV-14` (tokens only), `INV-15` (English UI).
- Must not change: DESIGN.md decisions; a conflict becomes an open question (E01B-REQ-23). No file under `App/`, `Packages/` or `project.yml`.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E01B-REQ-01..03 | Open `palette.html`, both themes | Ghost chip, `-15m` highlight, italic `// note`, parse row; "after Return" frame shows the palette gone, menu bar tick and nudge | Screenshot review |
| E01B-REQ-04..06 | Open `popover.html` | Live card with seconds, Stop `⌘.`, Switch `⌃⌥T`, note field with "Autosaves · ⌃⌥N from anywhere"; menu bar `h:mm`; no pause control anywhere | Screenshot review; text search for "Pause" returns nothing |
| E01B-REQ-10..13 | All mockup files | English copy only; colors from the `:root` Luminous tokens; light and dark toggle; no `http` reference | `grep -c "http" docs/v2/mockups/*` = 0 except comments; Playwright run shows 0 network requests |
| E01B-REQ-14, 15, 17 | EXPERIENCE.md | Grammar table, error table (`-15h`, start before previous end), `⌘/` cheat sheet | Read |
| E01B-REQ-19, 20 | EXPERIENCE.md | Keyboard map per surface; hotkey check with method and result | Read |
| E01B-REQ-21 | Epic Route counts | OKR-1 rows with action counts | Read |
| E01B-REQ-23, 24 | Epic Notes, EXPERIENCE.md Open questions | Conflicts as OQ lines; author sign-off line | Author reads and signs |

Verify: The author double-clicks `docs/v2/mockups/index.html` with Wi-Fi off, walks palette → popover in light and dark, reads EXPERIENCE.md sections Palette grammar to Hotkey conflict check, and signs off (or lists changes).

## References

- parent — _bmad-output/initiative-time-tracker-v2/tickets/epic-contracts-and-mockups/epic-contracts-and-mockups.md
- design — docs/v2/DESIGN.md, section Components
- experience — docs/v2/EXPERIENCE.md#palette-grammar
- experience — docs/v2/EXPERIENCE.md#hotkey-conflict-check
- mockups — docs/v2/mockups/palette.html
- mockups — docs/v2/mockups/popover.html
- prd — _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md, section E01b: Contracts and mockups

## Notes

- Decision: 2026-12-16 — drafted by Sally (headless) in the slicing run; files exist, author sign-off: PENDING (Vadim).
