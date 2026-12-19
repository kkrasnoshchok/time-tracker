---
title: 'Spike 1.1 — v1 fixture opens through the exact SchemaV1'
type: feature
ticket: '1'
created: '2026-12-16'
status: built
baseline_revision: '72c575979515e8d48803b7f8efd6247d002789f3'
route: full
route_source: auto
risk: high
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 0
followup_review_recommended: false
context:
  - _bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md
  - Packages/TimeTrackerCore/Sources/TimeTrackerCore/Store/Models.swift
  - docs/testing.md
warnings: []
deferred: []
---

<intent-contract>

## Intent

**Traces:** E01A-REQ-01, E01A-REQ-02, E01A-REQ-03, E01A-REQ-04, E01A-REQ-05, E01A-REQ-06, E01A-REQ-07, E01A-REQ-08; INV-4, INV-7, INV-12, INV-13

**Problem:** E02 cannot choose between one lightweight V1 → V2 stage and the raw-SQLite converter (OQ-4) until we know whether an exact `SchemaV1` copy opens the unversioned v1 store by checksum, and S2/S3 need a real v1 disk fixture.

**Approach:** A small generator package, run only inside a `v1-0.1.1` worktree against v1 `TimeStore`, writes a disk fixture with a non-empty WAL plus `expected.json`; Core gets a frozen `SchemaV1` and fixture-tier tests that copy the fixture, compare store metadata with the `SchemaV1` model and open it through `SchemaV1`.

## Boundaries & Constraints

**Always:** INV-4 (UTC instants in `expected.json`), INV-7 (UUIDs, times, titles, notes, category links, raw `colorHex` read back unchanged), INV-12 (synthetic data only, live store untouched), INV-13 (`SchemaV1` keeps defaults, optional relationships, no `.unique`). `SchemaV1` is a byte-for-byte copy of v1 `Models.swift` (`Tag` included) with `Schema.Version(1, 0, 0)`. Tests open only temporary copies of the committed fixture.

**Never:** change v1 `Models.swift`, `TimeStore` behaviour or the live store; regenerate the fixture from v2 code (AD-18); add `SchemaV2`, migration plan or bootstrap (E02 stories); edit `.swiftlint.yml`, `project.yml`, root `tickets.toml` or the initiative file.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E01A-REQ-02 | Fixture kinds | `expected.json` | ≥1 running entry, entry without category, tagged entry, overlapping pair, Unicode text, long note (≥ 2 000 chars) | test fails naming the missing kind |
| E01A-REQ-03 | WAL-only entry | `store.sqlite` copied without `-wal` | WAL-only UUID absent; with `-wal` present | test fails |
| E01A-REQ-05 | Checksum verdict | metadata of a fixture copy vs `SchemaV1` model | prints `match` or `mismatch` with both hash sets; runs twice on fresh copies with the same verdict | — |
| INV-7 | Open through SchemaV1 | fixture copy opened by `ModelContainer(SchemaV1)` | every UUID, time, title, note, category link, colorHex, tag name and entry–tag link equals `expected.json` | test lists differing records |
| E01A-REQ-07 | Version detection | fixture copy, in-memory store of current models | metadata check says "v1" for the fixture | — |
| E01A-REQ-08 | Copies only | after tests | committed fixture bytes unchanged (`git status` clean for `Fixtures/v1`) | — |

</intent-contract>

## Code Map

- `Packages/TimeTrackerCore/Sources/TimeTrackerCore/Store/Models.swift` -- v1 models; source of the byte-for-byte copy; read only.
- `Packages/TimeTrackerCore/Sources/TimeTrackerCore/Store/TimeStore*.swift` -- v1 writer the generator calls (inside the worktree only).
- `Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/Support/TestSupport.swift` -- `TestTimeProvider`, reference day; add temp-dir helper next to it.
- `/tmp/tt-v1-wt` -- detached worktree at tag `v1-0.1.1` (`e57d65d`).

## Tasks & Acceptance

**Execution:**
- [x] `Packages/V1FixtureGenerator/` -- standalone package (`Package.swift` path-depends on `../TimeTrackerCore`) plus `generate.sh` that copies it into a `v1-0.1.1` worktree, runs it there and copies the four fixture files back -- AD-18: fixture written by real v1 code.
- [x] `Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/Fixtures/v1/` -- `store.sqlite`, `-wal`, `-shm`, `expected.json` (resources via `Package.swift` `resources: [.copy("Fixtures")]`) -- lasting output.
- [x] `Packages/TimeTrackerCore/Sources/TimeTrackerCore/Schema/SchemaV1.swift` -- frozen copy -- AD-2.
- [x] `Packages/TimeTrackerCore/Sources/TimeTrackerCore/Schema/StoreVersion.swift` -- metadata-based detection helper -- REQ-07.
- [x] `Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/Support/TempDirectory.swift`, `V1Fixture.swift` -- temp copy + expected.json decoding, reused by S2/S3.
- [x] `Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/V1FixtureTests.swift` -- matrix rows.

