---
title: Time Tracker v2
status: final
created: 2026-12-06
updated: 2026-12-06
inputs:
  - _bmad-output/planning-artifacts/briefs/brief-time-tracker-2026-12-03/brief.md
  - _bmad-output/planning-artifacts/briefs/brief-time-tracker-2026-12-03/addendum.md
  - docs/v2-backlog.md
  - docs/application-design.md
---

# PRD: Time Tracker v2

## 0. Document Purpose

This PRD defines v2 of a personal macOS time tracker for one user, the author. It turns the v2 brief into numbered requirements and closes the brief's `[OPEN]` questions (statistics periods and structure, reminder behavior, menu bar warning icon, category tone brightness). Each closed question is tagged `[ASSUMPTION]` and listed in §9 for the author to confirm. v1 (epics 1-5) is done; v2 epics start at 6. The two bugs A1 (popover height) and A2 (hotkey reassignment) are out of this PRD; they live in `_bmad-output/specs/spec-v2-popover-and-hotkey-bugs/SPEC.md`. The design direction is stated here as requirements only; how screens look and move is decided in `bmad-ux`, and how it is built in `bmad-architecture`. Rationale for decisions is in `addendum.md`.

## 1. Vision

Time Tracker records focused work with almost no friction: a global hotkey, a one-line palette, a menu bar timer. v1 made recording work. After a month of daily use the gaps are on the other side of recording: the author cannot see where the time went, cannot export just the slice they need, and does not enjoy opening the app.

v2 closes those gaps. Statistics answer four questions without leaving the app. Export becomes a choice of fields, period, categories and format, with a copy-to-clipboard path for pasting into a chat with a model. A stop command and an opt-in reminder catch forgotten timers. A new design direction (light and dark themes, an accent color, brighter category tones, custom components, a real layout grid, new navigation) makes the app something the author wants to open. It stays a tool for one user; onboarding, localization and release polish are v3.

## 2. Target User

### 2.1 Jobs To Be Done

- When I finish the week, I want to see in one place where my time went, so I can change habits without exporting and analyzing elsewhere.
- When I want a model's view of my week, I want to export exactly last week's entries with the fields I need and paste them straight into a chat, so I do no manual trimming.
- When I forget a running timer, I want to be asked or to stop it with one keystroke, so I do not repair 13-hour entries by hand.
- When I open the app dozens of times a day, I want it to look and feel good in light and dark, so using it is a small pleasure.

### 2.2 Non-Users (v2)

Anyone but the author. No accounts, sharing, teams, or release to other people (v3).

### 2.3 Key User Journeys

- **UJ-1. Vadym reviews the week and hands it to a model.**
  - **Persona + context:** Vadym, a developer who records focused work all day, closes his week on Friday evening.
  - **Entry state:** app running, a week of entries, both themes already set to follow the system.
  - **Path:** opens Statistics (period defaults to 4 weeks), sees that weekends average far below weekdays and that Tuesday afternoons are consistently empty, switches to 7 days to see categories per day, then opens Export, picks "last week" (already remembered from last time), confirms fields incl. `notes`, picks Markdown and copies to the clipboard.
  - **Climax:** pastes into the chat; no edit needed.
  - **Resolution:** the selection is remembered for next Friday.
  - **Edge case:** one entry in the period is flagged «долго»; Statistics shows it as "not counted" instead of letting it skew the averages, and Export still includes it so he can correct it first.

- **UJ-2. Vadym leaves for a meeting and forgets the timer.**
  - **Persona + context:** same user, reminder enabled with a 2-hour interval.
  - **Entry state:** timer running on "Dev", started 10:00; he leaves at 10:40 without stopping it.
  - **Path:** at 12:00 a system notification asks if he is still on "Dev". He is away. At 14:00 a second notification fires. He returns at 14:30 and taps Stop on the notification.
  - **Climax:** the entry ends at 12:00 (when the first unanswered reminder fired), not 14:30.
  - **Resolution:** the Journal shows a 2h entry; no «долго», no manual fix.
  - **Edge case:** he is at his desk when the reminder fires and taps Continue; the next reminder comes two hours after that tap.

## 3. Glossary

*Terms are used exactly as written throughout.*

