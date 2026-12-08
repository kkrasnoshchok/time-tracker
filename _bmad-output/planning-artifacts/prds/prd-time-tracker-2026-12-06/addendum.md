# Addendum: Time Tracker v2 PRD

Depth that does not belong in the PRD body. Inputs for `bmad-ux` and `bmad-architecture`.

## Why the reminder's Stop ends at the first unanswered reminder (FR-15)

Options considered for the end time when Stop is tapped on a notification:
- **Now.** Simple, but the notification exists for the away user; tapping it on return records the whole absence.
- **Last Confirmation.** Never overstates, but understates by up to one interval when the user was working and taps Stop right at the prompt.
- **First unanswered Reminder time (chosen).** Bounded error of at most one interval either way, one consistent rule, testable with an injected clock. The end is editable in the Journal.
Stops from the hotkey, palette, popover and Journal always end at "now": the user is present.

## Why Overlong entries are excluded from statistics (FR-5)

Reuse of the existing `LongEntry` rule (8h, already in Core) keeps one definition of "probably a forgotten timer". Excluding with a visible count was preferred over silent exclusion (hides data) and over inclusion (one 13h entry skews a weekday average by more than an hour on a 4-week period). A real 8h+ block would be wrongly excluded; the visible count lets the author spot it.

## Statistics definitions for architecture

- Granularity: Days are local calendar days from the injected calendar and time zone; split Entries at local midnight.
- Weeks start on the locale's first weekday; Weekend is Saturday and Sunday.
- Averages: sum of Recorded time over completed Days of that kind in the period divided by the count of those Days (zero-Days included).
- Weekday-by-hour map cell: Recorded time in that hour slot divided by the number of occurrences of that weekday in the period.
- Previous period: the equal-length range ending the Day before the Statistics period starts.

## Reminder mechanics for architecture

- Notification actions: Continue (no UI), Stop (no UI). Permission requested when the user first enables the Reminder, not at launch.
- Derived state: `lastConfirmation = max(start, last Continue)`; next fire = `lastConfirmation + interval`. Persist `lastConfirmation` so a relaunch does not lose the cycle.
- Open question to resolve there: sleep and wake behavior (PRD §8.2).

## Design-direction notes for UX

- Tone brightness: author wants "more expressive color" without gradients; recommend a per-theme set with equal lightness, chroma raised noticeably above v1's muted set, reviewed against both canvases and the accent.
- Menu bar warning glyph: small, neutral by default; if color is used, it comes from the accent/warning tokens, not a new hue.
- References: Things 3 for refinement; CleanMyMac for mood only. The author supplies 2-3 links to the UX step.
- Statistics layout (tabs, scroll, or separate pages) is a navigation decision, taken once for all pages.

## Carried v1 items resolved by v2 requirements

Fixed-light Palette card and caret/selection/divider in dark mode (FR-16); `Color(hex:)` gray fallback (FR-16); native pickers and double scroll (FR-18, FR-19); `PaletteViewModel.categoryColors` bright hexes (FR-17); `PaletteView` split and `mutingTags` helper (restyle work, architecture to schedule).
