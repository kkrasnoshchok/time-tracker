---
epic: 4
date: 2026-11-07
verdict: accepted-with-open-items
criteria: declared
headless: false
---

# Epic 4 Retrospective: Menu bar and popover in the new style

## Epic summary

- **Epic:** 4, stories 4-1, 4-2, 4-3. ACs are declared in `_bmad-output/initiative-time-tracker/archive-v6/epics.md` (Epic 4 section); context in `epic-4-context.md`.
- **Diff range:** `0f302d4^..HEAD` (`0f302d4` is the first story commit, `feat(4-1)`). 9 commits, no merges. `git_evidence.py` attributes all 9: 4-1 ×3, 4-2 ×5 (one `chore`), 4-3 ×1. Every subject follows the `type(n-m): …` rule.
- **Unfinished stories:** none (`detect-epic --epic 4`: `pending_stories: []`, `story_count: 3`). `epic-4` is still `in-progress` in `sprint-status.yaml:61` (see F9).
- **Evidence inventory:**
  - Available: epic context, specs `spec-4-1-…` and `spec-4-3-…` (with Review Findings for 4-1), `deferred-work.md` (review entries for 4-1, 4-2, 4-3), `sprint-status.yaml` with `action_items`, epic ACs, the previous retro (`epic-3-retro-2026-11-05.md`), the full git range.
  - Missing: **no spec file for Story 4-2** (see F1); session logs; screenshots.
  - Not run: `bmad-review` (each story already had a review recorded in `deferred-work.md` or its spec, so the diff-scope lenses ran inline over story boundaries and the deferred items: narrowed scope). No dependency tool run; architecture delta derived from the changed file list.
- **Verification run during this retro:** `xcodebuild test -scheme TimeTracker -destination 'platform=macOS'` → TEST SUCCEEDED; `swift test --package-path Packages/TimeTrackerCore` → 208 tests passed; `scripts/check-tokens.sh` → exit 0; `scripts/test-check-tokens.sh` → ALL TESTS PASSED.

## Findings

Disposition key: fix now / defer / accept.

### Spec-to-implementation reconciliation

- **F1. Story 4-2 has no spec artifact.** `ls _bmad-output/implementation-artifacts | grep 4-2` is empty, `git log --all -S"spec-4-2"` finds nothing. The story is traceable only through five commits (`764b3ab`, `f04c513`, `0807306`, `f18562e`, `31818b3`), the review entry in `deferred-work.md:135`, and `epics.md` ACs. Its manual AC (one focus ring per `.primary`/`.ghost` button, `InputField` placeholder `text-tertiary`, caret, drag select, double-click, Tab border, dot with name) has no recorded result anywhere. The three follow-up commits (`0807306` layout and wrapped buttons, `f18562e` text and placeholder alignment, `31818b3` review patches) show the running app was used, but nothing says which AC items were checked. Disposition: **fix now** (C1): one author-reported line per AC item in `deferred-work.md`, as epic 2 and 3 did. Prevention: C4.
- **F2. VoiceOver reading differs from the AC wording.** `epics.md` Story 4.1 AC3 says the item "announces category and elapsed time". As built, the label uses `DurationFormat.short` (seconds dropped) and reads «меньше минуты» under a minute (`spec-4-1-…md`, Implementation Notes and Review Findings; `App/MenuBar/MenuBarLabel.swift`). The author decided this in the 4-1 review to avoid re-announcing every second. Disposition: **accept** as a recorded deviation; no spec edit needed, the frozen block's «12 минут 5 секунд» is declared an example.
- **F3. Core was not touched.** `git diff --stat 0f302d4^..HEAD -- Packages` is empty. The epic reused `LongEntry.isLong` (`App/MenuBar/PopoverText.swift:23`) and `EntryRowText.longNote` (`PopoverText.swift:29`), so the word «долго» and the 8h rule each live in one place. Win, matches the epic constraint "uses `LongEntry.isLong` from Core".

### Aggregate views

- **Size growth.** Largest churn: `RunningTimerView.swift` +70/-31 (now 86 lines), `EntryRow.swift` +77 and `DayHeader.swift` +42 (moved out), `JournalEntriesView.swift` -120 (264 → 144 lines, `wc -l`). No file near a god-class. The epic 3 concern (`JournalEntriesView.swift` as churn leader) is resolved by `764b3ab`.
- **Duplication.** None found: `App/MenuBar` reuses Core and `EntryRowText`. Pre-existing `DayHeader.title` uses `Calendar.current` instead of the passed `now` (`deferred-work.md:136`), moved unchanged. Disposition: **defer**, as already recorded.
- **Pattern divergence.** None. New pure helpers (`MenuBarLabel`, `PopoverText`, `EntryRowModel`) follow the pattern from epics 2 and 3 (pure function + tests with injected clock, `AppTests/MenuBarLabelTests.swift`, `PopoverTextTests.swift`, `EntryRowModelTests.swift`, `AppModelMenuBarTests.swift`). No `Date()` in `App/MenuBar`, `App/Journal` or `App/AppModel.swift` (grep).
- **Architecture delta.** From the file list: `App/MenuBar` gained two pure helper files and depends on `App/Journal/EntryRowText` (`PopoverText.swift`). No cycle visible, but a `MenuBar → Journal` dependency now exists for one string constant. Disposition: **accept**; revisit if `EntryRowText` grows.