- **Entry** — one recorded interval with a start, an optional end, one Category, optional title, notes and tags.
- **Running entry** — an Entry with no end. At most one exists.
- **Category** — a named, colored group an Entry belongs to. Colors render as a **Tone**.
- **Tone** — one of the eight display colors a Category can show. Stored `colorHex` is never rewritten; the Tone is chosen at render time.
- **Recorded time** — the summed duration of Entries. "Focus" means Recorded time; there is no separate focus flag.
- **Day** — a local calendar day. An Entry crossing midnight counts toward each Day for its part.
- **Weekend** — Saturday and Sunday. Every other Day is a **Weekday**.
- **Overlong** — an Entry (running or finished) whose duration is 8 hours or more, shown with the note «долго». Rule `LongEntry` already exists in Core.
- **Statistics period** — the date range Statistics describes.
- **Previous period** — the range of the same length immediately before the Statistics period.
- **Reminder** — the opt-in system notification asking whether the user is still on the Running entry.
- **Reminder interval** — time between the last confirmation and the next Reminder.
- **Confirmation** — the start of the Running entry or the user's last "Continue" on a Reminder.
- **Export selection** — fields, period, categories and format chosen for one export.

## 4. Features

### 4.1 Statistics

**Description:** A Statistics page shows Recorded time without leaving the app, answering four questions on one scrollable page of four sections. Realizes UJ-1. Whether sections are tabs, a scroll, or separate pages is decided in UX alongside navigation.

The Statistics period is chosen from: last 7 days, last 4 weeks (default), last 12 weeks, or a custom range. `[ASSUMPTION]` Averages and trends use completed Days only; the current Day appears in charts but is left out of averages, because a half-finished Day would read as a low Day. Progress is shown as a trend plus a comparison with the Previous period; there is no target or goal setting. `[ASSUMPTION]`

Overlong Entries are excluded from every statistic and counted in a visible note ("N entries not counted: «долго»") that links to them in the Journal. `[ASSUMPTION]` A forgotten timer is almost always a mistake the author fixes by hand, and a single 13-hour entry would dominate an average. Empty hours cannot distinguish "not focused" from "forgot to start"; this is accepted and not modeled.

**Functional Requirements:**

#### FR-1: Weekday vs weekend average

The user can see the average Recorded time per Weekday and per Weekend Day in the Statistics period. Realizes UJ-1.

**Consequences (testable):**
- Days with no Entries inside the period count as zero toward the average.
- The current Day and future Days are excluded from averages.
- If the period holds no completed Weekend Day (or Weekday), that average shows "no data", not zero.

#### FR-2: Category time per day and per week

The user can see Recorded time per Category per Day, and per week for periods longer than 4 weeks. Realizes UJ-1.

**Consequences (testable):**
- An Entry crossing local midnight contributes its time to each Day it touches, split at midnight.
- The sum across Categories equals the day total shown in the Journal for the same Day (excluding Overlong Entries).
- Weeks start on the system locale's first weekday.
- A DST day sums actual elapsed time (23 or 25 hours), not wall-clock hours.

#### FR-3: Least recorded periods

The user can see the Days with least Recorded time and, as a weekday-by-hour map, the hours of the week that are consistently empty. Realizes UJ-1.

**Consequences (testable):**
- The list shows the 5 lowest completed Days in the period, each with its total.
- The map covers 7 weekdays by 24 hours, each cell showing average Recorded time per occurrence in the period.
- Cell and Day values equal those from FR-2 for the same data.

#### FR-4: Progress over time

The user can see the trend of Recorded time (daily total for periods up to 4 weeks, weekly total beyond) and the change against the Previous period. Realizes UJ-1.

**Consequences (testable):**
- The comparison shows the absolute and percentage difference of total Recorded time between the Statistics period and the Previous period, over completed Days only.
- With no data in the Previous period the comparison reads "no data", not +∞%.
- No target, goal or streak is stored or shown.

#### FR-5: Overlong entries are not counted

Statistics excludes Overlong Entries and says how many were excluded. Realizes UJ-1.