**Acceptance Criteria:**
- E01A-REQ-05: WHEN the fixture tests run, the suite shall print the checksum verdict with both hash sets.
- E01A-REQ-07: The spike shall record the detection method as a `Decision:` line in the epic Notes.

## Implementation Notes

- Route full by size (~400 lines incl. fixture JSON), implemented in the main session: the spike verdict depends on first-hand observation of SwiftData/SQLite behaviour; review runs in an independent subagent.
- Orchestrator overrides for this run (2026-12-16): no commits, dirty tree accepted (parallel threads), `plan_checkpoint` passed through because the author approved the slicing and order.

- Deviation from Code Map: the detection helper is `Schema/StoreMetadata.swift` (`SchemaCompatibility`), not `StoreVersion.swift`.

## Review Triage Log

### 2026-12-16 — Review pass
- verdicts: 9 findings — high 1, medium 3, low 4, false 0, maybe-false 0 (one finding about missing Decision lines is process, counted medium)
- findings:
  - `[high]` `[patch]` checkpoint by a second connection moved nothing; `store.sqlite` was empty, `walOnlyEntryIds` wrong — generator rewritten into two phases (phase 1 container closes → SQLite checkpoint on close), self-check of the split, test now asserts the main file holds exactly the non-WAL entries.
  - `[medium]` `[patch]` Decision lines and spike Notes missing — added to the epic Notes and the spike file.
  - `[low]` `[patch]` orphan entry comment misdescribed v1 — comment rewritten; deviation recorded in the spike Notes.
  - `[medium]` `[patch]` verdict computed only from metadata, never through a migration plan — added `opensThroughAMigrationPlanStartingAtSchemaV1`.
  - `[low]` `[reject]` Code Map named `StoreVersion.swift`, shipped `StoreMetadata.swift` — naming only; recorded in Implementation Notes. Live-file vs copy question settled in the Decision line (read on a snapshot or copy).
  - `[medium]` `[defer]` AD-18 manual mutation log belongs in `docs/testing.md`, outside this run's write scope — mutation results recorded in the spike Notes; error path `unreadable` now tested (`metadataOfAMissingFileIsUnreadable`).
  - `[low]` `[patch]` `generate.sh` did not check a reused worktree for local changes and left a created worktree on failure — `status --porcelain` guard and cleanup trap added.
  - `[low]` `[patch]` times compared at whole seconds — compared bit-exact now.
  - `[low]` `[reject]` `TempDirectory` lifetime under optimisation — tests build in debug, where locals live to scope end; fix would add `withExtendedLifetime` clutter to every test.

## Verification

**Commands:**
- `swift test --package-path Packages/TimeTrackerCore --filter V1Fixture` -- expected: green, verdict printed
- `swift test --package-path Packages/TimeTrackerCore` -- expected: all green
- `swiftlint` -- expected: 0 violations
- `git status --short Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/Fixtures` -- expected: only the new untracked folder, no modification after a test run

## Auto Run Result

Status: built
- Summary: v1 fixture from tag `v1-0.1.1`, frozen `SchemaV1`, metadata-based version detection, fixture-tier tests. OQ-4 verdict: match.
- Files: `Packages/V1FixtureGenerator/*` (generator + script), `Schema/SchemaV1.swift`, `Schema/StoreMetadata.swift`, `Package.swift` (fixture resources), `Tests/.../Fixtures/v1/*`, `Tests/.../Support/{TempDirectory,TestTags,V1Fixture,SQLiteProbe}.swift`, `Tests/.../V1FixtureTests.swift`.
- Review: 7 patched, 1 deferred (mutation log in docs/testing.md), 2 rejected (see triage).
- Follow-up review recommended: false (the one high patch is covered by the strengthened WAL test and the generator self-check).
- Verification: `swift test --package-path Packages/TimeTrackerCore` 223+ tests green; `swiftlint` 0 violations; fixture md5 unchanged after the suite.
- Not committed: orchestrator instruction for this run (no commits, parallel threads on the same tree).
- Residual risk: the author has not signed the verdict.
