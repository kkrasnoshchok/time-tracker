---
epic: 3
date: 2026-11-05
verdict: accepted-with-open-items
criteria: declared
headless: false
---

# Epic 3 Retrospective: Journal in the new style and the «долго» note

## Epic summary

- **Epic:** 3, stories 3-1 to 3-4 (`spec-3-1-…` to `spec-3-4-…`, `epic-3-context.md`, ACs in `_bmad-output/initiative-time-tracker/archive-v6/epics.md`, Epic 3 section).
- **Diff range:** `f648064..51b245b` (`f648064` is the parent of the first story commit `d3ba796`). 10 commits, no merges. `git_evidence.py` attributes all 10: 3-1 ×1, 3-2 ×1, 3-3 ×3, 3-4 ×5. One subject, `d3ba796 "3-1"`, does not follow the `feat(3-1): …` form (see F7).
- **Unfinished stories per `detect-epic --epic 3`:** none (`pending_stories: []`, `story_count: 4`, all four `done` in `sprint-status.yaml`). `epic-3` itself is still `in-progress` there (F1).
- **Evidence inventory:**
  - Available: epic context, four story specs with Review Findings, `deferred-work.md`, `sprint-status.yaml` incl. `action_items`, epic ACs in `epics.md`, `DESIGN.md`, the previous retro (`epic-2-retro-2026-11-04.md`), full git range.
  - Missing: session logs (not supplied; process analysis rests on commits and spec text). Screenshots for Story 3.4 AC3 (none in the repo; Q2 of retro 2 accepts author-reported evidence instead).
  - Not run: `bmad-review`. Every story already had a four-layer review recorded in its spec (3-2, 3-3, 3-4; 3-1 a shorter one), so the diff-scope lenses were run inline over the story boundaries, the deferred items and `JournalEntriesView.swift` (narrowed scope). Aggregate views derived from `git_evidence.py`, `wc` and grep; no dependency tool was run.

## Findings

Disposition key: fix now / defer / accept.

### Spec-to-implementation reconciliation

- **F1. Sprint status lags the epic, third time.** `sprint-status.yaml:54` has `epic-3: in-progress` although `3-1..3-4` are `done` (lines 55-58). Epic 1 (retro 1, F1) and epic 2 (retro 2, F1) had the same drift; action item `epic-2-retro-item-9-a3` is marked `done` but fixed only epic 2's key, not the step that closes the last story. Disposition: **fix now** (B2). Prevention: the last-story close step must flip the epic key, or the retro skill's update must.
- **F2. Story 3.4's ACs no longer describe the shipped Journal.** `epics.md` Story 3.4 AC2 says the selected row sits on `surface-inset` with a `HairlineRing` and that a selected running row shows both; shipped is token `surface-selected` `#E1DEE6` with no ring, and a selected running row keeps the running fill with no selection cue (`App/Journal/JournalEntriesView.swift:249-255`; `DESIGN.md` line 151; review decision (c) in `spec-3-4-…md`). AC4 asks for an explanation of `HSplitView` sizing, but `HSplitView` was replaced by `HStack` with a fixed 400pt detail pane (`JournalEntriesView.swift:39-43`, commit `5a55d9d`). The author drove each change (spec 3-4, Implementation Notes: three feedback rounds), and `DESIGN.md` was updated, but `epics.md`, `epic-3-context.md:24` and the frozen block of spec 3-4 still carry the old wording (`deferred-work.md`, review of 3-4, last item). Disposition: **fix now** (B1), on the author's say-so.
- **F3. `epics.md` non-goal "any change to Core" contradicts the epic.** Epic 3 added `Domain/LongEntry.swift`, `DayGroup.asOf/isLive/liveTotal(at:)` and `Journal/JournalSelection.swift` to `Packages/TimeTrackerCore` (`git_evidence.py` file list), as the epic's own constraints require (`epic-3-context.md`, "Logic belongs in Core"; Story 3.3: the rule must be importable by 4.3). The non-goal line was meant to exclude data-model changes. Disposition: **fix now**, part of B1 (reword to "no change to the data model").
- **F4. The rest of Epic 3 matches its ACs on the evidence.**
  - 3.1: single 44pt row on `Space.rowHeight`, tokens only, running row on `surface-inset`, two empty-state sentences (`JournalEntriesView.swift:84`).
  - 3.2: `DayGroup.liveTotal(at:)` tested (4 red tests first, `DayGroupingTests`, +57 lines); header driven by `model.now`.
  - 3.3: `LongEntry.isLong` is public, UI-free and takes injected `now` (`LongEntry.swift:5-14`); `LongEntryTests` seen failing first; no `Date()` anywhere in `App/Journal` or Core Journal/Domain (grep empty).
  - 3.4: `App/Journal/JournalEntriesView.swift` is in `scripts/token-guard-paths.txt`; guard exit 0 (Behavior verification).
  Disposition: accept.
