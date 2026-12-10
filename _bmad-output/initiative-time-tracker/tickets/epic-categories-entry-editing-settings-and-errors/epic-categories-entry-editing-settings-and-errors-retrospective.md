---
epic: 5
date: 2026-11-08
verdict: accepted-with-open-items
criteria: declared
headless: false
---

# Epic 5 Retrospective: Categories, entry editing, settings and errors

## Epic summary

- **Epic:** 5, stories 5-1, 5-2, 5-3, 5-4. Acceptance criteria are declared in `_bmad-output/initiative-time-tracker/archive-v6/epics.md` (Epic 5 section); context in `epic-5-context.md`.
- **Diff range:** `006ba96^..HEAD` (`006ba96` is the first story commit, `feat(5-1)`). 12 commits, no merges. `git_evidence.py` attributes all 12: 5-1 ×3, 5-2 ×3, 5-3 ×2, 5-4 ×4. Every subject follows the `type(n-m): …` rule.
- **Unfinished stories:** none (`detect-epic --epic 5`: `pending_stories: []`, `story_count: 4`). `epic-5` is `done` in `sprint-status.yaml:67`; see F1.
- **Evidence inventory:**
  - Available: epic context, specs `spec-5-1…5-4` (each with Implementation Notes and Review Findings or Triage Log), `deferred-work.md` (entries for 5-1…5-4), `sprint-status.yaml` with `action_items`, epic ACs, previous retro `epic-4-retro-2026-11-07.md`, the full git range.
  - Missing: session logs; screenshots (the 5-4 AC requires them; none exist in the repo); author-reported results for 5-3 and 5-4 manual checks.
  - Not run: `bmad-review`. Every story already had a four-layer review recorded in its spec (5-1 triage log, 5-2, 5-3, 5-4 Review Findings), so the diff-scope lenses ran inline over story boundaries and the recorded findings: narrowed scope. No dependency tool run; architecture delta derived from the changed file list.
- **Verification run during this retro:** `swift test --package-path Packages/TimeTrackerCore` → 208 tests passed; `swiftlint` → 0 violations in 87 files; `xcodebuild test -scheme TimeTracker -destination 'platform=macOS'` → TEST SUCCEEDED; `scripts/check-tokens.sh` → exit 0; `scripts/test-check-tokens.sh` → ALL TESTS PASSED. Residual-literal grep over `App/` (`.red`, `.blue`, `.orange`, `Color(red`, `NSColor`, `.system(`) outside `Support/CategoryTone.swift` and `App/Design/` → no hits. `git diff 006ba96^..HEAD -- Packages` → empty (Core untouched).

## Findings

Disposition key: fix now / defer / accept.

### Spec-to-implementation reconciliation

- **F1. Story 5-4 and `epic-5` are `done` while 5-4's own ACs are unmet.** `spec-5-4-…md` (Implementation Notes, "NOT done here") lists the visual pass, the 13-hour flow and the open B6 checks as owed; the 5-4 review entry in `deferred-work.md` (last bullet) says "story is `review` while the visual pass, 13h «долго» flow and B6/VoiceOver checks are owed". Commit `b4db310` (`docs(5-4): story and epic 5 done`) then set the story and epic to `done` anyway (`sprint-status.yaml:64-67`). The status contradicts the story's own text. Disposition: **fix now** (D4). Prevention: a story whose AC is a manual check stays `review` until the author's result is recorded (D4).
- **F2. 5-4 AC2 (screenshots of eight screens) has no evidence.** The AC says screenshots are "recorded in the story"; `spec-5-4-…md` holds none (`grep -c "screenshot\|\.png"` finds only the "NOT done" line). Disposition: **fix now** (D1).
- **F3. 5-4 AC3 first half (13h entry shows «долго», then disappears and the day total updates) was never run.** Source: `spec-5-4-…md` NOT done list; same check was already owed by epic 4 as C2 (`epic-4-retro-2026-11-07.md`, F8) and is still `open`. The unit-level rule is covered (`PopoverTextTests`, boundary at 7h59m/8h, from epic 4), the end-to-end flow is not. Disposition: **fix now** (D2).
- **F4. Epic AC "Settings … the export error is the error strip" was met by a decision, not literally.** Export lived only in a Journal menu; the author decided on 2026-11-08 to add an export section to Settings too (`spec-5-3-…md`, Review Findings, first Patch; `83fd97c`). The Journal menu and strip stay, so export state now lives in two views (`JournalEntriesView` and `SettingsView`, each with its own error `@State`). Disposition: **accept** the deviation (recorded here so later runs stop re-flagging it); spec text needs no edit.
- **F5. "At most one primary button on screen" has a recorded exception.** The move-entries sheet has its own primary beside the Categories tab's «Добавить»; author accepted it on 2026-11-08 (`spec-5-3-…md`, Rejected list). Disposition: **accept**.
- **F6. Core was not touched.** `git diff 006ba96^..HEAD -- Packages` is empty. Matches the epic constraint. The mapping rule stays in `App/Support/CategoryTone.swift` as designed.

