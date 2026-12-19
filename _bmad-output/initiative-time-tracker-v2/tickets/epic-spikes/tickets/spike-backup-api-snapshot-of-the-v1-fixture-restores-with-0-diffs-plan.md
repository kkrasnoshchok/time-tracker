---
title: 'Spike 1.2 — Backup-API snapshot of the v1 fixture restores with 0 diffs'
type: feature
ticket: '2'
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
  - docs/testing.md
warnings: []
deferred: []
---

<intent-contract>

## Intent

**Traces:** E01A-REQ-09, E01A-REQ-10, E01A-REQ-11, E01A-REQ-12, E01A-REQ-13; INV-5, INV-7, INV-12, INV-17; OKR-4

**Problem:** E02's `StoreSnapshotter` needs a proven way to copy a v1 store with a non-empty WAL into one file that restores with every record and every tag link (AD-6, review H2).

**Approach:** Reference code in Core takes a snapshot of a fixture copy through the SQLite online backup API and through `VACUUM INTO`; a test-support drill copies the snapshot, opens the copy through `SchemaV1` and raw SQLite, and diffs counts, UUIDs, fields, tags and links against `expected.json`.

## Boundaries & Constraints

**Always:** INV-5 (the snapshot method is what E02 runs before any migration), INV-7 (0 UUID and field diffs), INV-12 (fixture copies only), INV-17 (tag names and entry–tag links present in the snapshot). Never a plain file copy. Source opened read-only. The snapshot file is never opened in place.

**Never:** manifest format, snapshot folder layout, hashing, `StoreSnapshotter` or `UpgradeVerifier` (E02 `arch-epic` and stories); touch the committed fixture.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E01A-REQ-10 | WAL-only entries | snapshot of a fixture copy with `-wal` | both WAL-only UUIDs present | drill lists missing UUID, fails |
| E01A-REQ-11 | Zero field diffs | snapshot by each method | `uuid_diffs=0`, `field_diffs=0`, counts equal | drill lists each differing UUID |
| E01A-REQ-12 | Tags kept | snapshot by each method | `tag_diffs=0`, `tag_link_diffs=0` | drill lists each differing tag/link |
| E01A-REQ-13 | Negative | one title edited in a snapshot | drill lists that UUID, `drill: FAIL` | — |
| E01A-REQ-09 | Single file, source untouched | snapshot run | target folder holds only `store.sqlite`; source `store.sqlite` and `-wal` bytes unchanged | target exists → `SnapshotError.targetExists`; missing source → error, no target |
| INV-5 | After checkpoint | fixture copy after `wal_checkpoint(TRUNCATE)` | drill passes | — |

</intent-contract>

## Code Map

- `Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/Support/V1Fixture.swift`, `TempDirectory.swift`, `SQLiteProbe.swift` -- from spike 1.1; reuse.
- `Packages/TimeTrackerCore/Sources/TimeTrackerCore/Schema/SchemaV1.swift` -- open the restored copy.
- Core Data join table for tags is `Z_2ENTRIES (Z_2TAGS → ZTAG.Z_PK, Z_3ENTRIES → ZTIMEENTRY.Z_PK)`; UUIDs are 16-byte blobs.

## Tasks & Acceptance

**Execution:**
- [x] `Packages/TimeTrackerCore/Sources/TimeTrackerCore/Upgrade/SQLiteSnapshot.swift` -- `backup(from:to:)`, `vacuumInto(from:to:)`, `SnapshotError` -- reference for E02.
- [x] `Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/Support/SnapshotDrill.swift` -- drill + report lines.
- [x] `Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/SQLiteSnapshotTests.swift` -- matrix rows for both methods.

**Acceptance Criteria:**
- E01A-REQ-09: The spike Notes shall compare both candidates and name the chosen one.

## Implementation Notes

- Implemented in the main session (see spike 1.1 plan for the reason); orchestrator overrides: no commits, dirty tree accepted.

## Review Triage Log

### 2026-12-16 — Review pass
- verdicts: 10 findings — high 0, medium 6, low 4, false 0, maybe-false 0
- findings:
  - `[medium]` `[patch]` no candidate comparison or chosen method — comparison and recommendation (`VACUUM INTO`) in the spike Notes and a Decision line in the epic.
  - `[medium]` `[patch]` drill did not list WAL-only UUIDs as present — `wal-only entry present:` lines and test `drillListsEveryWALOnlyEntryAsPresent`.
  - `[medium]` `[patch]` only the field-diff failure path tested — parameterized negative test over edited title, deleted WAL-only entry, renamed tag, dropped link.
  - `[low]` `[patch]` some rows tested with one method only — checkpoint, missing source and failure tests run for both methods.
  - `[low]` `[patch]` checkpoint precondition not asserted — test asserts WAL size 0 after `wal_checkpoint(TRUNCATE)`.
  - `[medium]` `[patch]` negative test edited the snapshot in place — edits a copy now, probe closed before the drill.
  - `[low]` `[patch]` whole-second time comparison — bit-exact now.
  - `[low]` `[patch]` drill could trap on duplicate UUIDs or mis-pair tag names — single `SELECT ZID, ZNAME` query, no `uniqueKeysWithValues`; malformed rows render as `?`.
  - `[medium]` `[patch]` failed snapshot left a partial target that blocks retries — `removePartial` on every failure path; tests `failedSnapshotLeavesNoPartialTarget`, `snapshotIntoAMissingFolderFailsAndCanBeRetried`.
  - `[medium]` `[defer]` manual mutation log for `Upgrade/` belongs in `docs/testing.md`, outside this run's write scope — three manual mutations recorded in the spike Notes.

## Verification

**Commands:**
- `swift test --package-path Packages/TimeTrackerCore --filter SQLiteSnapshot` -- expected: green; drill lines printed
- `swift test --package-path Packages/TimeTrackerCore` -- expected: all green
- `swiftlint` -- expected: 0 violations

## Auto Run Result

Status: built
- Summary: reference snapshot code (backup API and `VACUUM INTO`), drill with diff report, positive, negative and failure tests. Recommendation: `VACUUM INTO`.
- Files: `Upgrade/SQLiteSnapshot.swift`, `Tests/.../Support/SnapshotDrill.swift`, `Tests/.../Support/SQLiteProbe.swift` (id/text rows), `Tests/.../SQLiteSnapshotTests.swift`.
- Review: 9 patched, 1 deferred, 0 rejected.
- Follow-up review recommended: false (no high finding; mediums are test and reporting gaps now covered).
- Verification: `swift test --filter SQLiteSnapshot` and the full Core suite green; `swiftlint` 0 violations; manual mutations M1–M3 each fail a test.
- Not committed: orchestrator instruction for this run.
- Residual risk: AD-6 names the backup API; switching to `VACUUM INTO` needs the author's sign-off.
