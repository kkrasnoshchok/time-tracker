---
title: 'CI runner verdict and one-command local check sequence'
type: chore
ticket: '5'
created: '2026-12-16'
status: built
baseline_revision: '72c575979515e8d48803b7f8efd6247d002789f3'
route: full
route_source: auto
risk: low
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 0
followup_review_recommended: false
context: [_bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md, docs/testing.md, project.yml, CLAUDE.md]
warnings: []
deferred: []
---

<intent-contract>

## Intent

**Traces:** E01A-REQ-27, E01A-REQ-28, E01A-REQ-29, INV-12

**Problem:** E07 waits for a CI verdict; until then the arch-spine check sequence (lint, token guard + its tests, `swift test`, coverage, XcodeGen, build, AppTests) is several manual commands.

**Approach:** One script `scripts/ci-local.sh` runs the sequence fail-fast with per-step timing; a shell test proves its contract; the runner verdict (public sources, dated) is written to `docs/v2/ci-verdict.md`.

## Boundaries & Constraints

**Always:** INV-12: no path under `~/Library/Application Support/TimeTracker/` in the script. Generated artifacts (xcodeproj, DerivedData, SwiftPM scratch) go to a build dir outside tracked files, default `${CI_LOCAL_BUILD_DIR:-/tmp/tt-ci-local}`; the script never writes the repo's `TimeTracker.xcodeproj`. Bash 3.2 compatible (macOS default). Existing scripts in `scripts/` stay unchanged.

**Never:** Touch `App/`, `Packages/` sources, `TimeTracker.xcodeproj`, `project.yml`, root `tickets.toml`, the initiative file. No commit, push, branch switch. No drill step (joins in E02). No workflow file for CI (verdict only).

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E01A-REQ-28 | Happy path | clean checkout, `scripts/ci-local.sh` | 7+ steps run in order, summary table with seconds, exit 0 | none |
| E01A-REQ-28 | Step fails | stub `swiftlint` exits 1 | later steps do not run, exit 1, failing step named | exit 1 |
| E01A-REQ-28 | Bad flag | `--bogus` | usage on stderr, exit 2 | exit 2 |
| E01A-REQ-28 | Dry run | `--dry-run` | prints step list only, runs nothing, exit 0 | none |
| INV-12 | Live store path | script text | contains no `Application Support/TimeTracker` | test fails |

</intent-contract>

## Code Map

- `scripts/check-tokens.sh`, `scripts/test-check-tokens.sh` -- existing guard and its fixture tests (exit 0 clean, 1 violations, 2 usage); call, do not edit.
- `scripts/coverage.sh` -- runs `swift test --enable-code-coverage` with default `.build`, threshold 90; call, do not edit.
- `project.yml` -- XcodeGen spec; scheme `TimeTracker` (tests target `TimeTrackerTests`, sources `AppTests`); `xcodegen generate --spec project.yml --project <dir>` writes the xcodeproj into `<dir>`.
- `.swiftlint.yml` -- lint config; run `swiftlint --strict`.
- `docs/testing.md` -- human doc of the same commands (do not edit; reference from verdict note).

## Tasks & Acceptance

**Execution:**
- [x] `scripts/test-ci-local.sh` -- write FIRST, see it FAIL (script missing), then green; PATH-stub tests for the matrix rows -- TDD per CLAUDE.md
- [x] `scripts/ci-local.sh` -- implement: steps `lint`, `token-guard`, `token-guard-tests`, `core-tests`, `coverage`, `xcodegen`, `build`, `app-tests`; flags `--dry-run`, `--only <step>`, `--help`; xcodebuild uses `-derivedDataPath "$BUILD_DIR/dd"` and `-project "$BUILD_DIR/xcodegen/TimeTracker.xcodeproj"`; per-step seconds and total in the final table
- [x] `docs/v2/ci-verdict.md` -- English note: how to run, step list, measured duration (from a real run on a clean `git archive HEAD` export), expected hosted-runner cost estimate; leave the runner section to the orchestrator (do not write sources; the orchestrator adds them)