### Aggregate views

- **Size growth.** Largest source churn: `App/Journal/CategoriesView.swift` +46/−28 (188 lines now), `App/Settings/SettingsView.swift` +59/−16 (90 lines), `App/Design/ColorToken.swift` +16, `App/Support/Color+Hex.swift` deleted (−28). No file near a god-class. `PaletteView.swift` (266 lines, `mutingTags` at line 138) was not touched by this epic and is still the largest view (epic 2 A5 still open).
- **Duplication.** Error text goes through two pure helpers, `EntryProblem.message` (used by Entry detail, the sheet and `CategoriesView`) and `ExportProblem.message`; both follow the same shape, no near-duplicate logic found. Export error state is held twice (F4), accepted.
- **Pattern divergence.** None. New logic is pure and tested before the view (`CategoryToneTests`, `EntryProblemTests`, `ExportProblemTests`, `StarterCategoriesTests`), views stay thin. No `Date()` in `App/` (grep). Remaining native controls: `Picker`/`DatePicker` in `EntryFormFields.swift` and `CategoriesView.swift`, the system `KeyboardShortcuts.Recorder` (a stated non-goal).
- **Architecture delta.** `SettingsView` now takes the journal view model (injected at `App/TimeTrackerApp.swift`), so the Settings scene depends on `App/Journal` and `App/Export`, which it did not before. No cycle visible. **Accept**; revisit if Settings grows more actions.
- **Guard coverage.** `scripts/token-guard-paths.txt` is now one line (`App`); exemptions are the token layer under `Design/` and `Support/CategoryTone.swift` (data keys). The review patch narrowed the token-layer exemption from "basename anywhere" to "under `Design/`" with a fixture seen failing first (`f49a9bf`). This closes epic 4 F5 for hex/colors/fonts; raw numeric sizes (24pt swatch, 400pt/440pt widths) are still not policed. Disposition: **accept** raw numbers as out of the guard's scope (the 5.1 triage log rejected it for the same reason).

### Diff-scope lenses (inline)

- **F7. Review caught real defects in every story, fixed in-epic.** 5-2: error strip inside the `ScrollView` could scroll away (medium), notes editor had no visible focus; 5-3: stale `problem` after a later success; 5-4: guard exemption matched by basename anywhere in `App/`, missing seed test. Each was patched with a test or fixture seen red first where testable. Disposition: **accept**; the "build, stop, review in a fresh session" rule is working (matches memory note on same-session review).
- **F8. Thin glue stays untested for the fourth epic.** No test that «Всё равно» sends `allowOverlap: true`, none for flow 3, none for `ExportActions` returning the problem text (`NSSavePanel.runModal` blocks tests), none for `JournalEntriesView` clearing the strip. All recorded in `deferred-work.md` under 5-2 and 5-3. Disposition: **accept** under the standing convention (epic 4 C5), but C5 itself (writing the convention down) is still `open`, so reviews keep re-deferring it (D7 reminder).
- **F9. `Color(hex:)` falls back to system `.gray` on a malformed hex and has no test.** Moved unchanged into `App/Design/ColorToken.swift` (`91fd3e8`); `deferred-work.md` 5-4 review. A system gray is exactly what the guard forbids elsewhere. Disposition: **defer** (D8).
- **F10. `MoveEntriesSheet` with one category that has entries shows an empty `Picker` and a permanently disabled primary.** Pre-existing logic, restyled in 5-3 (`deferred-work.md` 5-3). Disposition: **defer**, fix if the sheet is touched again.

### Verification gaps

- **F11. Owed, unverified manual checks (the ones you named).** Source: `spec-5-4-…md`, `deferred-work.md` entries for 5-3 and 5-4.
  - Visual pass over eight screens: not done (F2).
  - 13h «долго» flow: not done (F3).
  - 5-3 B6 items: Return in add/rename `InputField`, `onMove` drag on the hidden-background `List` in a card, `InputField` filling the row after `Spacer()` was removed, native `Picker` look in the move sheet, Settings recorder fitting 440pt, rejected-hotkey strip and rollback, export-failure strip set and cleared. Not done.
  - Settings export section added by review patch `83fd97c`: builds and tests pass, never looked at in the running app.
  - VoiceOver: `KeyboardShortcuts.Recorder` label inside `LabeledContent`; `ErrorStrip` announcement on appearance; menu bar item and popover «долго» (epic 4 C3). Not done.
  - Already settled: 5-1 five items (author-reported 2026-11-07), 5-2 all B6 items (2026-11-08).
