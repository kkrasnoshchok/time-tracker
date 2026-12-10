---
type: epic
title: "Categories, entry editing, settings and errors"
parent: initiative-time-tracker
status: done
after: [epic-quiet-category-colors-and-the-design-foundation]
---

# Categories, entry editing, settings and errors

## Description

Category color is chosen from eight swatches; Entry detail, add sheet, Categories, Settings and all error messages use the same tokens, and no blue, red or default accent remains in the app.

## Outcome

Category color is chosen from eight swatches; Entry detail, add sheet, Categories, Settings and all error messages use the same tokens, and no blue, red or default accent remains in the app.

## Requirements

- R1 (parent R1): App code draws every surface from a shared semantic token layer (colors, type, spacing, radii, hairline ring) and a small set of base components: primary and ghost button, card, input field, badge, category dot, category token. Token values equal `DESIGN.md` frontmatter. Outside the token layer, `App/` has no hex literals, no system accent/`.red`/`.blue` colors and no ad-hoc font sizes (checked by grep). A preview or screenshot shows each component in its states.
- R3 (parent R3): The user picks a category's color from the eight tones in the Categories tab; free color input is gone. `ColorPicker` and `randomColor()` no longer exist in `CategoriesView`. A row offers eight swatches and selecting one saves that tone. A category added there takes the first unused tone, cycling after eight. Verified by tests of the choice rule and by running the app.
- R7 (parent R7): Entry detail, add-entry sheet, Categories chrome, Settings and error messages use the same tokens and components. Errors render as one `text-primary` line on a `surface-inset` strip with a line icon (no `.red`, which `CategoriesView` uses today); each remaining screen passes the FR1 grep check and has at most one primary button.

## Constraints

- Original requirements and constraints in parent and archived epics.

## Done when

- Historical story outcomes recorded; no new execution implied.

## References

- parent — _bmad-output/initiative-time-tracker/initiative-time-tracker.md
- source — _bmad-output/initiative-time-tracker/archive-v6/epics.md

## Notes

- Retrospective: epic-categories-entry-editing-settings-and-errors-retrospective.md
