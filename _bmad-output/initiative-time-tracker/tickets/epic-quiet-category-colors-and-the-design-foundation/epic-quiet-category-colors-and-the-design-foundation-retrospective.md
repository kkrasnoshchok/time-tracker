---
epic: 1
date: 2026-11-02
verdict: accepted-with-open-items
criteria: declared
headless: false
---

# Epic 1 Retrospective: Quiet category colors and the design foundation

Verdict note: the recorded verdict is **accepted-with-open-items** (human override). The machine verdict was **rejected** only because `sprint-status.yaml` still lists four stories as `review`. Every spec file says `done`. The evidence does not show any unmet acceptance criterion. See Acceptance verdict for the override the human can apply.

## Epic summary

- **Epic:** 1, stories 1-1 to 1-6 (`_bmad-output/implementation-artifacts/spec-1-*.md`, `epic-1-context.md`).
- **Diff range:** `43697ff^..8067e1f` (8 commits, no merges). Inferred from the first story commit `43697ff` and the last `8067e1f`. Uncommitted working-tree changes at retro time (1-6 review patches: `scripts/test-check-tokens.sh`, fixture `token-layer-mixed/`, and edits to `spec-1-6`, `deferred-work.md`, `sprint-status.yaml`) are outside the range; I read them separately.
- **Unfinished stories per `detect-epic --epic 1`:** `1-2-semantic-design-tokens`, `1-3-primary-button-ghost-button-and-card`, `1-4-input-field-badge-and-error-strip`, `1-5-category-dot-and-token-tones-on-existing-dots` (all `review` in `sprint-status.yaml:34-37`; all `status: 'done'` in their spec files). The user chose to retro the epic as is (interactive confirmation, 2026-11-02).
- **Evidence inventory:**
  - Available: epic spec with story ACs (`_bmad-output/initiative-time-tracker/archive-v6/epics.md`, Epic 1 section), epic context, six story specs with Review Findings, `deferred-work.md`, sprint status, full git range.
  - Missing: session logs (not supplied, so process analysis rests on commits and spec Review Findings only). No previous retrospective and no `action_items` key in `sprint-status.yaml`. `git_evidence.py` reported `stories: []` for every commit because no commit subject names a story id, so per-story attribution comes from commit subjects and spec files instead.
  - Not run: `bmad-review` (the six stories each had their own multi-lens code review recorded in their specs). The diff-scope lenses were run inline, narrowed to story boundaries and the deferred items.

## Findings

Disposition key: fix now / defer / accept.

### Spec-to-implementation reconciliation

- **F1. Sprint status drifted from spec status.** `sprint-status.yaml:34-37` says `review` for 1-2..1-5, while `spec-1-2..1-5` have `status: 'done'`. The 1-6 review noted it and rejected it as "false" (`spec-1-6-token-guard-script.md`, Rejected list: "Spec `done` while sprint status says `review`"). It is true and it blocks the machine verdict. Disposition: **fix now** (A1). Prevention: the review step that sets a spec to `done` should also sync sprint status.
- **F2. Epic 1 ACs are met on the evidence.** Core is untouched (`git diff --stat 43697ff^..8067e1f -- Packages` is empty; only `project.yml` changed, +17 lines for the test target). App Swift Testing: 21 tests in 5 suites pass. Core: 187 tests pass. `swiftlint`: 0 violations in 73 files. `scripts/check-tokens.sh` exits 0 on the clean tree. `scripts/test-check-tokens.sh`: ALL TESTS PASSED. Gallery and base components exist in `App/Design/` (14 files, none over 92 lines). Disposition: accept.
- **F3. Story 1.6 AC "the list is documented in `CLAUDE.md` Commands" is met only partly.** `CLAUDE.md:31-32` and the paragraph under Commands name the script, the test script and `scripts/token-guard-paths.txt`. They do not say when to run the guard or what the exit codes mean (deferred in `deferred-work.md`, review of 1-6). Disposition: **fix now** (A2).

### Duplication map / pattern divergence

