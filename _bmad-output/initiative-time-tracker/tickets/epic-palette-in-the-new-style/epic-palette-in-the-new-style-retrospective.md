---
epic: 2
date: 2026-11-04
verdict: accepted-with-open-items
criteria: declared
headless: false
---

# Epic 2 Retrospective: Palette in the new style

## Epic summary

- **Epic:** 2, stories 2-1 to 2-4 (`spec-2-1-…` to `spec-2-4-…`, `epic-2-context.md`, ACs in `_bmad-output/initiative-time-tracker/archive-v6/epics.md`, Epic 2 section).
- **Diff range:** `83a143b..f648064` (`83a143b` is the parent of the first story commit `869769e`). 12 commits, no merges, every subject names its story (`git_evidence.py` attributes all 12: 2-1 ×3, 2-2 ×4, 2-3 ×2, 2-4 ×3).
- **Unfinished stories per `detect-epic --epic 2`:** none (`pending_stories: []`, `story_count: 4`, all four `done` in `sprint-status.yaml`). Note: `epic-2` itself is still `in-progress` in `sprint-status.yaml` (see F1).
- **Evidence inventory:**
  - Available: epic context, four story specs with Review Findings and triage logs, `deferred-work.md`, `sprint-status.yaml`, epic ACs in `epics.md`, the previous retro (`epic-1-retro-2026-11-02.md`), full git range.
  - Missing: session logs (not supplied; process analysis rests on commits and spec text). Screenshots for Story 2.4 AC1 (none exist anywhere in the repo or specs).
  - Not run: `bmad-review` (each story already had a four-layer review recorded in its spec; the diff-scope lenses here were run inline over the story boundaries and deferred items). Delegated aggregate scripts: none; views derived inline from `git_evidence.py`, `wc` and grep.

## Findings

Disposition key: fix now / defer / accept.

### Spec-to-implementation reconciliation

- **F1. Sprint status lags the epic.** `sprint-status.yaml` has `epic-2: in-progress` although `2-1..2-4` are `done` (`development_status`, epic-2 block). Epic 1 had the same drift (retro 1, F1) and A1 fixed the story keys, not the epic key. Disposition: **fix now** (A3). Prevention: the step that closes the last story should flip the epic key.
- **F2. Story 2.4 AC1 is not met as written.** AC1 requires screenshots of idle, typing, running and prompt states (`epics.md`, Story 2.4). The spec records none: "the ticks rest on that statement only" (`spec-2-4-…md`, Author confirmation). The review chose to relabel the section "author-reported" rather than get evidence (`spec-2-4-…md`, Review Findings, Decision). Disposition: **fix now** (A1): attach screenshots or one-line results per item, or amend the AC to say author-reported. Prevention: a story that hands manual checks to the author should ask for one line per item at the moment the author reports.
- **F3. The rest of Epic 2 matches its ACs on the evidence.**
  - 2.1: opaque `surfaceCard` panel, `Radius.panel`, palette hairline ring, 60pt field, no material or shadow (`App/Palette/PaletteView.swift:30-64`; `Space.paletteFieldHeight == 60` pinned in `DesignTokenTests`).
  - 2.2: `CategoryResolver` (58 lines) with 155 lines of tests seen failing first; `viewModel.input` stays the source of truth.
  - 2.3: `PaletteSelection` (29 lines) + 94 lines of tests; `Radius.row` 10 and `Space.suggestionRowHeight` 40 pinned; prompts via `ErrorStrip`; `PalettePanel` uses no show/hide animation (`PalettePanelTests`).
  - 2.4: `App/Palette` in `scripts/token-guard-paths.txt` (tail of file), guard exit 0.
  - Core untouched: `git diff --stat 83a143b..f648064 -- Packages` is empty.
  Disposition: accept.
- **F4. Accepted deviation: first-word resolution and selection logic live in `App/`, not Core.** CLAUDE.md says all logic lives in `Packages/TimeTrackerCore`; the epic constraint explicitly allowed an `App/` resolver because Core's `PaletteViewModel` exposes only `input` and `items` (`epic-2-context.md`, Requirements). The 2.2 review recorded the move to Core as "a Story 2.4+ design call" and nobody took it (`spec-2-2-…md`, Rejected). Disposition: **accept** for now, raise as an open question (Q1).
- **F5. Four frozen specs describe the work slightly differently than the diff.** 2.1 says "Changed only `PaletteView.swift`" but `PalettePanel` and `PaletteController` also changed (`bce4581`); 2.2's frozen Approach names `onKeyPress` for Backspace, replaced by the invisible-anchor fix (`5881471`); 2.3 lists `PaletteController.swift` as changed but it was not. The reviews rejected these because the fix edits a frozen block. Disposition: accept (the commits are the record).

### Duplication map / pattern divergence