- **F12. Guard is not on any automatic path** (no hook, no build phase). `deferred-work.md` 5-4 review. A literal added later is caught only when someone runs `scripts/check-tokens.sh`. Disposition: **defer** to the author's decision (D6).

### Process

- **F13. `CLAUDE.md` still describes the old guard.** Lines 34 and 37 say "мигрированных файлах" and "каждый следующий эпик добавляет туда свои файлы"; the list is now just `App`. Source: `deferred-work.md` ("Added in build of spec-5-4"). Editing an agent-context file needs the author's decision. Disposition: **fix now**, proposed (D5).
- **F14. Epic 4's process actions mostly held.** Each story has its own `spec-5-n-…` file (C4); preparatory work and review fixes are separate commits with story ids; B6 "write the assumption as unverified and run the app before review" was followed in all four specs. What did not hold: the manual checks for 5-3/5-4 never closed, same as C1-C3 for epic 4.

## Behavior verification

I did not run the app: this session has no screen control, and the three manual passes (visual, 13h flow, B6/VoiceOver) are exactly what the author asked me to treat as not done. Automated checks listed under "Verification run" passed. Author-reported only: 5-1 (2026-11-07) and 5-2 (2026-11-08), sources in the specs. Nothing recorded for 5-3 or 5-4.

## Previous-retro follow-through

Source: `action_items` in `sprint-status.yaml`, items of earlier epics not yet `done`. Selectors are the `id` values; none are legacy.

| Id | Evidence | Argues for |
|----|----------|-----------|
| `epic-2-retro-item-7-a1-story-2-4-attach-screenshots-or-per-i` | No evidence found | nothing (stays `open`) |
| `epic-2-retro-item-11-a5-move-mutingtags-to-a-pure-helper-and` | `App/Palette/PaletteView.swift:138` still holds `static func mutingTags`; file is 266 lines; untouched in this epic | nothing (stays `open`) |
| `epic-2-retro-item-12-a6-run-manual-checks-for-text-field-and` | Held for 5-1 and 5-2 (author checks recorded in specs); not for 5-3/5-4 | nothing (stays `in-progress`) |
| `epic-2-retro-item-13-a7-run-explain-change-over-83a143b-f6480` | No evidence found | nothing |
| `epic-3-retro-item-14-b1-reconcile-specs-with-the-as-built-jou` | No evidence found that `epics.md` was reconciled | nothing |
| `epic-3-retro-item-16-b3-record-author-reported-manual-checks` | Partly: results recorded for 5-1 and 5-2; Journal VoiceOver row selection not closed | nothing (stays `open`) |
| `epic-3-retro-item-19-b6-for-stories-that-depend-on-native-con` | All four 5-n specs mark assumptions "Unverified" and run the app before review (5-1, 5-2); 5-3/5-4 still owed | nothing (stays `in-progress`) |
| `epic-3-retro-item-20-b7-run-explain-change-over-f648064-51b24` | `docs/learning-notes.md` last changed `dbe61a5` (epic 3 retro) | nothing |
| `epic-4-retro-item-21-c1-record-author-reported-result-per-man` | No evidence found | nothing |
| `epic-4-retro-item-22-c2-run-the-app-with-a-timer-8h-and-recor` | Not run; re-owed by 5-4 (F3) | nothing; merged into D2 |
| `epic-4-retro-item-23-c3-pre-release-gate-voiceover-pass-on-th` | Not run; re-owed by 5-3/5-4 (F11) | nothing; merged into D3 |
| `epic-4-retro-item-24-c4-every-story-gets-its-own-spec-n-m-fil` | `spec-5-1…5-4` all exist; 5.x context states the rule | `done` |
| `epic-4-retro-item-25-c5-document-that-thin-swiftui-glue-is-co` | `CLAUDE.md` and `docs/code-quality.md` have no such note (grep empty); specs only cite "retro C5" | nothing |
| `epic-4-retro-item-26-c6-run-explain-change-over-0f302d4-head` | No evidence found | nothing |

Proposed transition for your confirmation: C4 (`epic-4-retro-item-24-…`) → `done`.

## Action items