**Consequences (testable):**
- An Entry of 7h59m is counted; 8h00m is not (same boundary as the Journal's «долго»).
- A Running entry past 8 hours is excluded; before 8 hours it counts up to "now" from `TimeProvider`.
- The note shows the excluded count and leads to those Entries in the Journal.

**Feature-specific NFRs:**
- All aggregation lives in `Packages/TimeTrackerCore` as pure, tested logic; the view only draws results. "Now" and the local calendar/time zone are injected.
- Statistics loads in under 300 ms for two years of data (about 7,000 Entries). `[ASSUMPTION]` Order of magnitude, not a contract.
- Charts expose a text alternative (values) and respect Reduce Motion.

### 4.2 Granular export

**Description:** The user chooses what to export instead of getting everything. Realizes UJ-1. The result is saved as a file or copied to the clipboard, because the author's use is pasting it into a chat with a model. The last Export selection is remembered, so "last week as always" takes two clicks. The SQLite export option is removed.

**Functional Requirements:**

#### FR-6: Choose fields

The user can include or exclude each field: `start`, `end`, `duration`, `category`, `tags`, `title`, `notes`.

**Consequences (testable):**
- All fields default to included except `tags`. `[ASSUMPTION]` (`notes` needed, `tags` rarely used.)
- At least one field must stay selected; the export action is disabled otherwise.
- Field order in the output is fixed, in the order listed.

#### FR-7: Choose period with quick picks

The user can choose today, this week, last week, this month, last month, or a custom range.

**Consequences (testable):**
- An Entry belongs to a period by its start Day (local time); Entries are not cut at the period edge.
- "This week" and "last week" start on the system locale's first weekday.
- The Running entry is never exported. `[ASSUMPTION]` It has no end, so analysis of it would mislead.
- An empty selection shows "nothing to export" and produces no output.

#### FR-8: Choose categories

The user can include any subset of Categories; the default is all.

**Consequences (testable):**
- With no Category selected the export action is disabled.
- A Category with no Entries in the period is still selectable and yields no rows.

#### FR-9: Choose format and destination

The user can export as Markdown, plain text or CSV, and either save a file or copy to the clipboard.

**Consequences (testable):**
- CSV keeps the v1 column names and escaping rules (commas, quotes, line breaks, empty notes) and writes `duration` as `duration_seconds`.
- Markdown writes one table row per Entry; plain text writes one line per Entry; both write duration as `H:MM`. `[ASSUMPTION]`
- Copy to clipboard places exactly the text a saved file would contain.
- SQLite is not offered anywhere in the UI.

#### FR-10: Remember the last selection

The app remembers the last Export selection across launches and applies it next time.

**Consequences (testable):**
- Quick picks are stored as the pick (e.g. "last week"), not as dates, so "last week" stays relative.
- A remembered Category that has since been deleted is dropped silently; if none remain, all Categories are selected.
- Choosing a quick pick and pressing export again is possible in two clicks.

#### FR-10a: Global export hotkey

The user can run an export from any app with a configurable global hotkey, set in Settings next to the other hotkeys. Realizes UJ-1.

**Consequences (testable):**
- The hotkey runs the remembered Export selection (FR-10) with its remembered destination and format, with no window opened. `[ASSUMPTION]` The common case is "last week, as always, to the clipboard".
- A brief non-modal confirmation states the result ("Copied: 23 entries" or the saved file name); an empty result says "nothing to export" and writes nothing.
- If no selection was ever made, the hotkey opens the Export page instead.
- Default shortcut ⌃⌥E; conflicts are rejected by the same rule as the other hotkeys. `[ASSUMPTION]`
- Settings shows the recorder for it, with Reset and clear like the others.

**Feature-specific NFRs:**
- Selection and formatting logic live in Core and are tested without UI. Time comes through `TimeProvider`.

### 4.3 Stop-timer command

**Description:** One keystroke stops a forgotten or finished timer from anywhere. Realizes UJ-2 (edge variant). The palette already offers "Остановить" when a Running entry exists (v1); v2 adds a global hotkey and an in-app warning icon.

**Functional Requirements:**

#### FR-11: Global stop hotkey

The user can stop the Running entry from any app with a configurable global hotkey, set in Settings next to the others.

**Consequences (testable):**
- Stopping ends the Entry at "now" from `TimeProvider`.
- With no Running entry the hotkey does nothing and shows no error.
- Default shortcut ⌃⌥S; assigning one already used by another action is rejected using the same rule as the other hotkeys. `[ASSUMPTION]`
- Stopping from the palette, popover, Journal and hotkey all go through one Core operation.

#### FR-12: Overlong warning icon in the menu bar

The menu bar item shows a small warning glyph when the Running entry is Overlong.

**Consequences (testable):**
- The glyph appears at exactly 8h00m of Running entry duration and disappears on stop.
- It is independent of the Reminder setting. `[ASSUMPTION]` Reminders may be off or ignored; the fixed 8-hour state needs a deterministic signal.
- The glyph carries an accessible label naming the condition.

### 4.4 "Still working on this?" reminder

**Description:** While an Entry runs, a system notification asks whether the user is still on the task. It is opt-in, off by default, and reverses the v1 ban on notifications. Realizes UJ-2.

The Reminder fires one Reminder interval after the last Confirmation and repeats every interval after that, until the user answers or the Running entry stops. `[ASSUMPTION]` Repeating beats a single prompt: the case it exists for is an away user who misses the first one. The notification offers **Continue** and **Stop**.

**Functional Requirements:**

#### FR-13: Configure the reminder

The user can enable the Reminder and choose its interval in Settings.

**Consequences (testable):**
- Off by default; interval choices are 1, 2, 3 and 4 hours, default 2 hours. `[ASSUMPTION]`
- Changing the interval while an Entry runs applies from the next Confirmation.
- If system notification permission is denied, Settings says so and the Reminder cannot be enabled; the app never nags to grant it.

#### FR-14: Reminder cycle

While a Running entry exists and the Reminder is enabled, the app schedules a Reminder one interval after the last Confirmation.

**Consequences (testable):**
- **Continue** records a new Confirmation at "now" and restarts the interval; the Entry is unchanged.
- An unanswered Reminder repeats every interval.
- Stopping the Entry by any means cancels pending Reminders; starting a new Entry restarts the cycle from its start.
- Disabling the Reminder cancels pending ones.

#### FR-15: Stop from the notification

The user can stop the Running entry from the notification itself.

**Consequences (testable):**
- The Entry's end is set to the time the first unanswered Reminder fired (last Confirmation + interval), not to "now". `[ASSUMPTION]` Because the notification exists for the away user, ending at "now" would record the time they were gone. Stopping by hotkey, palette, popover or Journal ends at "now" as in FR-11.
- If the user stops from a Reminder after answering Continue earlier, the same rule applies from that Confirmation.
- The end can still be corrected in the Journal.

**Feature-specific NFRs:**
- The fixed 8-hour «долго» note remains as in v1 and is unaffected by the Reminder.

### 4.5 Design system v2

**Description:** v2 replaces the v1 design direction. The author wants a premium, simple, delightful feel; anchors are Things 3 (refinement) and CleanMyMac (mood only). This section states outcomes the UX step must achieve and verify; it does not choose visuals. Realizes UJ-1 (look) and the Vision.

Reversed from v1: light-only theme; "nothing loud" and no chroma outside category Tones; motion limited to functional; native pickers. Kept: no "AI feel" (no glow, sparkle, chatty microcopy, no gradients), semantic tokens, keyboard-first palette, the token guard script.

**Functional Requirements:**

#### FR-16: Complete light and dark themes

The app follows the system appearance and no surface, caret, selection or divider remains in a fixed light color.

**Consequences (testable):**
- Every `App/` color comes from semantic tokens that define both themes; the token guard (`scripts/check-tokens.sh`) is updated for dark-theme tokens and passes, with its tests (`scripts/test-check-tokens.sh`) extended first.
- The Palette card, Entry detail, sheets and Settings render correctly in both themes (author's manual pass at epic end).
- `Color(hex:)` no longer falls back to system gray on a malformed hex, and has a test.

#### FR-17: Accent color and brighter category Tones

The app has an accent color, and the eight category Tones become brighter than in v1. `[ASSUMPTION]`

**Consequences (testable):**
- Each Tone is defined per theme with equal perceived lightness within a theme; a Tone dot and a tinted category token meet the contrast floor on both canvas surfaces.
- The accent hue is distinguishable from every Tone.
- Brighter means more chroma than v1, not neon, no gradients or glow; exact values are set in UX.
- Stored `colorHex` is never rewritten; the render-time mapping remains in `App/`.
- A Category created from the Palette takes the first Tone not used by another Category, cycling after eight (replacing `PaletteViewModel.categoryColors` bright hexes).

#### FR-18: Custom components

Date/time selection, category selection and the search field use custom components, not native pickers.

**Consequences (testable):**
- Each is fully keyboard operable and has VoiceOver names.
- The search field has caret, selection, placeholder and clear control in both themes.
- Each component has a preview showing its states in both themes.

#### FR-19: Layout grid and entry cards

The whole app and the Entry cards sit on one layout grid.

**Consequences (testable):**
- Spacing and alignment come from tokens; `App/` holds no ad-hoc sizes (token guard).
- Entry detail and the add-entry sheet fit the default window height with no double scroll.
- Journal rows and day headers align to the same column grid.

#### FR-20: Navigation and pages

The user can reach Journal, Categories, Statistics, Export and Settings through a navigation scheme decided in UX that replaces the Entries / Categories tabs.

**Consequences (testable):**
- Every page has a keyboard path; the Palette hotkey and Journal hotkey keep working.
- The UX step documents the information architecture before any page is built.

#### FR-21: Polished motion and responsiveness

Animation and input response are polished and consistent.

**Consequences (testable):**
- Allowed motion (including spring) and its limits are defined in the UX step.
- Reduce Motion replaces motion with fades or none.
- Typing in the Palette and search never drops a visible frame in a normal session (author check).

#### FR-22: Brand

The app gets a name and an icon. `[ASSUMPTION]` Last in the order and the first item moved to v3 if scope runs over.

**Consequences (testable):**
- If delivered: icon in the Dock and About, name in the menu bar and window title. If moved: it is recorded in the v3 backlog, not dropped silently.

## 5. Non-Goals (Explicit)

- No onboarding, localization, release preparation or VoiceOver pass (v3; the VoiceOver pass happens before the v3 release).
- No CloudKit sync, automatic app tracking or multi-user support.
- No "focus" flag on Categories and no work/other split in data; Recorded time is all time.
- No statistics targets, goals, streaks or badges.
- No SQLite export option.
- No gradients, glow, sparkle or chatty microcopy ("no AI feel").
- No "stop now" button in Entry detail (not selected).
- No fix for bugs A1 and A2 here; they are handled in their own spec.
- Tone mapping does not move to Core.

## 6. MVP Scope

### 6.1 In Scope

- Statistics (FR-1 to FR-5), granular export (FR-6 to FR-10), export hotkey (FR-10a), stop hotkey and menu bar icon (FR-11, FR-12), reminder (FR-13 to FR-15).
- Design system v2: themes, accent and Tones, custom components, grid, navigation, motion, brand (FR-16 to FR-22).
- Order of work `[ASSUMPTION]`: design system v2 (direction, tokens, both themes, components) → existing screens moved onto it with the grid → Statistics and Export built directly in the new style → brand. The stop command and reminder do not depend on the design and can run in parallel.

### 6.2 Out of Scope for v2

- Everything in §5, plus the VoiceOver pass and the checks owed to v1, which go into the author's single manual pass at the end of the v2 epic (per project rule).

## 7. Success Metrics

Success is the author's own use, not numbers:

- **SM-1**: The four questions in §4.1 are answered in the app without exporting. Validates FR-1 to FR-4.
- **SM-2**: A weekly export takes no manual trimming and no more than two clicks to repeat. Validates FR-6 to FR-10.
- **SM-3**: No timer reaches a full day without a stop or a Reminder; with the Reminder on, no entry ends up Overlong because of an unanswered notification. Validates FR-11 to FR-15.
- **SM-4**: A manual pass in both themes finds no element out of theme (once, at epic end). Validates FR-16 to FR-19.
- **SM-5**: The author finds the app pleasant to open and use (taste check, not a metric). Validates FR-16 to FR-22.

**Counter-metrics (do not optimize)**
- **SM-C1**: Total Recorded time. Statistics must inform, not push the author to record more hours; no streaks or targets. Counterbalances SM-1.
- **SM-C2**: Reminder frequency. Fewer prompts is not better if timers get forgotten, and more is not better if they nag; the interval stays the author's choice. Counterbalances SM-3.

## 8. Open Questions

1. Exact accent color and Tone values, motion limits and navigation structure: decided in `bmad-ux`.
2. Reminder behavior while the Mac sleeps (does elapsed sleep time count toward the interval; is a Reminder delivered on wake): decided in `bmad-architecture` and must be tested with an injected clock.
3. Where settings (reminder, last Export selection) are stored (SwiftData vs `UserDefaults`): `bmad-architecture`.
4. Whether the SQLite exporter code in Core is deleted or kept unused: `bmad-architecture` (the UI removes it either way).

## 9. Assumptions Index

- §4.1: periods 7 days / 4 weeks (default) / 12 weeks / custom; averages over completed Days only; progress is trend plus comparison with the Previous period, no target.
- §4.1 FR-5: Overlong Entries are excluded from statistics with a visible count.
- §4.1 NFR: Statistics under 300 ms for about 7,000 Entries.
- §4.2 FR-6: all fields included by default except `tags`.
- §4.2 FR-7: the Running entry is not exported; an Entry belongs to a period by its start Day.
- §4.2 FR-9: Markdown and text show duration as `H:MM`; CSV keeps `duration_seconds`.
- §4.2 FR-10a: the export hotkey runs the remembered selection immediately; default ⌃⌥E.
- §4.3 FR-11: default stop shortcut ⌃⌥S.
- §4.3 FR-12: the warning icon is kept and independent of the Reminder.
- §4.4: the Reminder repeats every interval; off by default; intervals 1/2/3/4 h, default 2 h.
- §4.4 FR-15: Stop from a notification ends the Entry at the first unanswered Reminder's time.
- §4.5 FR-17: Tones get brighter (more chroma, equal lightness per theme, distinct from the accent).
- §4.5 FR-22 and §6.1: brand is last in the order and first to move to v3.