- **F6. Tag-muting logic is a static function inside the view.** `PaletteView.mutingTags(in:)` is tested from `AppTests/CategoryResolverTests.swift:73` but lives in `PaletteView.swift`, while the other pure helpers (`CategoryResolver`, `PaletteSelection`) got their own files. Divergent placement; Epic 3's Journal rows may want the same muting. Disposition: **defer** (A5).
- **F7. Guard gaps remain.** `.fontWeight(.light)` on the magnifier is an author-approved exception to the 400/500 rule (`spec-2-1-…md`, Decision) that no guard pattern could see, and the 2.4 review deferred `Color.white`/`.black`, `NSFont`, `Font.custom`, `.system(.title)` (`deferred-work.md`, review of 2-4). `grep` over `App/Palette` finds none today. Disposition: **defer** until Epic 3 adds screens (A4); same lesson as epic 1 A3 (widen before the next screens enter the list).
- No duplicated logic found between stories: tones and spacing come from `App/Design` (`Color.textPrimary`, `surfaceCard`, `surfaceCanvas`, `Radius.*`, `Space.*`); `grep` finds no `Date()` and no hex in `App/Palette`.

### God-class / size growth

- `App/Palette/PaletteView.swift` is the churn leader: +223/-87 over 8 of 12 commits, now 267 lines (`git_evidence.py`, `wc -l`). It holds the panel shell, input row, token layer, tag muting, running row, suggestion rows, prompts and submit logic. Not a god class yet, but every Palette story touched it and Epic 3/4 will copy its patterns. Disposition: **defer** with F6 (A5): split rows/prompts into subviews before the next epic edits it.
- Other files stay small: `CategoryResolver` 58, `PalettePanel` 46, `PaletteController` 33, `PaletteSelection` 29.

### Architecture delta

- New `App/Palette` pure helpers and four test files; `App/Design/Spacing.swift` gained `Radius.row` and `Space.suggestionRowHeight`. No Core change, no new cross-module dependency (derived from the changed file list; no dependency tool was run). Disposition: accept.

### Diff-scope review (inline, narrowed)

- **F8. The one real bug of the epic was found by the author, not by review or tests.** Backspace never removed the token because the `TextField` consumes Backspace, so `onKeyPress(.delete)` never fired (`spec-2-2-…md`, Post-review fix; fix `5881471`). Three review layers and the unit tests could not see it; it needed the running app. Disposition: accept (fixed), process lesson (A6): for behavior that depends on the text field or key handling, schedule the manual run before the review, not after.
- **F9. Deferred items closed only on the author's word, and `deferred-work.md` does not show it.** The 2.1/2.2/2.4 deferred items (hotkey race, dark-mode caret, stale `TextSelection`, VoiceOver, tag drift, leading whitespace) are ticked in the 2.4 checklist, but `deferred-work.md` still lists them as open and has no "Resolved in epic 2" block (it has one for epic 1: line 56). Disposition: **fix now** (A2).
- **F10. Swift-concept explanations are owed.** Epic ACs for 2.2 and 2.3 and the CLAUDE.md rule require TypeScript/React analogies for `@Bindable`, `@FocusState`, `onKeyPress`, `@ViewBuilder`, `accessibilityReduceMotion`, `NSHostingView`. The specs say "explained afterwards" and no artifact records it; the 2.4 review rejected the point as outside the story. No evidence found that it happened. Disposition: **fix now** (A7): run `explain-change` over the range.

### Process

- **F11. Retro 1 follow-through worked.** Commit subjects name stories (A5, 12/12). Review findings were applied or deferred with reasons. The token guard was run and passed before every close.
- **F12. TDD slips, both disclosed.** `mutingTags` tests were written after the code (`spec-2-2-…md`, Implementation Notes: "not seen failing first"); the 2.1 restyle shipped with no new test until the review added `PalettePanelTests` for close-on-focus-loss. Disposition: accept; both are recorded, and the review closed the gap in 2.1.
- **F13. Two stories were built without any review subagent** (2.1 and 2.2 notes: "diff was read by hand"), and review ran later in a fresh pass. Review caught real issues each time (2.2: anchor skipped in `mutingTags`, caret offset; 2.3: Tab ignoring highlight, untitled-entry duplication). Disposition: accept.

## Behavior verification

Exercised by this retro:
- `scripts/check-tokens.sh`: exit 0 (guard lists `App/Design`, `App/Palette`).
- `scripts/test-check-tokens.sh`: ALL TESTS PASSED.
- `swiftlint`: 0 violations in 75 files.
- `swift test --package-path Packages/TimeTrackerCore`: 187 tests in 17 suites passed.
- `xcodegen generate` + `xcodebuild test -scheme TimeTracker -destination 'platform=macOS'`: 62 tests in 11 suites passed, `** TEST SUCCEEDED **` (the `linkd.autoShortcut` connection lines in the output are system noise, not test failures).

