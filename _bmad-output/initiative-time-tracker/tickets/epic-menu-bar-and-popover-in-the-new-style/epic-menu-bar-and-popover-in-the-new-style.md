---
type: epic
title: "Menu bar and popover in the new style"
parent: initiative-time-tracker
status: done
after: [epic-quiet-category-colors-and-the-design-foundation]
---

# Menu bar and popover in the new style

## Description

The menu bar item shows category and elapsed time as plain text; the popover shows «Таймер не запущен» with the hotkey hint when idle, and «долго» beside a long running timer.

## Outcome

The menu bar item shows category and elapsed time as plain text; the popover shows «Таймер не запущен» with the hotkey hint when idle, and «долго» beside a long running timer.

## Requirements

- R1 (parent R1): App code draws every surface from a shared semantic token layer (colors, type, spacing, radii, hairline ring) and a small set of base components: primary and ghost button, card, input field, badge, category dot, category token. Token values equal `DESIGN.md` frontmatter. Outside the token layer, `App/` has no hex literals, no system accent/`.red`/`.blue` colors and no ad-hoc font sizes (checked by grep). A preview or screenshot shows each component in its states.
- R6 (parent R6): The menu bar item and popover show the running category and elapsed time in the design language. Item shows category and elapsed time as plain text, no color or animation; popover shows «Таймер не запущен» with the Palette hotkey hint when idle; no extra translucent background.
- R7 (parent R7): Entry detail, add-entry sheet, Categories chrome, Settings and error messages use the same tokens and components. Errors render as one `text-primary` line on a `surface-inset` strip with a line icon (no `.red`, which `CategoriesView` uses today); each remaining screen passes the FR1 grep check and has at most one primary button.
- R8 (parent R8): An entry that lasted 8 hours or more carries the note «долго». Tests with an injected clock (seen failing first): 7h59m shows no note, 8h00m shows «долго», for both running and finished entries. The note is a gray `caption` beside the duration in the Journal row and the popover, disappears once an edit brings the duration under 8h, and uses no color, alarm or notification.

## Constraints

- Original requirements and constraints in parent and archived epics.

## Done when

- Historical story outcomes recorded; no new execution implied.

## References

- parent — _bmad-output/initiative-time-tracker/initiative-time-tracker.md
- source — _bmad-output/initiative-time-tracker/archive-v6/epics.md

## Notes

- Retrospective: epic-menu-bar-and-popover-in-the-new-style-retrospective.md
