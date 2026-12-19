---
id: 2
type: spike
title: "Backup-API snapshot of the v1 fixture restores with 0 diffs, tags included"
parent: epic-spikes
covers: [E01A-REQ-09, E01A-REQ-10, E01A-REQ-11, E01A-REQ-12, E01A-REQ-13]
okrs: [OKR-4]
invariants: [INV-5, INV-7, INV-12, INV-17]
context: [_bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md, docs/testing.md]
after: [1]
refined: true
hitl: true
risk: high
---

# Backup-API snapshot of the v1 fixture restores with 0 diffs, tags included

## Description

Question: does a snapshot taken through the SQLite online backup API (or `VACUUM INTO`) from the v1 fixture with a non-empty WAL hold every record, tags included, so that E02 can build `StoreSnapshotter` on that method (AD-6, review H2)? E02 refinement waits on the answer; it also gives the first OKR-4 evidence on the fixture. The answer goes to a `Decision:` line in the [epic Notes](_bmad-output/initiative-time-tracker-v2/tickets/epic-spikes/epic-spikes.md). The author signs off.

## Approach

1. Copy the S1 fixture set (`store.sqlite`, `-wal`, `-shm`) to a temporary directory.
2. Snapshot the copy with `sqlite3_backup_*` while no `ModelContainer` holds it open; try `VACUUM INTO` as the second candidate.
3. Open the snapshot on a separate path through `SchemaV1` and with raw SQLite for tag tables.
4. Diff counts, UUIDs, carried fields, tag names and entry–tag links against `expected.json`.
5. Time box: one working session.

## Acceptance Criteria

1. **E01A-REQ-09 — Backup API:** The snapshot spike shall copy the store through the SQLite online backup API or `VACUUM INTO`, never by a file copy.
   Verify: The spike Notes compare both candidates (code size, WAL handling, single-file output) and name the chosen one.
2. **E01A-REQ-10 — WAL content kept:** WHEN the snapshot opens on a separate path, the spike shall show the WAL-only entry of the fixture.
   Verify: The drill output lists the WAL-only entry UUID from `expected.json` as present.
3. **E01A-REQ-11 (OKR-4) — Zero field diffs:** WHEN the snapshot opens on a separate path, the spike shall report 0 UUID and 0 carried-field diffs against `expected.json`.
   Verify: The drill output prints counts and `uuid_diffs=0`, `field_diffs=0`.
4. **E01A-REQ-12 — Tags kept:** WHEN the snapshot opens on a separate path, the spike shall show every v1 tag name and entry–tag link unchanged.
   Verify: The drill output prints `tag_diffs=0` and `tag_link_diffs=0` (INV-17).
5. **E01A-REQ-13 — Diff failure:** IF any count, UUID, field or tag diff is not zero, THEN the spike shall list each differing record and fail.
   Verify: A negative test edits one title in a snapshot copy; the drill lists that UUID and exits non-zero.
6. **Owner sign-off:** The author shall confirm the snapshot method before E02 refinement starts.
   Verify: A dated `Decision:` line in the epic Notes names the method.

## Invariants & Boundaries

- Binding invariants: `INV-5` (snapshot first), `INV-7` (field preservation), `INV-12` (local only), `INV-17` (tags kept in snapshot).
- Must not change: the committed fixture (copies only); the manifest format and snapshot folder layout belong to the E02 `arch-epic` (AD-6), not to this spike.

## References

- parent — _bmad-output/initiative-time-tracker-v2/tickets/epic-spikes/epic-spikes.md, section Requirements
- architecture — _bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md (AD-6, AD-18)
- prd — _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md, section E01a: Spikes

## Notes

- Assumption: the snapshot code is reference code; E02 builds `StoreSnapshotter` with the manifest and hash of AD-6.
- Risk check beyond the criteria: run the drill on a second fixture copy after a forced WAL checkpoint; the diffs stay 0.
- Result 2026-12-16 (Claude Opus 5.5, bmad-build-auto v7; plan `spike-backup-api-snapshot-of-the-v1-fixture-restores-with-0-diffs-plan.md`):
  - Reference code: `Packages/TimeTrackerCore/Sources/TimeTrackerCore/Upgrade/SQLiteSnapshot.swift` (`backup`, `vacuumInto`, `SnapshotError`); drill: `Tests/.../Support/SnapshotDrill.swift`; tests: `SQLiteSnapshotTests`.
  - Drill output, both methods: `entries=8 categories=3 tags=5 tag_links=8`, `count_diffs=0 uuid_diffs=0 field_diffs=0 tag_diffs=0 tag_link_diffs=0 wal_only_missing=0`, both WAL-only UUIDs listed as present, `drill: PASS` (REQ-10, REQ-11, REQ-12, INV-17).
  - REQ-13: four negative cases on a copy of the snapshot (edited title, deleted WAL-only entry, renamed tag, dropped link) each list the UUID or link and end with `drill: FAIL`.
  - Comparison (REQ-09): both give 0 diffs, keep the WAL content, open the source read-only (source `store.sqlite` and `-wal` bytes unchanged; only the `-shm` WAL index is touched by any reader) and leave no file behind on failure.
    - Backup API: ~25 lines (init, step, finish, error mapping); page-exact copy; the copy is one file but its header still says WAL, so the first open creates `-wal`/`-shm`.
    - `VACUUM INTO`: one statement in one read transaction; compacted output in rollback-journal mode, truly one file; needs free space of one store size (a few MB here).
  - Recommendation: **`VACUUM INTO`** for `StoreSnapshotter` (less code, single-file output that stays single-file, same consistency). This differs from the AD-6 wording ("backup API"); AD-6 should read "online backup API or `VACUUM INTO`" once the author signs.
  - Risk check: after a forced `wal_checkpoint(TRUNCATE)` (WAL size 0) both methods still pass.
  - Manual mutations: source opened read-write → `snapshotLeavesTheSourceFilesUntouched` fails; backup step of 1 page → checkpoint and retry tests fail; no cleanup of a partial target → `failedSnapshotLeavesNoPartialTarget` fails.
  - Author sign-off: PENDING (Vadim).