- **F5. Unmet ACs, as written.** 3.4 AC3 (screenshots of populated, running, long and empty states) has none. Per Q2 of retro 2 an author-reported tick is enough, but `deferred-work.md` records author-reported results only for 3-2 (line 286) and for three 3-4 items (arrows, detail overflow; "looks good"). The 3-1 spec's four manual checks, the three 3-3 checks (including VoiceOver reading «долго» with the duration) and 3-4's three checks are still unticked in the specs, and `deferred-work.md` does not close them. No evidence found whether they were done. Disposition: **fix now** (B3): ask for one line per item and record them.

### Duplication map / pattern divergence

- **F6. Deferral triggers fired and were not acted on.** Three deferrals name a condition: `deferred-work.md` (review of 3-1) "extract a pure row-state helper … when 3.3/3.4 touch the row"; (review of 3-3) "extract `EntryRowModel(entry:now:)` only if 3.4 touches the row again". Story 3.4 did touch the row (`isSelected`, `rowFill`, text-color choice, `JournalEntriesView.swift:99-105` of the row), and neither the extraction nor a re-deferral is recorded. The wiring `entry.start/end/now → LongEntry.isLong`, the «Без названия» fallback and the two empty-state sentences stay without automated checks. Story 4.3 needs the same `isLong` wiring in the popover. Disposition: **defer** to a small story before 4.3 (B4).
- No duplicated logic found between stories: tones, spacing and type come from `App/Design`; `grep` finds no `Date()` and no hex in `App/Journal`. `EntryRowText` (24 lines) and `JournalSelection` (16 lines) got their own files, matching the Epic 2 pattern (`CategoryResolver`, `PaletteSelection`). Retro 2's F6 (`mutingTags` placed inside `PaletteView`) is untouched: still `PaletteView.swift:138`, file now 266 lines; the Journal did not reuse it.

### God-class / size growth

- `App/Journal/JournalEntriesView.swift` is the churn leader: +178/-80 over 8 of 10 commits, now 264 lines (`git_evidence.py`, `wc -l`). It holds the split layout, list, selection and key handling, toolbar, filters, `DayHeader` and `EntryRow`. Not a god class yet, but story 3-4 alone changed it in five commits and Epic 5 will edit it again for Entry detail. Disposition: **defer** (B4): when the `EntryRowModel` is extracted, move `EntryRow` and `DayHeader` into their own files.
- Other new files stay small: `EntryRowText` 24, `LongEntry` 14, `JournalSelection` 16.

### Architecture delta

- Core gained `LongEntry`, `DayGroup` live total and `JournalSelection` (+21 tests, 187 → 208); `App/Design/ColorToken.swift` gained `surfaceSelected` (pinned in `DesignTokenTests`); `scripts/check-tokens.sh` and fixtures were widened. No change to the data model or to the Palette. `HSplitView` → `HStack` and `List(selection:)` → own selection are internal to the Journal view. Disposition: accept.

### Diff-scope review (inline, narrowed)