**Acceptance Criteria:**
- E01A-REQ-28: WHEN `scripts/ci-local.sh` runs on a clean export of HEAD, the script shall exit 0 and print per-step seconds.
- E01A-REQ-28: IF a step fails, THEN the script shall stop and exit non-zero naming that step.
- INV-12: The script shall not mention `Application Support/TimeTracker`; `scripts/test-ci-local.sh` shall assert it.

## Implementation Notes

- Route full: implementer subagent wrote `scripts/test-ci-local.sh` first (red: script missing), then `scripts/ci-local.sh` and `docs/v2/ci-verdict.md`. The orchestrator added the runner verdict (dated public sources) and the live store guard.
- Surprise: `TimeTrackerTests` is app-hosted, so `xcodebuild test` launches the real app, which opens the live store (INV-12). The first two runs on the author's Mac did so (file times 18:23 and 18:32 on 2026-12-16). Fix in the script: `TEST_RUNNER_CFFIXED_USER_HOME` redirect (plain `HOME` is ignored by Foundation) and a loud failure when no `store.sqlite` appears under the redirected home; final run left the live store files untouched.
- Deviation from the BMAD finalize step: no commit (the delegating instruction forbids committing), and the working tree was not clean at the start (other threads' files); the run used `git archive HEAD` exports for verification.
- Files: `scripts/ci-local.sh`, `scripts/test-ci-local.sh`, `docs/v2/ci-verdict.md`, epic Notes lines.
## Plan Change Log

## Review Triage Log

### 2026-12-16 — Review pass
- verdicts: 7 findings — high 0, medium 2, low 4, false 1, maybe-false 0
- findings:
  - `[medium]` `[patch]` live-store guard checked only that `home/Library` exists — now requires a `store.sqlite` under it; stub test with a Library but no store fails the step.
  - `[low]` `[reject]` dry-run/`--only` "runs nothing" checked only for stubbed tools — the skip is a `continue` before execution; not worth extra stubs.
  - `[low]` `[patch]` weak step-order assertion and vacuous `expect_absent` — order now compares the exact `==>` list; vacuous check removed.
  - `[low]` `[reject]` tests not hermetic (real token guard and coverage) — stated design choice in the test header.
  - `[medium]` `[patch]` relative `CI_LOCAL_BUILD_DIR` landed inside the repo — made absolute against the caller's directory; test added.
  - `[false]` `[reject]` runner section written despite plan boundary — the orchestrator (not the implementer) wrote it, as the plan says.
  - `[low]` `[patch]` "Nothing was deleted or reset" overstated — reworded; mtimes cannot show content changes.

## Design Notes

Step table as arrays of `name|command` evaluated with `bash -c`; run each in the repo root; output of passing steps goes to `$BUILD_DIR/logs/<n>-<name>.log` and is shown only on failure (keeps output short, like `--silent` in npm).

## Verification

**Commands:**
- `bash scripts/test-ci-local.sh` -- expected: all assertions pass, exit 0
- `rm -rf /tmp/tt-s2-clean && mkdir /tmp/tt-s2-clean && git archive HEAD | tar -x -C /tmp/tt-s2-clean && cp scripts/ci-local.sh scripts/test-ci-local.sh /tmp/tt-s2-clean/scripts/ && cd /tmp/tt-s2-clean && CI_LOCAL_BUILD_DIR=/tmp/tt-s2-dd scripts/ci-local.sh` -- expected: exit 0, summary table

## Auto Run Result

Status: built

- Summary: one-command local check sequence (`lint`, `token-guard`, `token-guard-tests`, `core-tests`, `coverage`, `xcodegen`, `build`, `app-tests`), its shell tests, and the runner verdict note.
- Files: `scripts/ci-local.sh`, `scripts/test-ci-local.sh`, `docs/v2/ci-verdict.md` (all new, uncommitted).
- Review: 7 findings, 3 patched plus 1 doc patch, 3 rejected (see triage log); nothing deferred.
- Follow-up review recommended: false.
- Verification: `bash scripts/test-ci-local.sh` ALL TESTS PASSED; `scripts/ci-local.sh` on a clean `git archive HEAD` export with an empty build dir exited 0 in 55 s; live store files kept their times.
- Residual risks: two early runs opened the live store before the guard (author should check data once); hosted-runner cost is an estimate; `coverage.sh` keeps writing `.build` in the package; Author sign-off: PENDING (Vadim).