### Diff-scope lenses (inline)

- **F4. View glue stays untested for the third epic in a row.** `RunningTimerView.elapsedRow` wiring (`entry.start` + `model.now` → `PopoverText.longNote`, `isLong: note != nil`, `children: .ignore`; `RunningTimerView.swift:43-58`) has no automated check; `deferred-work.md` (review of 4-3) says the repo has no SwiftUI view tests. Same pattern as 3-1, 3-2, 3-3 deferrals. Disposition: **accept** as a standing convention (logic goes into pure helpers and is tested, thin glue is checked by hand); stop re-deferring it per story. Prevention: C5.
- **F5. Guard coverage is partial but now includes the epic.** `scripts/token-guard-paths.txt` lists `App/MenuBar` (added in `c0d9b57`), and `check-tokens.sh` exits 0. Raw numbers (70pt notes height, 340pt width, placeholder offsets `Space.x3 + 5`, `Space.x2 + 1`) are not caught (`deferred-work.md:135`). Disposition: **defer** to Epic 5 story 5.4 (whole-app guard), where raw-number policy can be decided once.
- **F6. Fix commits after the feature commit in 4-2.** Three `fix(4-2)` commits follow `f04c513`. Two came from running-app feedback (layout/wrapped buttons, text/placeholder alignment), one from review. This is the intended order from retro 3 B6, and the final state is covered by `EntryRowModelTests` and label tests. Disposition: **accept**.

### Verification gaps

- **F7. VoiceOver on the menu bar item is unverified** (two items: reads category and time; static label may go stale as the timer ticks). Source: `deferred-work.md` (review of 4-1), `spec-4-1-…md` Owed list. The author postponed it until before release, and the visual check passed on 2026-11-07. Disposition: **defer** with a trigger: run it in the pre-release pass; if stale, add `.updatesFrequently` or an `accessibilityValue`.
- **F8. «долго» in the popover has not been seen on screen.** `spec-4-3-…md` Owed: timer 8h+ via a shifted start in a debug store, gray caption on the baseline beside the 32pt timer, fits 340pt, VoiceOver reads time plus «долго». Not done. Disposition: **fix now** (C2) for the visual part (cheap: one debug run); the VoiceOver part joins F7.

### Process

- **F9. `epic-4` key still `in-progress`** although all three stories are `done` (`sprint-status.yaml:61-64`). The fourth time. `CLAUDE.md` now has the manual one-line rule; this retro applies it. Disposition: **fix now** (done at the end of this run).
- **F10. Epic 3 actions B4 and B5 landed.** `764b3ab` is a separate `chore(4-2)` commit with `EntryRowModel`, tests (`AppTests/EntryRowModelTests.swift`, +49) and the file split; feature commits for 4-2 are separate. The retro 3 process rules held for the whole epic.

## Behavior verification

I did not run the app: it is a menu bar app with a global hotkey and the runtime checks need the author's hands. Automated checks above passed. Author-reported: Story 4.1 visual check on 2026-11-07 (plain `Text`, no color, no jitter), source `spec-4-1-…md`. Nothing recorded for 4-2's manual AC or for the 4-3 on-screen check (F1, F8).

## Previous-retro follow-through

Source: `action_items` in `sprint-status.yaml`, items of earlier epics not yet `done`.