- **F4. The guard does not cover the epic's own mapping file.** `scripts/token-guard-paths.txt` lists only `App/Design`. `App/Support/CategoryTone.swift:16-17` keeps eight hex literals as mapping keys, and `deferred-work.md` (review of 1-1) said "the Story 1.6 guard script must migrate or allow-list `coreDefaults`". Nothing records which was chosen. The file is unguarded, not allow-listed. Disposition: **defer to Epic 2 start** with a decision (A3), since the choice is between a skip-by-name rule like `ColorToken.swift` and moving the hex keys into the token layer.
- **F5. Known bypasses in the guard.** Recorded in `deferred-work.md` (review of 1-6): `.green`, `.gray`, `.yellow`, `.purple`, implicit `.accentColor`, `Color(red:green:blue:)`, `0x` integers, 3- and 8-digit hex, `NSColor.red`, `.systemBlue`, `.font(.system(` split across lines. My scan of unmigrated code confirms they matter for the next epics: `App/Support/Color+Hex.swift:8,22` uses `.gray`, `App/Journal/JournalEntriesView.swift:152` uses `Color.accentColor`, `App/Palette/PaletteView.swift:45,118` uses `.system(size: 22)`, `Color.red`, `Color.orange`. `.gray` in `Color+Hex.swift` would pass the guard today. Disposition: **fix now before the first screen enters the list** (A3). Prevention: a guard is only as strong as its pattern list; widen it before each epic that adds screens, with a fixture seen failing first.
- **F6. No duplicated logic found.** Tone hexes live only in the token layer (`ColorToken.swift`); `CategoryTone.swift` keeps only the Core default hexes as mapping keys. Checked by grep over `App/`, not by script. Disposition: accept.

### God-class / size growth

- No file grew into a god-class. Largest sources by added lines (`git_evidence.py`): `App/Support/CategoryTone.swift` +122/-15 (107 lines now), `AppTests/DesignTokenTests.swift` +116, `App/Design/Buttons.swift` +92 (92 lines), `scripts/check-tokens.sh` +78. Largest files by size: `CategoryTone.swift` 107, `Buttons.swift` 92. Planning documents dominate churn (`epics.md` +715, `duna-reference.md`/`design.md` +470 each). Disposition: accept.

### Architecture delta

- Tokens and components were added under `App/Design/` and the mapping under `App/Support/`; Core was not touched, matching the stated departure from "logic in Core" (`epic-1-context.md`, Technical Decisions). No Core import cycle introduced (Core diff empty). Dependency graph derived from the changed file list only; no dependency tool was run. Disposition: accept.

### Diff-scope review (inline, narrowed)

- **F7. Six runtime behaviors were never observed.** All are open in `deferred-work.md` and rest on build, tests and grep only:
  1. `@ScaledMetric` in `TypeRoleModifier` may not scale on macOS (review of 1-2).
  2. Custom keyboard-focus ring on `.primary`/`.ghost` and whether the system ring still shows (review of 1-3).
  3. `InputField` placeholder color on macOS (review of 1-4).
  4. Parent `onTapGesture` in `InputField` vs caret, selection and double-click (review of 1-4).
  5. Tabbing into a real `InputField` (review of 1-4).
  6. Gallery and the three screens (Journal, popover, Palette) with the eight dots, never looked at on screen (review of 1-5), plus a test pinning `CategoryToken`'s 22% fraction and `surfaceCard` base.
  Disposition: **defer** to the first screen story that hosts a component (Story 2.1/2.2), as a manual verification step (A4). Prevention: a story whose AC is visual should carry a manual-check line that is ticked in the spec, not a deferred note.
- **F8. Boundary 1-3 / 1-4 / 1-5 shows no contradiction.** The three components all take tones and spacing from `ColorToken.swift`, `Spacing.swift` and `Typography.swift`; the guard reports no hit on `App/Design`. Disposition: accept.

### Process

