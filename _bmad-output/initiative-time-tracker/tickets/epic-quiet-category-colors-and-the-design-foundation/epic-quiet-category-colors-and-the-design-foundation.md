---
type: epic
title: "Quiet category colors and the design foundation"
parent: initiative-time-tracker
status: done
---

# Quiet category colors and the design foundation

## Description

Every existing category shows in one of eight muted tones with no data written, and `App/` gains the shared token layer and base components that later epics reuse.

## Outcome

Every existing category shows in one of eight muted tones with no data written, and `App/` gains the shared token layer and base components that later epics reuse.

## Requirements

- R1 (parent R1): App code draws every surface from a shared semantic token layer (colors, type, spacing, radii, hairline ring) and a small set of base components: primary and ghost button, card, input field, badge, category dot, category token. Token values equal `DESIGN.md` frontmatter. Outside the token layer, `App/` has no hex literals, no system accent/`.red`/`.blue` colors and no ad-hoc font sizes (checked by grep). A preview or screenshot shows each component in its states.
- R2 (parent R2): Any stored category `colorHex` is displayed as one of the eight category tones, with no change to stored data. Unit tests (seen failing first) cover `category-color-mapping.md`: all eight Core default hexes map to their distinct tones, an arbitrary hex maps to the nearest tone, an invalid hex maps to taupe. Existing categories show only tone colors after launch with no data written.
- R7 (parent R7): Entry detail, add-entry sheet, Categories chrome, Settings and error messages use the same tokens and components. Errors render as one `text-primary` line on a `surface-inset` strip with a line icon (no `.red`, which `CategoriesView` uses today); each remaining screen passes the FR1 grep check and has at most one primary button.

## Constraints

- Original requirements and constraints in parent and archived epics.

## Done when

- Historical story outcomes recorded; no new execution implied.

## References

- parent — _bmad-output/initiative-time-tracker/initiative-time-tracker.md
- source — _bmad-output/initiative-time-tracker/archive-v6/epics.md

## Notes

- Retrospective: epic-quiet-category-colors-and-the-design-foundation-retrospective.md
