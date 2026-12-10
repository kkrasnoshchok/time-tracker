---
ticket: 2
type: feature
status: done
---

# Popover in the design language

Original build record missing; historical status comes from sprint-status.yaml. No baseline is known. See epic 4 retrospective and deferred-work.

## Original acceptance criteria



As the author,
I want the popover to use the tokens and say clearly when nothing runs,
So that it matches the other surfaces.

*Covers: FR6, FR7 (popover errors), UX-DR20, UX-DR22, UX-DR5, UX-DR6.*

**Acceptance Criteria:**

**Given** no timer is running
**When** the popover opens
**Then** it shows «Таймер не запущен» and a hint with the Palette hotkey (from `HotkeyService.shortcutDescription`), on `surface-canvas` with no extra translucent background

**Given** a timer is running
**When** the popover opens
**Then** it shows the category dot and name, elapsed time in `timer-display` (32/400, tabular), the title in `body`, notes in the input field style, and «Остановить» as the only primary button
**And** the other buttons are ghost

**Given** `model.errorMessage` is set
**When** the popover renders
**Then** it uses the error strip, not `.red` text
**And** `RunningTimerView` and `MenuBarContent` use no system fonts such as `.headline` or `.title3` rounded
**And** the Swift concepts (`@State` init, `onChange`) are explained via TypeScript/React analogies

**Given** the manual checks carried over from Epic 1 (retrospective item A4), the first screen with real buttons and an `InputField`
**When** the popover is exercised in the running app with Full Keyboard Access on
**Then** Tab shows exactly one focus ring on each `.primary` and `.ghost` button (not two, not none); if it fails, move `.focusEffectDisabled()` to the call site or read focus via `@FocusState`
**And** the empty `InputField` placeholder is `text-tertiary`, a click places the caret, drag selects and double-click selects a word, and Tab into the field turns its border `action-primary`
**And** the category dot shows in its tone with the category name beside it

**Given** Story 4.3 will reuse the «долго» row logic (Epic 3 retrospective item B4, moved here from "before 4.3")
**When** Story 4.2 is done
**Then** a pure `EntryRowModel` exists with tests seen failing first, and `EntryRow` and `DayHeader` live outside `JournalEntriesView.swift`
**And** the Journal looks and behaves as before (token guard and existing tests still pass)
**And** this refactor is its own `chore(4-2)` commit, not mixed into the popover commits (retrospective item B5)



## Migrated requirement trace

- R6 (FR6)
- R7 (FR7)
