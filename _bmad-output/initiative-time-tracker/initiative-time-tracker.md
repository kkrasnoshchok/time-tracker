---
type: initiative
title: Time Tracker v1 design system
status: done
sources:
  - _bmad-output/initiative-time-tracker/spec-design-system/spec-design-system.md
companions:
  - _bmad-output/initiative-time-tracker/ux-time-tracker-2026-11-01/DESIGN.md
  - _bmad-output/initiative-time-tracker/ux-time-tracker-2026-11-01/EXPERIENCE.md
---

# Time Tracker v1 design system

## Description

Historical v1 design-system rollout, migrated from BMAD v6. Not the planned v2.

## Outcome

The application uses a shared design system while preserving stored time-tracking data.

## Requirements

- R1 (FR1): App code draws every surface from a shared semantic token layer (colors, type, spacing, radii, hairline ring) and a small set of base components: primary and ghost button, card, input field, badge, category dot, category token. Token values equal `DESIGN.md` frontmatter. Outside the token layer, `App/` has no hex literals, no system accent/`.red`/`.blue` colors and no ad-hoc font sizes (checked by grep). A preview or screenshot shows each component in its states.
- R2 (FR2): Any stored category `colorHex` is displayed as one of the eight category tones, with no change to stored data. Unit tests (seen failing first) cover `category-color-mapping.md`: all eight Core default hexes map to their distinct tones, an arbitrary hex maps to the nearest tone, an invalid hex maps to taupe. Existing categories show only tone colors after launch with no data written.
- R3 (FR3): The user picks a category's color from the eight tones in the Categories tab; free color input is gone. `ColorPicker` and `randomColor()` no longer exist in `CategoriesView`. A row offers eight swatches and selecting one saves that tone. A category added there takes the first unused tone, cycling after eight. Verified by tests of the choice rule and by running the app.
- R4 (FR4): The Palette panel follows `DESIGN.md` and the Palette rows of `EXPERIENCE.md`. Screenshot matches the Palette panel spec (opaque white panel, radius 20, 60px field, tinted category token, 40px suggestion rows, three type levels 20/15/12, no icons in rows); Esc/Enter/focus-loss behavior and typed-line grammar unchanged.
- R5 (FR5): The Journal shows days, rows and totals in the design language. Screenshot matches `journal-row` (44px, dot + gray category name, tabular duration) and day header with `day-total` and «в фокусе»; the running entry sits on `surface-inset` with `body-emphasis` duration. List width stays stable on selection.
- R6 (FR6): The menu bar item and popover show the running category and elapsed time in the design language. Item shows category and elapsed time as plain text, no color or animation; popover shows «Таймер не запущен» with the Palette hotkey hint when idle; no extra translucent background.
- R7 (FR7): Entry detail, add-entry sheet, Categories chrome, Settings and error messages use the same tokens and components. Errors render as one `text-primary` line on a `surface-inset` strip with a line icon (no `.red`, which `CategoriesView` uses today); each remaining screen passes the FR1 grep check and has at most one primary button.
- R8 (FR8): An entry that lasted 8 hours or more carries the note «долго». Tests with an injected clock (seen failing first): 7h59m shows no note, 8h00m shows «долго», for both running and finished entries. The note is a gray `caption` beside the duration in the Journal row and the popover, disappears once an edit brings the duration under 8h, and uses no color, alarm or notification.

## Constraints

- C1: Preserve stored category colors and v1 time tracking data.
- C2: Original v1 design constraints and explicit non-goals remain in the source SPEC.

## Done when

- Historical v6 epic outcomes and verification are preserved; done does not imply fresh verification.

## Boundaries

- v1 design-system scope; v2 is separate discovery.

## References

- spec — _bmad-output/initiative-time-tracker/spec-design-system/spec-design-system.md
- archive — _bmad-output/initiative-time-tracker/archive-v6/epics.md

## Notes

