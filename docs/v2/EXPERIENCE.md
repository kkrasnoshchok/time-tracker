---
name: Time Tracker v2 — Experience spine
status: draft (Sally, headless, 2026-12-16; author sign-off: PENDING (Vadim))
updated: 2026-12-21
sources:
  - _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md
  - _bmad-output/initiative-time-tracker-v2/tickets/epic-contracts-and-mockups/epic-contracts-and-mockups.md
  - docs/v2/DESIGN.md
companions:
  - docs/v2/mockups/index.html
---

# Time Tracker v2 — Experience spine

Behavior contract for the v2 UI. Visual identity, tokens and component anatomy live in [DESIGN.md](DESIGN.md); this file says what happens when the user acts. Where they disagree, this file wins for behavior and DESIGN.md wins for visuals. Screens: [mockups/index.html](mockups/index.html) (frame ids such as P2, M1, J1 refer to it). Rules marked **[PROPOSAL OQ-n]** are Sally's calls that the author has not confirmed yet.

## Foundation

- One person, one Mac, keyboard first. Every primary action has a visible `kbd` hint and a full keyboard path.
- Four surfaces: palette (`NSPanel`, over any app), menu bar item with popover, app window with Journal and Stats (plus Categories and Settings from prototype B).
- A timer runs or it does not (`end == nil`). There is no pause, no resume of the same entry, no goals, no scores, no tags.
- UI copy is English only (INV-15); user titles and notes are never translated or reformatted.
- Nothing leaves the Mac (INV-12). No onboarding tour; empty states teach the next key.

## Information architecture

| Surface | Reached from | Purpose |
|---|---|---|
| Palette | `⌃⌥T` from anywhere; Switch in the popover | Start or switch an entry in one line |
| Menu bar item | always visible | What runs, in minutes |
| Popover | click on the item; `⌃⌥N` from anywhere | Live card with seconds, note, Stop, Switch, resume |
| Journal | `⌃⌥J` from anywhere; `⌘1` in the window; `⌘J` in the popover | Correct the day: entries, gaps, composer |
| Stats | `⌘2` | Review a day, week or month against the full previous one |
| Categories / Settings | `⌘3` / `⌘,` | Edit category appearance and order; configure hotkeys and theme in Settings |

## Voice and tone

| Do | Don't |
|---|---|
| "Started Reading · Add note ⌃⌥N" | "Great job! Your timer is running 🎉" |
| "20m untracked" | "You missed 20 minutes" |
| "−14h 45m vs full Dec 7 – 13" with "so far" | "You are behind last week" |
| "Couldn't save the note. Your text is kept." | "Error 512: persistence failure" |
| Verbs and numbers, sentence case, no exclamation marks | Judgments about the user's time |

## Palette grammar

One line, read left to right. Parsing is shown live in the action row before Return (P2).

```
[category ] title [shift] [// note]
```

| Part | Rule | Example |
|---|---|---|
| Ghost chip | Before typing, the chip shows the default category dashed: the category of the most recent entry. | P1: `Deep work` |
| Known activity | WHEN the title matches an existing activity (name key: trim, collapse spaces, case-fold), the chip turns solid in that activity's category. | `Reading` → Learning (P2) |
| Category first | WHEN the first word(s) match a category followed by a space, or ⇥ accepts a completion, they become the solid chip; the rest is the title. | `Writing Spec draft` |
| Completion | WHEN typed text prefixes a category name, the rest shows in ink-4; ⇥ accepts. Activities complete through the option list (↑↓). | `wri` → `ting` (P3) |
| Unknown first word | **[PROPOSAL OQ-23]** Return keeps the ghost category and the whole text is the title. The second option, one ↓ away, is "New category “Word”" with the next free color slot; the remaining words become the title. | P4 |
| Shift | `-Nm`, `-Nh`, `-NhMm` as the last token before `//` or the end. The entry starts that long before now. | `-15m`, `-1h30m` |
| Note | Everything after the first `//` is the note, kept verbatim (inner `//` included). An empty note after `//` saves no note. | `// ch. 4` |
| `#` | Plain text, part of the title. No tag parsing in v2. | `plan #home` |
| Empty field | Return restarts the selected recent item as a new entry. | P1 |
| Chip edit | First ⌫ at the field start arms the typed chip. Second ⌫ removes the separator and returns the category name to the field. Replacing or clearing the full field removes the typed chip. The dashed default can appear again on an empty line. | P3 |