- **F8. Native-control assumptions were wrong three times and only the running app showed it.** The 3-4 spec assumed `listRowBackground` would remove the macOS blue highlight and that the existing `HSplitView` fix still held. The author reported the list width still changed, arrow keys did not move selection, and the blue remained (`spec-3-4-…md`, Implementation Notes, first and second feedback), then that white plus ring was not visible enough (third). Five commits (`4d473d4`, `5a55d9d`, `845f2d0`, `bce207f`, `51b245b`) resulted. The four review layers ran after those rounds and added one real improvement (`JournalSelection.next` in Core, 7 tests seen failing first) and recorded two decisions. This is retro 2's A6 working: the running-app check came before review in 3-4. Disposition: accept; process lesson (B6): when a story depends on a native control's look or keys (`List`, split view), the spec's plan should be "try in the running app first" with the assumption written as unverified, not as a step.
- **F9. Selection moved off `List(selection:)`, so native list behavior is gone.** The review lists lost Return/Space, Home/End/PageUp/PageDown, type-select, a visible focus ring (`.focusEffectDisabled()`, line 79) and modified arrows, and rejected the point as low for a single-selection journal (`spec-3-4-…md`, Rejected). Also: a stale `selection` after a filter change shows the placeholder, and clicks in the row inset margins do not select. Disposition: accept (author-requested outcome), keep in the record so Epic 5 does not rediscover it.
- **F10. VoiceOver selection of a Journal row is unverified.** The row uses `onTapGesture`, `.accessibilityElement(children: .ignore)` and the `isButton`/`isSelected` traits with no `accessibilityAction` (`JournalEntriesView.swift:~238-241`). Two deferrals ask for the same check (3-3: row trait may be dropped; 3-4: VO+Space may not select). Neither is closed in `deferred-work.md`. Because `List(selection:)` was removed after the 3-3 deferral, the 3-3 concern now applies to hand-built traits. Story 3.3 AC "VoiceOver reads the note together with the duration" depends on it. Disposition: **fix now** (B3): the author runs VoiceOver once; if VO+Space does not select, add an `accessibilityAction`.
- **F11. Contrast of meta text on the selected fill.** `text-secondary` on `surface-selected` measures 3.83:1 (below AA). The review chose `text-primary` for text on a selected row (`JournalEntriesView.swift:246`, `DESIGN.md:151`). The running row (`surface-inset`) was not measured in the record. Disposition: accept for `surface-selected`; **defer** the `surface-inset` measurement to Epic 5's whole-app check (`5-4`).
- **F12. Accepted edge cases, recorded so later retros stop re-flagging them:** midnight rollover keeps the old «today» group growing until the next reload (`deferred-work.md`, review of 3-2); a selected running row shows no selection cue (decision (c)); the day total splits a midnight-spanning entry by day while its row shows the full duration (spec 3-2, planning decision).

### Process

- **F7. Commit hygiene for the first story.** `d3ba796` has the subject `3-1` instead of `feat(3-1): …` (CLAUDE.md, commit-subject rule) and bundles the Journal restyle with the epic 2 retro, the epic 3 context, the guard widening (action `epic-2-retro-item-10-a4`) and sprint-status edits (`git show --stat d3ba796`, 16 files). `git_evidence.py` still attributes it to 3-1, but the guard work cannot be traced to its action item by subject. All 9 other subjects follow the rule. Disposition: accept (history is the record); prevention in B5.
- **F13. TDD discipline mostly held, with disclosed gaps.** `LongEntryTests`, `DayGroupingTests` and `JournalSelectionTests` were seen failing first; `EntryRowTextTests` was written with the helper, not first (`spec-3-3-…md`, Implementation Notes). No `sleep`, no `Date()`. Disposition: accept.
- **F14. Review ran on every story and found real issues each time** (3-2: no test for an overnight running entry; 3-3: missing `end < start` and long-running label tests; 3-4: arrow logic untested in the view). Disposition: accept.
- **F15. Owed Swift-concept explanations.** Each story's ACs and CLAUDE.md require TypeScript/React analogies (`DayGroup`, `Text(_:format:)`, pure functions and injected clocks, `#expect`, `overlay`, `onKeyPress`, `ScrollViewReader`, `HStack`/`frame`). The specs list them as "owed after the story"; no artifact records that it happened (`docs/learning-notes.md` last changed 2026-10-19). Epic 2's `epic-2-retro-item-13-a7` is also still open. Disposition: **fix now** (B7).