- Action item (epic 2, Vadym, open): A1: Story 2.4: attach screenshots or per-item results for the Palette checks, or amend AC1 to say author-reported — _bmad-output/initiative-time-tracker/tickets/epic-palette-in-the-new-style/epic-palette-in-the-new-style-retrospective.md
- Action item (epic 2, Vadym, open): A5: Move mutingTags to a pure helper and split rows and prompts out of PaletteView before Epic 3/4 reuse it — _bmad-output/initiative-time-tracker/tickets/epic-palette-in-the-new-style/epic-palette-in-the-new-style-retrospective.md
- Action item (epic 2, Vadym, in-progress): A6: Run manual checks for text-field and key-handling stories before the code review — _bmad-output/initiative-time-tracker/tickets/epic-palette-in-the-new-style/epic-palette-in-the-new-style-retrospective.md
- Action item (epic 2, Vadym, open): A7: Run explain-change over 83a143b..f648064 for the owed Swift-concept explanations — _bmad-output/initiative-time-tracker/tickets/epic-palette-in-the-new-style/epic-palette-in-the-new-style-retrospective.md
- Action item (epic 3, Vadym, open): B1: Reconcile specs with the as-built Journal (epics.md Story 3.4 AC2/AC3/AC4, Core non-goal wording, epic-3-context line 24, frozen block of spec 3-4) — _bmad-output/initiative-time-tracker/tickets/epic-journal-in-the-new-style-and-the-dolgo-note/epic-journal-in-the-new-style-and-the-dolgo-note-retrospective.md
- Action item (epic 3, Vadym, open): B3: Record author-reported manual checks of 3-1, 3-3, 3-4 in deferred-work.md and run the VoiceOver row-selection check — _bmad-output/initiative-time-tracker/tickets/epic-journal-in-the-new-style-and-the-dolgo-note/epic-journal-in-the-new-style-and-the-dolgo-note-retrospective.md
- Action item (epic 3, Vadym, in-progress): B6: For stories that depend on native control look or keys, write the assumption as unverified and try it in the running app before review — _bmad-output/initiative-time-tracker/tickets/epic-journal-in-the-new-style-and-the-dolgo-note/epic-journal-in-the-new-style-and-the-dolgo-note-retrospective.md
- Action item (epic 3, Vadym, open): B7: Run explain-change over f648064..51b245b and 83a143b..f648064 for the owed Swift-concept explanations — _bmad-output/initiative-time-tracker/tickets/epic-journal-in-the-new-style-and-the-dolgo-note/epic-journal-in-the-new-style-and-the-dolgo-note-retrospective.md
- Action item (epic 4, Vadym, open): C1: Record author-reported result per manual AC item of Story 4.2 in deferred-work.md — _bmad-output/initiative-time-tracker/tickets/epic-menu-bar-and-popover-in-the-new-style/epic-menu-bar-and-popover-in-the-new-style-retrospective.md
- Action item (epic 4, Vadym, open): C3: Pre-release gate: VoiceOver pass on the menu bar item and popover долго reading — _bmad-output/initiative-time-tracker/tickets/epic-menu-bar-and-popover-in-the-new-style/epic-menu-bar-and-popover-in-the-new-style-retrospective.md
- Action item (epic 4, Vadym, open): C6: Run explain-change over 0f302d4^..HEAD for owed Swift concepts of epic 4 — _bmad-output/initiative-time-tracker/tickets/epic-menu-bar-and-popover-in-the-new-style/epic-menu-bar-and-popover-in-the-new-style-retrospective.md
- Action item (epic 5, Vadym, in-progress): D3: Close 5-3 B6 list, Settings export section and VoiceOver pass (recorder label, ErrorStrip, menu bar, popover); also closes epic 4 C3 — _bmad-output/initiative-time-tracker/tickets/epic-categories-entry-editing-settings-and-errors/epic-categories-entry-editing-settings-and-errors-retrospective.md
- Action item (epic 5, Vadym, open): D8: Color(hex:) token fallback or assertionFailure plus test — _bmad-output/initiative-time-tracker/tickets/epic-categories-entry-editing-settings-and-errors/epic-categories-entry-editing-settings-and-errors-retrospective.md
- Action item (epic 5, Vadym, open): D9: Follow-ups: tone mapping and long rule into Core, first-unused tone for Palette categories, design session for native Picker/DatePicker and double scroll — _bmad-output/initiative-time-tracker/tickets/epic-categories-entry-editing-settings-and-errors/epic-categories-entry-editing-settings-and-errors-retrospective.md