The palette opens centered horizontally in the upper part of the screen under the pointer. The input stays in place as recents and suggestions lay out.

Starting while another entry runs is a switch: the previous entry's end equals the new start, in one save (AD-10). The start time is fixed when Return is pressed, before any note (R03). The palette closes at once after a successful start (D3); focus returns to the previous app.

## Palette errors

An error never starts anything and never clears the line. The bad token is underlined in danger and the action row explains it (P5).

| Case | Message | Way out |
|---|---|---|
| Shift over 12 h, e.g. `-15h` **[PROPOSAL OQ-24]** | "Shift too long: -15h. Use up to -12h, or log it in the Journal ⌃⌥J." | Edit the shift; long backfill belongs in the composer |
| Start before the previous end (overlaps a finished entry) | "Starts at 13:45, before Team sync ended (14:00). Earliest start: -25m." | `⌥↩` starts at the previous end |
| Start before the start of the running entry | "Starts before Reading started (14:10). Earliest: -14m." | Edit the shift, or `⌥↩` |
| Zero or malformed shift (`-0m`, `-5x`) | Treated as title text; no error | — |
| Save fails | "Couldn't start. Your text is kept." | Return retries (INV-9); the same caller id prevents a double entry |

## Syntax cheat sheet

`⌘/` in the palette replaces the option list with the cheat sheet (P6); `⌘/` or Esc closes it. Content: the grammar rows above in one-line form, plus `↩` start, `⌥↩` start at earliest free time. The footer always shows the short hints (⇥ category, ⌫ edit chip, // note, -20m earlier, ↑↓, ↩ start, ⌘/ syntax).

## Note after start

The running popover puts Stop and Switch on the live card, with the note field directly below. The footer shows today's total and the Journal shortcut. Change global shortcuts in Settings.

Four paths (D3), in order of cost:

1. `//` in the palette line (0 extra actions).
2. The nudge: after every start a nudge shows under the menu bar for 3 s: "Started {title} · Add note ⌃⌥N", or "Started {title} · note saved" when the line had a note (P7). It never takes focus and is not clickable.
3. `⌃⌥N` from any app opens the popover with focus at the end of the note field (M1). The field is always visible while a timer runs, autosaves 380 ms after typing settles and shows "✓ Saved".
4. "+ Add note" on hover over a journal entry without a note; opens the composer with focus in the note.

| Case | Behavior |
|---|---|
| `⌃⌥N` with no running timer | **[PROPOSAL OQ-26]** Opens the idle popover with "Nothing is running, so there is no entry to note. Start a timer first · ⌃⌥T" (M4). No orphan note is kept. |
| Note save fails | The field keeps the text, shows "Couldn't save the note. Your text is kept." and Retry; the next edit retries too (INV-9). |
| Entry stops while the note field has focus | The text saves to the entry that was running; the popover switches to idle after the save. |

## Journal and composer

- Day strip shows seven days of the selected week. Click a date or press ←/→ to change days. Future days are disabled.
- Today appears when Entries shows a past date or a range. Click it or press `T` to return to today's day view. The category filter stays selected.
- Entry rows: click or `↩` on the selected row opens the inline composer in place. ↑↓ move the selection.
- Gap rows: hover or selection shows "+ Log 20m"; `↩` opens the composer prefilled with the gap bounds.
- `N` opens an empty composer at the end of the day (or in the selected gap).
- Composer fields: category chip + title, start, end, note. ⇥/⇧⇥ move between fields; in a time field ↑↓ change ±5 min and ⇧↑↓ ±15 min; presets 15m / 30m / 1h / Whole gap. `⌘↩` saves, Esc cancels and restores the saved entry.
- A running entry can be edited (title, note, start); its end stays empty. Its start cannot move after now or before the previous entry's start.
- Entries that cross local midnight show in both days with each day's share; either half opens one composer bound to the entry.
- While a search or filter is active, gaps are hidden (R07).

## Undo and overlap

- Delete (`⌫` on a selected row, or the row action) never asks. A toast at bottom center says "Deleted “Inbox” 09:00–09:30 · Undo ⌘Z" for 6 s; `⌘Z` restores the entry with its UUID, note and category (J3).
- Undo covers delete and the last composer save. It is per window, one level, and clears when the day changes.
- Overlap: IF a composer time range overlaps another entry, THEN the composer names it ("Overlaps Team sync 11:20–12:00") and offers "Trim to 11:00–11:20", the largest free window inside the typed range (J1, J2). The draft is never lost. An end equal to the next start is not an overlap.
- Save with an unresolved overlap is allowed only for a text-only edit of a historical overlap that already existed (R04); otherwise `⌘↩` is disabled and the warning stays.
- Category in use: archive only. Unused category: delete with the same undo toast.

## Stats

- Day / Week / Month (`D`, `W`, `M`); ←/→ previous or next period; `T` toggles chart and table.
- The comparison is always against the full previous period, with both exact ranges ("−14h 45m vs full Dec 7 – 13") (D2).
- A current period shows the "so far" badge and "Week in progress · day N of 7" (or "Month in progress · day N of 31"); a finished period shows neither (S1, S2).
- Zero base: "No time in full Nov 16 – 22 to compare"; never a percentage (S3).
- Click or `↩` on a day bar or day table row to open that date in Entries with the day strip. A category opens Entries with the same report period and category filter. A one-day period shows the day strip and a week or month keeps the full date range.

## Categories

- The list shows the icon, name, color name, daily trend and total for the current month in the report time zone. Drag rows to reorder them.
- Select a category or click New category to open the editor. The token and menu bar previews update as you edit the name, color or icon. Save or `⌘↩` applies all three fields together. Cancel or Esc discards the draft.
- Archive keeps the category on existing entries and removes it from choices for new entries. Unarchive brings it back. Delete is available for unused categories and can be undone with `⌘Z`.
- **[PROPOSAL]** an extra line "same point last week: 15h 50m (+35m)" under the progress line; drop it if it competes with D2.

## Empty states

| Surface | State | Copy and action |
|---|---|---|
| Palette | First launch, no entries | Ghost chip "Other" (Graphite); placeholder "What are you working on?"; no recent list; footer hints visible |
| Palette | No match in the option list | Only "Start “text” in {ghost category}" and, for an unknown first word, "New category “Word”" |
| Menu bar | Idle | Outline clock glyph only (M5) |
| Popover | Idle | "Start a timer ⌃⌥T" row and the last 3 entries to resume; no note field (M3) **[PROPOSAL OQ-28]** |
| Journal | Day without entries | "Nothing logged on Sunday, Dec 13" · "Log time you forgot with N, or start a timer with ⌃⌥T." (J3) |
| Journal | Search with no result | "No entries match “query” this week." · "Clear ⌘⌫" |
| Stats | Period without time | "No time in this period" · "Open Journal" (S3) |

## Keyboard map

| Scope | Key | Action |
|---|---|---|
| Global | `⌃⌥T` | Open the palette (start or switch) |
| Global | `⌃⌥J` | Open the Journal on today |
| Global | `⌃⌥N` | Open the popover with focus in the note |
| Palette | `↩` / `⌥↩` | Start / start at the earliest free time |
| Palette | `⇥` | Accept the category completion |
| Palette | `⌫` `⌫` at field start | Arm, then clear the chip |
| Palette | `↑` `↓` | Move in the option list |
| Palette | `⌘/` | Cheat sheet |
| Palette | `esc` | Close without change |
| Popover | `⌘.` | Stop **[PROPOSAL OQ-25: with focus in the note, the first `⌘.` leaves the field, the second stops]** |
| Popover | `⌃⌥T` | Switch (opens the palette) |
| Popover | `⌘J` | Open the Journal |
| Popover | `esc` | Close the popover; the timer keeps running |
| Window | `⌘1` `⌘2` `⌘3` `⌘,` | Journal, Stats, Categories, Settings |
| Journal | `←` `→` / `T` | Previous or next day / today |
| Journal | `↑` `↓` / `↩` | Select an entry or gap / open the composer |
| Journal | `N` | New entry in the composer |
| Journal | `⌫` / `⌘Z` | Delete the selected entry / undo |
| Journal | `⌘F` | Search entries |
| Composer | `⇥` `⇧⇥` | Next or previous field |
| Composer | `↑` `↓` / `⇧↑` `⇧↓` | Time ±5 min / ±15 min |
| Composer | `⌘↩` / `esc` | Save / cancel |
| Stats | `D` `W` `M` / `←` `→` / `T` | Period / previous or next / chart or table |

## Hotkey conflict check

Checked 2026-12-16 on the author's Mac (macOS 27, Darwin 27.2), headless, without pressing keys.

| Shortcut | Scope | Method | Result |
|---|---|---|---|
| `⌃⌥N` | Global | `defaults export com.apple.symbolichotkeys`: enabled system shortcuts are only ids 60 and 61 (⌃Space, ⌃⌥Space, input sources); no system default uses `⌃⌥N`. Rectangle Pro (runs at login) stores no custom shortcuts, so its default key map applies; its defaults are believed not to use `⌃⌥N` (from memory of Rectangle's key map, not checked on this Mac). Cursor has no Code Runner extension (its `⌃⌥N`). | No conflict found. Confirm by pressing `⌃⌥N` with Rectangle Pro running, in E03b S2. |
| `⌘.` | App-local (popover) | Not a global shortcut. In macOS `⌘.` is the standard "cancel" key: in a focused text field AppKit sends `cancelOperation:`. | No system conflict; behavior clash inside the note field (OQ-25). |
| `⌃⌥T`, `⌃⌥J` (v1, kept) | Global | Rectangle Pro's default key map is believed to bind `⌃⌥T` (last two thirds) and `⌃⌥J` (bottom-left) — not verified here. | Possible conflict. Check in E03b S3; KeyboardShortcuts keeps the old combination on conflict (R09). |

## Type role mapping

The native scale used after the December 20 feedback is 12 · 13 · 15 · 18 · 22 · 30 · 44 pt. The HTML mockups illustrate layout. Use the AppKit renders to compare type sizes.

| Role | Size |
|---|---:|
| Section labels and key hints | 12 |
| Captions and notes metadata | 13 |
| Body text and buttons | 15 |
| Day and timer titles | 18 |
| Palette input, live seconds and large total units | 22 |
| Display headlines and day totals | 30 |
| Live timer and Stats total | 44 |

## Accessibility floor

- VoiceOver labels: menu bar item reads "Reading, Learning, 15 minutes"; the popover timer reads hours, minutes and seconds once on focus, not every second.
- Category color is never the only carrier: every chip, rail and bar has a label or table mode.
- Buttons use the macOS focus indicator. Inputs use an accent border when focused. Tab follows reading order and Esc closes the active editor or palette.
- Reduce Motion: breathe, tick, spring and slides become opacity or nothing.
- Dynamic Type through `relativeTo:`; minimum type role of 12 pt.

## Open questions

Priority order (what blocks the earliest story first). Author: Vadim. Each needs a yes or a change at sign-off.

1. **OQ-27 — Type role mapping** — DECIDED 2026-12-20. The native scale is listed above.
2. **OQ-23 — Unknown first word** — DECIDED 2026-12-16 (Vadim): proposal accepted, Return keeps the ghost/last-chosen category, second option offers to create a new category.
   Original question: title in the ghost category (proposal) or a new category by default? Blocks E03a S2.
3. **OQ-24 — Shift limits** — DECIDED 2026-12-16 (Vadim): yes, as written (12 h cap and earliest-start rule).
   Original question: 12 h cap and "earliest start" rules as written in Palette errors? Blocks E03a S2.
4. **OQ-25 — `⌘.` in the note field**: leave the field first, then stop? Blocks E03b S1.
5. **OQ-28 — Idle popover** layout (M3). Blocks E03b S1.
6. **OQ-26 — `⌃⌥N` with no timer** (M4). Blocks E03b S2.
7. **OQ-29 — OKR-3 counting**: do list navigation keys count as actions? Before E04 reads OKR-3.
8. Stats "same point last week" line: keep or drop? Before E05.