| # | Action | Owner | Kind |
|---|--------|-------|------|
| D1 | Run the app and open Palette, Journal, Entry detail, Add sheet, Categories, Settings, menu bar item, popover; confirm only paper tones and the eight category tones show; record screenshots (or one author-reported line per screen) in `spec-5-4-…md` (F2) | Vadym | Verification |
| D2 | Run the 13h flow: entry from the previous day shows «долго», fix its end time, «долго» disappears and the day total updates; record the result. Also closes epic 4 C2 (F3) | Vadym | Verification |
| D3 | Close the 5-3 B6 list and the Settings export section in the running app, plus a VoiceOver pass over Settings (recorder label, `ErrorStrip` announcement), the menu bar item and the popover «долго»; add `.accessibilityLabel(title)` on the recorder if it reads unlabeled. Also closes epic 4 C3 (F11) | Vadym | Verification |
| D4 | Reconcile status: after D1-D3, keep 5-4 and `epic-5` as `done`; if you would rather not wait, set `5-4-…` back to `review` and `epic-5` to `in-progress` until then. Going forward a story whose AC is a manual check stays `review` until the result is recorded (F1) | Vadym | Process |
| D5 | Update `CLAUDE.md` lines 34 and 37: the guard scans all of `App/` with exemptions in `check-tokens.sh`; `token-guard-paths.txt` is just `App` (F13) | Vadym (agent-context file) | Spec reconciliation (proposed, not applied) |
| D6 | Decide whether the guard runs automatically (pre-commit hook or Xcode build phase) (F12) | Vadym | Process decision |
| D7 | Write the "thin SwiftUI glue is checked by hand; logic goes into tested pure helpers" convention into `CLAUDE.md` or `docs/code-quality.md` (epic 4 C5, still open; F8) | Vadym | Process |
| D8 | Give `Color(hex:)` a token fallback or a debug `assertionFailure`, and a test for valid / `#`-prefixed / malformed input (F9) | Dev loop | Remediation (proposed) |
| D9 | Follow-ups named by the epic AC, not started: move the tone mapping and the «долго» rule into Core; first-unused tone for Palette-created categories (`PaletteViewModel.categoryColors` still uses bright hexes); a separate design session for the native `Picker`/`DatePicker` look and the double scroll in Entry detail and the sheet | Vadym | Follow-up stories |

Remediation and reconciliation items are proposals; nothing was applied by this retro except the sprint-status writes in Phase 5.

## Acceptance verdict

**Accepted-with-open-items** (criteria declared in `epics.md`, Epic 5). The machine verdict was **rejected** on the evidence in the repo (5-4 AC2 and AC3 unrecorded). After the run, in chat on 2026-11-08, the author reported: the visual pass over the screens was done, all fine (D1); the 13-hour «долго» flow was done (D2); the 5-3 B6 items (export, Return, drag, "all of it") were done and passed (D3 except VoiceOver). Those results are author-reported, not backed by screenshots; the author decided to rely on per-epic manual passes and not to spend tokens on image analysis. The reasoning below is kept as the record of why the machine verdict was rejected.

**Machine verdict: Rejected** (criteria declared in `epics.md`, Epic 5).

- **Met in the evidence:** 5.1 (rule tested first, eight 24pt swatches with ring and check, `ColorPicker` and `randomColor()` gone, author-checked 2026-11-07); 5.2 (cards, `InputField`, one primary, `ErrorStrip` with «Всё равно», four files in the guard, author-checked 2026-11-08); 5.3 in code (tokens, `ErrorStrip` for problems and export, recorder kept, files guarded); 5.4 AC1 (guard on all of `App/`, exit 0, fixtures green) and the swiftlint/Core/App-tests clause of AC3; the follow-ups clause of AC3 (listed in D9, not done). Core untouched.
- **Not met:** 5.4 AC2 (each of eight screens opened, only paper and eight tones visible, screenshots recorded) and 5.4 AC3's first half (13h entry shows «долго», then disappears, total updates). These are the epic's closing success signals, and they were not run (F2, F3). 5.3's running-app checks are also open (F11).
- **Why rejected and not accepted-with-open-items:** the open items are not follow-up defects on a finished epic; they are the epic's own acceptance criteria. Recording them as "open items" would count "no blue, red or default accent remains in the app" as demonstrated when only the grep-level half is. Tests and guard being green is real evidence of the code half and no blocking defect is known.
- **What flips it:** record D1 and D2 with results (D3 can follow as open items). With those two done and no new defect, the verdict becomes **accepted-with-open-items** (D3, D6-D9 remaining).

## Open questions

- **Resolved 2026-11-08 (author, in chat):** Q1 answered: accepted-with-open-items. D1, D2 and D4 are done; D3 is in progress with only VoiceOver (recorder label, `ErrorStrip` announcement, menu bar item, popover «долго») still unrecorded; D4 needs no status change, `5-4` and `epic-5` stay `done`. Process decision: no automated screenshot framework; the author does one manual pass per epic, not per story (D7-style rule to write down). Open items carried: D3 (VoiceOver), D5-D9.
- Q1 (original). Do you accept the machine verdict (rejected until D1 and D2 are recorded), or do you want **accepted-with-open-items** now, as in epics 2-4, with D1-D3 carried as open items? The answer decides whether `5-4` stays `done` (D4).
- Q2. Should the VoiceOver pass (D3) be a pre-release gate in a checklist, as asked in epic 4 Q2, or its own story? It has now been postponed through two epics.
