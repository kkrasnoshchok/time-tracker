---
type: epic
title: "Palette in the new style"
parent: initiative-time-tracker
status: done
after: [epic-quiet-category-colors-and-the-design-foundation]
---

# Palette in the new style

## Description

The Palette becomes an opaque paper panel with a tinted category token, 60px field and 40px rows; behavior and typed-line grammar are unchanged.

## Outcome

The Palette becomes an opaque paper panel with a tinted category token, 60px field and 40px rows; behavior and typed-line grammar are unchanged.

## Requirements

- R1 (parent R1): App code draws every surface from a shared semantic token layer (colors, type, spacing, radii, hairline ring) and a small set of base components: primary and ghost button, card, input field, badge, category dot, category token. Token values equal `DESIGN.md` frontmatter. Outside the token layer, `App/` has no hex literals, no system accent/`.red`/`.blue` colors and no ad-hoc font sizes (checked by grep). A preview or screenshot shows each component in its states.
- R4 (parent R4): The Palette panel follows `DESIGN.md` and the Palette rows of `EXPERIENCE.md`. Screenshot matches the Palette panel spec (opaque white panel, radius 20, 60px field, tinted category token, 40px suggestion rows, three type levels 20/15/12, no icons in rows); Esc/Enter/focus-loss behavior and typed-line grammar unchanged.

## Constraints

- Original requirements and constraints in parent and archived epics.

## Done when

- Historical story outcomes recorded; no new execution implied.

## References

- parent — _bmad-output/initiative-time-tracker/initiative-time-tracker.md
- source — _bmad-output/initiative-time-tracker/archive-v6/epics.md

## Notes

- Retrospective: epic-palette-in-the-new-style-retrospective.md