## Behavior verification

Exercised by this retro (working tree clean at start):
- `scripts/check-tokens.sh`: exit 0 (includes `App/Journal/JournalEntriesView.swift`).
- `scripts/test-check-tokens.sh`: ALL TESTS PASSED.
- `swiftlint`: 0 violations in 80 files.
- `swift test --package-path Packages/TimeTrackerCore`: 208 tests in 19 suites passed.
- `xcodegen generate` + `xcodebuild test -scheme TimeTracker -destination 'platform=macOS'`: 67 tests in 12 suites passed, `** TEST SUCCEEDED **` (the `linkd.autoShortcut` connection lines are system noise, not failures).

Not exercised by this retro: the running Journal (row look, selection blue, list width, arrow keys, 30 s update, «долго» appearing and disappearing, VoiceOver, screenshots). This environment cannot drive the app's windows. Every on-screen result in Epic 3 is **author-reported** (`spec-3-2-…md` checklist ticked; `spec-3-4-…md` feedback rounds and review decisions; `deferred-work.md` lines 286 and the closed 3-4 items), without screenshots; the 3-1 and 3-3 checks have no recorded result (F5).

## Previous-retro follow-through

Source: `action_items` in `sprint-status.yaml` (readable). Items from earlier epics not already `done`: four, all from epic 2.

- `epic-2-retro-item-7-a1-story-2-4-attach-screenshots-or-per-i`: no evidence found. `epics.md` has no "author-reported" wording for Story 2.4 AC1 (grep empty) and no screenshots exist. Q2 of retro 2 settled the policy, but the AC was not amended. Argues for: nothing (stays `open`).
- `epic-2-retro-item-11-a5-move-mutingtags-to-a-pure-helper-and`: not landed. `mutingTags` is still `PaletteView.swift:138`, file 266 lines (267 before). The Journal did not need it, so it did not block Epic 3. Argues for: nothing (stays `open`; revisit before Epic 5 touches the Palette, or accept).
- `epic-2-retro-item-12-a6-run-manual-checks-for-text-field-and`: partly landed. In 3-4 the author ran the app before review and found three defects the specs had missed (F8); in 3-1 and 3-3 the checks stayed unticked through review (`spec-3-1-…md`, `spec-3-3-…md`). Argues for: `in-progress`.
- `epic-2-retro-item-13-a7-run-explain-change-over-83a143b-f6480`: no evidence found (no commit or doc mentions it; the `explain-change` skill exists in `.claude/skills`). Argues for: nothing (stays `open`; folded into B7).