Not exercised by this retro: the running Palette (the global hotkey, VoiceOver, system dark mode and screenshots cannot be driven from this environment). Every on-screen result in Epic 2 is **author-reported** (`spec-2-2-…md` post-review confirmation for token, tags and Backspace; `spec-2-4-…md` Author confirmation for the full checklist), without screenshots or per-item notes.

## Previous-retro follow-through

Source: `action_items` in `sprint-status.yaml` (readable; six entries, all from epic 1, all already `done`). Nothing is outstanding, so no status transition is proposed. Evidence that they landed:

- `epic-1-retro-item-5-a5-name-the-story-id-in-every-implementa`: landed, all 12 epic 2 commit subjects name a story (`git_evidence.py` output above).
- `epic-1-retro-item-3-a3-before-the-first-screen-enters-token`: landed, `scripts/token-guard-paths.txt` lists `App/Palette` with the widened patterns and `CategoryTone.swift` deliberately unlisted (comment in the file); `test-check-tokens.sh` passes.
- `epic-1-retro-item-4-a4-in-stories-2-1-2-2-tick-the-six-defer`: landed on the author's word only (`spec-2-4-…md` checklist "2.1 leftovers"); `CategoryTokenTests` pin the 22% tint (retro 1 notes it in `deferred-work.md`).
- `epic-1-retro-item-1-…`, `…-2-…`, `…-6-…`: no new evidence needed; already `done`, and `CLAUDE.md` carries the guard rule and the `xcodebuild test` command; working tree was clean at retro start.

## Action items

All items are proposed for the author; none was applied by this retro.

| id | Action | Owner | Kind |
|----|--------|-------|------|
| A1 | Story 2.4: attach screenshots of idle, typing, running and prompt states, or one-line results per checklist item, or amend AC1 to say the evidence is author-reported (F2). Going forward, ask for one line per item when the author reports a manual check | Vadym | Spec reconciliation / process |
| A2 | Add a "Resolved in epic 2 retrospective" block to `deferred-work.md` closing the 2.1, 2.2 and 2.4 manual items (author-reported 2026-11-04), keeping the guard-gap item open (F9) | Vadym | Remediation |
| A3 | Set `epic-2` to `done` in `sprint-status.yaml` and make the step that closes the last story flip the epic key (F1) | Vadym | Spec reconciliation |
| A4 | Before Epic 3 screens enter `scripts/token-guard-paths.txt`: add `Color.white`/`.black`, `NSFont`, `Font.custom`, `.system(.title)`-style fonts, and a weight check for `.fontWeight(.light)` with fixtures seen failing first (F7) | Vadym | Remediation (small story) |
| A5 | Before Epic 3/4 reuse Palette patterns: move `mutingTags` out of `PaletteView` into a pure helper next to `CategoryResolver`, and split rows and prompts into subviews so `PaletteView.swift` shrinks (F6, size growth) | Vadym | Remediation |
| A6 | Process: for stories that depend on text-field or key handling, run the manual check in the running app before the code review, not after (F8) | Vadym | Process |
| A7 | Run `explain-change` over `83a143b..f648064` to deliver the owed Swift-concept explanations for 2.1–2.3 (F10) | Vadym | Process |

## Acceptance verdict

- **Criteria:** declared (Epic 2 section of `_bmad-output/initiative-time-tracker/archive-v6/epics.md`, constraints in `epic-2-context.md`).
- **Verdict: accepted-with-open-items.**
- **Evidence for acceptance:** all four stories `done`; `pending_stories` empty; Core untouched; 62 App tests, 187 Core tests, guard, guard tests and `swiftlint` green (Behavior verification); each story's ACs map to code and tests (F3); the only functional defect found (Backspace) was fixed and confirmed by the author (F8).
- **Open items:** Story 2.4 AC1 screenshots absent and all on-screen checks author-reported (F2, A1); `deferred-work.md` and `epic-2` status not yet reconciled (F1, F9); owed concept explanations (F10); guard gaps and `PaletteView` growth tracked for before Epic 3 (F6, F7).
- **Why not accepted:** one declared AC (screenshots) is unmet as written and the verification of everything visual rests on a single chat statement. **Why not rejected:** no story is unfinished, no blocking finding stands, and the author reports that every checklist item works. A human decision can override this recorded verdict.

## Open questions

- **Q1.** Should the first-word resolution (`CategoryResolver`) and `PaletteSelection` move to Core, given CLAUDE.md's "all logic in Core"? The Palette is the only user today; Epic 3/4 may need the same resolver for the Journal and popover, which would settle it.
- **Q2 (resolved by the author, 2026-11-04).** An author-reported tick is enough evidence for visual ACs in later epics; screenshots are not mandatory. A1 therefore reduces to amending Story 2.4 AC1 to say the evidence is author-reported.
- **Q1 note (reviewer opinion, undecided by the author).** Move the category-name matching into Core's `PaletteParser` (it already has its own copy of the rule, and the two have diverged on leading whitespace); keep UI-bound helpers and `PaletteSelection` in `App/`. Do it when Epic 3/4 needs the resolver, not before.
