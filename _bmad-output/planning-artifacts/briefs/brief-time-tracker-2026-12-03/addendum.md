# Addendum: Time Tracker v2 brief

Material for downstream steps (PRD, UX, architecture) that does not belong in the brief.

## v1 design rules that v2 reverses (for bmad-ux)

Source: `ux-time-tracker-2026-11-01/DESIGN.md` and `EXPERIENCE.md`.

| v1 rule | v2 status |
|---|---|
| Light theme only | Reversed: light and dark, complete |
| "Nothing loud"; no chroma outside the eight category tones; no blue/green/red accent | Reversed: an accent color is expected; tone brightness open |
| Banned: bounce or spring animation; motion only functional | Reversed: polished animation is a goal; limits to be set in UX |
| Native `Picker`/`DatePicker` kept on purpose | Reversed: custom date/time, category select, search input |
| Menu bar item is plain text, no icon or color | Reversed for the overlong warning icon |
| "Notifications that nag" banned | Narrowed: one configurable, opt-in reminder |
| Journal tabs «Записи» / «Категории» | Under redesign with the whole navigation |
| No gradients, no glow, no AI feel | **Kept** (author: important) |
| Semantic tokens, token guard script (`scripts/check-tokens.sh`) | Kept; the guard's patterns must be updated for dark-theme tokens |

## Open items carried from v1 that v2 touches

- Entry detail and add sheet are taller than the default window (double scroll): solved by the layout work.
- Fixed-light Palette card; caret, selection and divider in system dark mode: solved by the full dark theme.
- `Color(hex:)` falls back to system `.gray` on a malformed hex and has no test (epic-5 retro D8): fix while tokens are rebuilt.
- `PaletteView` is 266 lines with `mutingTags` inside (epic-2 A5): split when the palette is restyled.
- VoiceOver pass (epic-4 C3, epic-5 D3): postponed by the author to before the v3 release.
- Checks owed to earlier epics stay with the author's one manual pass at the end of the v2 epic.

## Considered and set aside

- **Focus flag on categories** (to separate focused from other time): not needed; the author records only focused intervals.
- **SQLite export:** dropped as an option; the author's use is CSV or text pasted into a chat.
- **CloudKit sync, automatic app tracking:** not now.
- **Moving the tone mapping to Core:** stays in `App/` because it is presentation and depends on the theme.
- **Brand (name, icon):** kept in v2 as the last item in the order; first to move to v3.

## Facts for the PRD

- The author's four statistics questions: average recorded time on weekdays vs weekends; time per category per day and per week; periods with the least recorded time; progress over time.
- "Focus" equals all recorded time. An empty hour is ambiguous (not focused or forgot to start the timer); accepted.
- Export today: always the full data set, then trimmed by hand and pasted into a chat with a model for weekly analysis. Wanted: choose fields, period, categories; quick picks (today, this week, last week); remember the last selection; save file or copy to clipboard in md, txt or CSV. `notes` are needed; `tags` are rarely used.
- The author wants to choose the design-system reference themselves. Taste anchors: Things 3 (refinement) and CleanMyMac/MacPaw (mood); "polished in meaning and design, simple, no excess, a smile on use".
- Statistics logic and export selection logic belong in `Packages/TimeTrackerCore` (project rule); "now" only through `TimeProvider`.

## Process notes

- Bugs A1 and A2 are in `_bmad-output/specs/spec-v2-popover-and-hotkey-bugs/SPEC.md`, handled in a separate session. If the popover fix needs a design decision (height), it comes back through the design step.
- Epic numbering for v2 starts at 6.