| Id | Evidence | Argues for |
|----|----------|-----------|
| `epic-2-retro-item-7-a1-story-2-4-attach-screenshots-or-per-i` | No evidence found | nothing (stays `open`) |
| `epic-2-retro-item-11-a5-move-mutingtags-to-a-pure-helper-and` | `App/Palette/PaletteView.swift:138` still holds `static func mutingTags`; `PaletteView.swift` is 266 lines; last changed `d3ba796`. Helper is tested (`CategoryResolverTests.swift:73`) but not moved, file not split | nothing (stays `open`) |
| `epic-2-retro-item-12-a6-run-manual-checks-for-text-field-and` | Held for 4-1 (author check before review, `spec-4-1-…md`); 4-2 has no spec to show it (F1) | nothing (stays `in-progress`) |
| `epic-2-retro-item-13-a7-run-explain-change-over-83a143b-f6480` | No evidence found | nothing |
| `epic-3-retro-item-14-b1-reconcile-specs-with-the-as-built-jou` | `epics.md:29` (FR5) and `epics.md:63` ("any change to Core") still carry the old wording; not reconciled | nothing (stays `open`) |
| `epic-3-retro-item-16-b3-record-author-reported-manual-checks` | No new record in `deferred-work.md`; VoiceOver row selection not closed | nothing |
| `epic-3-retro-item-17-b4-before-story-4-3-extract-a-pure-entry` | `764b3ab`: `EntryRowModel.swift` (+34), `EntryRowModelTests.swift` (+49), `EntryRow` and `DayHeader` in own files | `done` |
| `epic-3-retro-item-18-b5-first-commit-of-a-story-names-the-sto` | All 9 epic 4 subjects follow the rule; the preparatory refactor is its own `chore(4-2)` commit (`764b3ab`) | `done` |
| `epic-3-retro-item-19-b6-for-stories-that-depend-on-native-con` | 4-1 and 4-3 specs mark assumptions "Unverified" and schedule the running-app check; 4-2 has no spec | `in-progress` |
| `epic-3-retro-item-20-b7-run-explain-change-over-f648064-51b24` | `docs/learning-notes.md` last changed `dbe61a5` (the epic 3 retro commit); no epic 4 explanations | nothing |

## Action items

| # | Action | Owner | Kind |
|---|--------|-------|------|
| C1 | Record one author-reported line per manual AC item of Story 4.2 (focus ring, placeholder, caret/select, Tab border, dot + name, idle hint, error strip) in `deferred-work.md` as a "Resolved in epic 4 retrospective" block (F1) | Vadym | Verification |
| C2 | Run the app with a timer started 8h+ ago (debug store) and record whether gray «долго» sits on the baseline beside the 32pt timer and fits 340pt (F8) | Vadym | Verification |
| C3 | Pre-release gate: VoiceOver pass on the menu bar item (reads category and time, not stale after a minute) and on the popover «долго» reading; add `.updatesFrequently` if stale (F7) | Vadym | Verification (before release) |
| C4 | Process: a story gets its `spec-n-m-…` file even when built inside a bigger session; no spec means no frozen intent, no owed-checks list, nothing for the retro to read (F1) | Vadym | Process |
| C5 | Process: write down in `docs/code-quality.md` or CLAUDE.md that thin SwiftUI glue is covered by manual checks and pure helpers, so reviews stop re-deferring it (F4) | Vadym | Process |
| C6 | Run `explain-change` over `0f302d4^..HEAD` for the owed Swift-concept explanations (`MenuBarExtra` label, `@Observable`, `@State` init, `onChange`); folds into `epic-3-retro-item-20-b7` (follow-through) | Vadym | Process |

Remediation and reconciliation items are proposals; nothing was applied except the `epic-4` key (F9).

## Acceptance verdict

**accepted-with-open-items** (criteria declared, `epics.md` Epic 4).

- 4.1: label is plain tabular text, idle form kept, VoiceOver label exists and is tested (`MenuBarLabelTests`, `AppModelMenuBarTests`); on-screen look author-checked. VoiceOver itself is not yet heard (F7).
- 4.2: idle hint, running layout, error strip and tokens are in the code and `RunningTimerView`/`MenuBarContent` carry no system fonts or `.red`; `EntryRowModel` and the separate `chore(4-2)` commit satisfy the last AC. The manual AC has no recorded result (F1), so it is carried as an open item, not as met.
- 4.3: 7h59m/8h boundary tested with injected clock (`PopoverTextTests`), `App/MenuBar` in the guard, guard exits 0. On-screen check owed (F8).
- Tests, guard and fixtures are green. No blocking finding stands; the open items are manual checks, not defects.

## Open questions

- Q1. For Story 4.2: which manual AC items did you check in the running app, and which not? The answer turns C1 from "record" into "run".
- Q2. Does the pre-release VoiceOver gate (C3) have a place in a checklist, or should it live as an Epic 5 story 5.4 AC?

## Epic 5 entry

Start with **Story 5.1: Tone swatches in the Categories tab**: it is first in order, depends only on Epic 1 tokens, and its tone-choice rule is a pure function with tests, the pattern that has worked. Before 5.2 (Entry detail, add-entry sheet), close epic 3's B1/B3 and epic 2's A5 (`mutingTags`, `PaletteView` split), because 5.2 edits the Journal detail area where the VoiceOver row-selection check is still open.
