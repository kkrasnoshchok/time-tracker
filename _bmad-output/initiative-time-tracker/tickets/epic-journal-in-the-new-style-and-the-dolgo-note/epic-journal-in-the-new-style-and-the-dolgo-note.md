---
type: epic
title: "Journal in the new style and the «долго» note"
parent: initiative-time-tracker
status: done
after: [epic-quiet-category-colors-and-the-design-foundation]
---

# Journal in the new style and the «долго» note

## Description

The Journal reads in one calm glance: day header with total «в фокусе», 44px rows, running entry on `surface-inset`; an entry of 8 hours or more carries a gray «долго» until its end time is fixed.

## Outcome

The Journal reads in one calm glance: day header with total «в фокусе», 44px rows, running entry on `surface-inset`; an entry of 8 hours or more carries a gray «долго» until its end time is fixed.

## Requirements

- R1 (parent R1): App code draws every surface from a shared semantic token layer (colors, type, spacing, radii, hairline ring) and a small set of base components: primary and ghost button, card, input field, badge, category dot, category token. Token values equal `DESIGN.md` frontmatter. Outside the token layer, `App/` has no hex literals, no system accent/`.red`/`.blue` colors and no ad-hoc font sizes (checked by grep). A preview or screenshot shows each component in its states.
- R5 (parent R5): The Journal shows days, rows and totals in the design language. Screenshot matches `journal-row` (44px, dot + gray category name, tabular duration) and day header with `day-total` and «в фокусе»; the running entry sits on `surface-inset` with `body-emphasis` duration. List width stays stable on selection.
- R8 (parent R8): An entry that lasted 8 hours or more carries the note «долго». Tests with an injected clock (seen failing first): 7h59m shows no note, 8h00m shows «долго», for both running and finished entries. The note is a gray `caption` beside the duration in the Journal row and the popover, disappears once an edit brings the duration under 8h, and uses no color, alarm or notification.

## Constraints

- Original requirements and constraints in parent and archived epics.

## Done when

- Historical story outcomes recorded; no new execution implied.

## References

- parent — _bmad-output/initiative-time-tracker/initiative-time-tracker.md
- source — _bmad-output/initiative-time-tracker/archive-v6/epics.md

## Notes

- Retrospective: epic-journal-in-the-new-style-and-the-dolgo-note-retrospective.md