Items `epic-2-retro-item-8-a2` (deferred-work block: `deferred-work.md` "Resolved in epic 2 retrospective"), `-9-a3` (epic-2 `done`, line 47) and `-10-a4` (guard widened, `check-tokens.sh` and fixtures in `d3ba796`; epic 2's A4 also appears in `deferred-work.md` "Closed in the review of 3-1") are already `done` and have evidence.

Proposed transition for the user to confirm: A6 (`epic-2-retro-item-12-a6-run-manual-checks-for-text-field-and`) → `in-progress`.

## Action items

All items are proposed for the author; none was applied by this retro.

| id | Action | Owner | Kind |
|----|--------|-------|------|
| B1 | Reconcile specs with the as-built Journal: `epics.md` Story 3.4 AC2 (`surface-selected`, no ring; selected+running keeps the running fill), AC3 (author-reported), AC4 (`HStack` with fixed 400pt detail, not `HSplitView`); reword the non-goal "any change to Core" to "no data-model change"; fix `epic-3-context.md:24` and the frozen block of spec 3-4 (F2, F3) | Vadym | Spec reconciliation |
| B2 | Set `epic-3` to `done` in `sprint-status.yaml` and make the step that closes the last story (or this retro's update) flip the epic key, so it stops recurring (F1) | Vadym | Spec reconciliation / process |
| B3 | Record one author-reported line per manual check of 3-1 (four), 3-3 (three) and 3-4 (three) in `deferred-work.md`, and run the VoiceOver check once: VO+Space selects a row and it is announced as selected; the row reads title, category, duration and «долго» as one sentence. If selection fails, add an `accessibilityAction` (F5, F10) | Vadym | Verification |
| B4 | Before Story 4.3: extract a pure `EntryRowModel(entry:now:isSelected:)` (long flag, title fallback, text color choice, empty-state sentence) with tests, and move `EntryRow` and `DayHeader` out of `JournalEntriesView.swift` (F6, size growth) | Vadym | Remediation (small story) |
| B5 | Process: the first commit of a story names the story (`feat(n-m): …`) and holds that story only; preparatory work such as guard widening or epic context gets its own `chore(...)` commit (F7) | Vadym | Process |
| B6 | Process: for stories that depend on a native control's look or keys, write the assumption in the spec as unverified and schedule the running-app try before the review (F8; extends `epic-2-retro-item-12-a6`) | Vadym | Process |
| B7 | Run `explain-change` over `f648064..51b245b` and `83a143b..f648064` for the owed Swift-concept explanations; for 3.4 explain `HStack`/`frame` and own selection state instead of `HSplitView` (F15; closes `epic-2-retro-item-13-a7`) | Vadym | Process |

## Acceptance verdict

- **Criteria:** declared (Epic 3 section of `_bmad-output/initiative-time-tracker/archive-v6/epics.md`, constraints in `epic-3-context.md`).
- **Verdict: accepted-with-open-items.**
- **Evidence for acceptance:** all four stories `done`; `pending_stories` empty; the «долго» rule is pure, public, injected-clock and tested at 7h59m/8h00m, finished and running, midnight-spanning (F4); the day total follows the ticking clock; `JournalEntriesView.swift` is under the guard and exits 0; Core 208 and App 67 tests, guard tests and `swiftlint` are green (Behavior verification); the defects found in the running app (list width, arrow keys, system blue, contrast) were fixed and confirmed by the author (F8, F11).
- **Open items:** Story 3.4 ACs no longer match the shipped design (F2, F3, B1); on-screen results for 3-1, 3-3 and 3-4 are partly unrecorded and VoiceOver selection is unverified (F5, F10, B3); `epic-3` status not flipped (F1, B2); untested view glue and the growing view file before 4.3 (F6, B4); owed concept explanations (F15, B7).
- **Why not accepted:** declared AC2 and AC4 of Story 3.4 are unmet as written, AC3 has no screenshots, and VoiceOver behavior is unchecked. **Why not rejected:** no story is unfinished, no blocking finding stands, and the author reports that the Journal looks and works as wanted. A human decision can override this recorded verdict.

## Open questions

- **Q1 (resolved by the author, 2026-11-05).** The 3-4 design (fill `surface-selected`, no cue on a selected running row, fixed 400pt detail pane, Core additions) is confirmed as intended; B1 can rewrite the ACs to match it.
- **Q2 (resolved by the author, 2026-11-05).** The manual checks of 3-1 and 3-3 were done in the running app (author-reported, no per-item notes). B3 therefore reduces to recording that in `deferred-work.md` and the VoiceOver selection check (F10), which the author did not mention.
- **Q3 (carried from retro 2, Q1).** Move category-name matching (`CategoryResolver`) to Core's `PaletteParser`? The Journal did not need it, and Epic 4's popover and Epic 5 do not obviously need it either, so it may be closed as "not needed" unless the author wants the single copy.
- **Q4.** Dark theme is recorded as a future epic (`deferred-work.md`, after 3-2). Not evaluated by this retro.