- **F9. Commit subjects do not name stories.** `git_evidence.py` returned `stories: []` for all eight commits (`feat: add semantic design tokens…`, etc.). Per-story diffs can only be recovered by reading subjects. Disposition: **fix now** as a convention (A5): put the story id in the subject or a trailer.
- **F10. A planning commit sits inside the epic range.** `0e551b8 re-design stories 1 to 1.5` adds `epics.md` (+715), `DESIGN.md`, `EXPERIENCE.md` and the `explain-change` skill, after stories 1.1 to 1.5 had landed code. It is not a conventional commit message and mixes planning with a skill install. It also inflates range churn. Disposition: accept; prevention: keep planning commits separate from the implementation range.
- **F11. Review patches for 1-6 were left uncommitted.** `git status` shows `scripts/test-check-tokens.sh`, the `token-layer-mixed/` fixture and three artifact files modified or untracked after `8067e1f`. Disposition: **fix now** (A6): commit them.
- **F12. Review verdicts in specs were more accurate than the status updates.** Each story spec carries its Review Findings and Rejected lists, which is the strongest evidence in this epic. Wins: the 1-1 review hardened tests before closing (`cff0d1f`); the 1-6 review caught a skip-whole-directory risk and covered it with a fixture. Disposition: accept; keep.

## Behavior verification

Exercised: `scripts/check-tokens.sh` (exit 0 on the clean tree), `scripts/test-check-tokens.sh` (all pass), `swiftlint` (0 violations), `swift test --package-path Packages/TimeTrackerCore` (187 passed), `xcodegen generate` then `xcodebuild test -scheme TimeTracker -destination 'platform=macOS'` (Swift Testing: 21 tests in 5 suites passed; the XCTest summary line "Executed 0 tests" is expected because the target uses Swift Testing).

Not exercised: the app was not launched, so no on-screen behavior (F7) was observed in this retro.

## Previous-retro follow-through

Nothing to follow through on. This is the first retrospective: no earlier `epic-*-retro-*.md` exists, and `sprint-status.yaml` is readable but has no `action_items` key.

## Action items

All items are proposed for the author to apply; none was applied by this retro.

| id | Action | Owner | Kind |
|----|--------|-------|------|
| A1 | Set `1-2`, `1-3`, `1-4`, `1-5` to `done` in `sprint-status.yaml`, and make the step that marks a spec `done` update sprint status too | Vadym | Spec reconciliation |
| A2 | Add to `CLAUDE.md`: run `scripts/check-tokens.sh` before finishing any UI task (exit 0 clean, 1 violations, 2 usage error), run `scripts/test-check-tokens.sh` after changing the guard, and add `xcodebuild test -scheme TimeTracker -destination 'platform=macOS'` to Commands | Vadym | Remediation (edits agent-context file) |
| A3 | Before the first screen file enters `scripts/token-guard-paths.txt`: widen guard patterns (F5 list), fixture seen failing first; decide how `App/Support/CategoryTone.swift` is guarded (skip by name or move hex keys into the token layer) | Vadym | Remediation (small story) |
| A4 | In Stories 2.1/2.2, tick the six manual checks from F7 in the story spec, and add a test pinning the 22% tint and `surfaceCard` base of `CategoryToken` | Vadym | Remediation |
| A5 | Name the story id in every implementation commit subject (for example `feat(1-4): …`) so `git_evidence.py` can attribute commits | Vadym | Process |
| A6 | Commit the uncommitted 1-6 review patches and the artifact updates | Vadym | Remediation |

## Acceptance verdict

- **Criteria:** declared (story ACs and epic goal in `_bmad-output/initiative-time-tracker/archive-v6/epics.md`, Epic 1 section; constraints in `epic-1-context.md`).
- **Human override (2026-11-02): accepted-with-open-items.** Vadym overrode the machine verdict after seeing the pending-stories list; the sprint-status drift is tracked as A1 and the other open items as A2 to A6.
- **Machine verdict: rejected.** Evidence: `pending_stories` is non-empty (`1-2-semantic-design-tokens`, `1-3-primary-button-ghost-button-and-card`, `1-4-input-field-badge-and-error-strip`, `1-5-category-dot-and-token-tones-on-existing-dots`), so the rubric forces rejected.
- **What the evidence shows otherwise:** every story spec is `done` and reviewed, tests, guard and lint are green (F2), and the open items are deferred and tracked (F3 to F7, F11). On that evidence the epic reads as **accepted-with-open-items** once A1 is applied. The human override above is the recorded verdict.

## Open questions

- Should Epic 2 start with the guard-widening story (A3) or fold it into Story 2.4 ("Palette verification and guard")? Folding is later than the first screen entering the list, so the first screen would be unguarded in between.
- Is `CategoryTone.swift` meant to be guarded at all, or is it deliberately part of the data-mapping layer?
