---
id: 1
type: spike
title: "v1 fixture opens through the exact SchemaV1"
parent: epic-spikes
covers: [E01A-REQ-01, E01A-REQ-02, E01A-REQ-03, E01A-REQ-04, E01A-REQ-05, E01A-REQ-06, E01A-REQ-07, E01A-REQ-08]
invariants: [INV-4, INV-7, INV-12, INV-13]
context: [_bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md, Packages/TimeTrackerCore/Sources/TimeTrackerCore/Store/Models.swift, docs/testing.md]
after: []
refined: true
hitl: true
risk: high
---

# v1 fixture opens through the exact SchemaV1

## Description

Question: does the unversioned v1 store open through an exact `SchemaV1` with a matching version checksum, so that E02 can use one lightweight V1 → V2 stage, or does E02 need the converter fallback of AD-5 (OQ-4)? E02 refinement and the E02 `arch-epic` wait on the answer; S2 and S3 wait on the fixture and the temporary-directory support this spike adds. The answer goes to a `Decision:` line in the [epic Notes](_bmad-output/initiative-time-tracker-v2/tickets/epic-spikes/epic-spikes.md) and to the Notes of this file. The author signs off the verdict.

## Approach

1. Check out tag `v1-0.1.1` in a separate worktree; write the fixture there with v1 `TimeStore` code only.
2. Keep the WAL non-empty: write the last entry without a checkpoint, then copy `store.sqlite`, `-wal` and `-shm` together.
3. Write `expected.json` from the generator's own records, not by reading the store back.
4. Copy the v1 models byte for byte into `SchemaV1` (`Schema.Version(1, 0, 0)`), `Tag` included (AD-2).
5. Open a temporary copy of the fixture through `SchemaV1` and compare the stored and computed version checksums.
6. On mismatch, prototype the raw SQLite reader into a new store and diff it against `expected.json`.
7. Time box: two working sessions; stop and report if the checksum question is still open after them.

## Acceptance Criteria

1. **E01A-REQ-01 — v1 fixture source:** The fixture generator shall write the fixture with TimeTrackerCore code checked out at tag `v1-0.1.1`.
   Verify: The spike Notes name the tag commit (`e57d65d`) and the generator command; v2 code never regenerates the fixture (AD-18).
2. **E01A-REQ-02 — Fixture content:** The v1 fixture shall hold a running entry, entries without category, tagged entries, allowed overlaps, Unicode text and long notes.
   Verify: `expected.json` lists at least one record of each kind; a test asserts each kind is present.
3. **E01A-REQ-03 — Non-empty WAL:** The v1 fixture shall keep at least one entry that exists only in `store.sqlite-wal`.
   Verify: `store.sqlite-wal` is larger than 0 bytes, and opening `store.sqlite` alone with `sqlite3` lacks that entry's UUID.
4. **E01A-REQ-04 — Expected values:** The fixture generator shall write `expected.json` with counts, UUIDs, carried fields, tag names and entry–tag links.
   Verify: `expected.json` holds entry, category, tag and tag-link counts, the running entry UUID, and UTC instants (INV-4).
5. **E01A-REQ-05 — Checksum verdict:** WHEN a copy of the fixture opens through the exact `SchemaV1`, the spike shall report whether the version checksum matches.
   Verify: A disk-tier test prints `match` or `mismatch` with both checksums; the result is a `Decision:` line for OQ-4.
6. **E01A-REQ-06 — Converter fallback:** IF the checksum does not match, THEN the spike shall prove a v1-compatible reader that copies every UUID and link into a new store.
   Verify: On `mismatch`, the converter prototype output diffs against `expected.json` with 0 UUID, field and link diffs (INV-7). On `match`, the Notes record "not needed".
7. **E01A-REQ-07 — Version detection:** The spike shall record the store-version detection method E02 uses: store metadata or a trial `SchemaV1` open on a copy.
   Verify: A `Decision:` line in the epic Notes names the method and the test that proves it on the fixture.
8. **E01A-REQ-08 — Copies only:** The spike shall open only temporary copies of the committed fixture.
   Verify: After the test run, `git status` shows the fixture files unchanged; tests use the temporary-directory helper.
9. **Owner sign-off:** The author shall confirm the OQ-4 verdict before E02 refinement starts.
   Verify: The `Decision:` line for OQ-4 in the epic Notes carries the author's name and date.

## Invariants & Boundaries

- Binding invariants: `INV-4` (UTC storage), `INV-7` (field preservation), `INV-12` (local only), `INV-13` (CloudKit-safe models).
- Must not change: v1 `Models.swift`, `TimeStore` behaviour and the live store; no real user data enters the fixture.

## References

- parent — _bmad-output/initiative-time-tracker-v2/tickets/epic-spikes/epic-spikes.md, section Requirements
- architecture — _bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md (AD-2, AD-5, AD-18, AD-20)
- prd — _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md, section E01a: Spikes
- test — docs/testing.md

## Notes

- Assumption: `SchemaV1.swift`, the fixture files and `expected.json` are lasting outputs that go through normal review; the converter prototype is reference code for E02.
- Assumption: the fixture lives at `Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/Fixtures/v1/` (arch spine Contract index).
- Risk check beyond the criteria: run the open test twice on fresh copies; both runs give the same checksum verdict.
- Result 2026-12-16 (Claude Opus 5.5, bmad-build-auto v7; plan `spike-v1-fixture-opens-through-the-exact-schemav1-plan.md`):
  - REQ-01: the fixture is written by `Packages/V1FixtureGenerator/generate.sh`, which builds the generator against TimeTrackerCore at tag `v1-0.1.1` (commit `e57d65db5fe6ad9dd9044190159b76ae8111cc56`) in the worktree `/tmp/tt-v1-wt`, refuses a worktree with local changes, and copies `store.sqlite`, `-wal`, `-shm`, `expected.json` into `Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/Fixtures/v1/`.
  - REQ-02: 8 entries (1 running, 1 without category, 6 tagged, one allowed overlap, one across UTC midnight, Unicode and emoji, a ~2 900-character note with CRLF), 3 categories (raw `colorHex` incl. lowercase `#4f7a5a`), 5 tags, 8 entry–tag links. Test `V1FixtureTests.fixtureHoldsEveryRequiredKindOfRecord`.
  - REQ-03: two phases. Phase 1 closes its container, so SQLite checkpoints 6 entries into `store.sqlite`; phase 2 writes a closed entry and the running entry, which stay only in `store.sqlite-wal` (152 KB). The generator self-checks the split; test `walHoldsEntriesMissingFromTheMainFile` checks that the main file alone holds exactly the 6 phase-1 entries.
  - REQ-05 verdict: **match**. On two fresh copies the entity version hashes in the store metadata equal the `SchemaV1` hashes (EntryCategory `/+++cHlC…`, Tag `biST9zsr…`, TimeEntry `f7c2q03A…`). A `SchemaMigrationPlan` whose only schema is `SchemaV1` opens the unversioned store (`opensThroughAMigrationPlanStartingAtSchemaV1`). Manual mutation: one extra attribute in `SchemaV1` turns the verdict to `mismatch` and fails two tests.
  - REQ-06: converter not needed (verdict is match). AD-5 fallback stays unbuilt.
  - REQ-07: detection = Core Data store metadata (`NSStoreModelVersionHashes`) compared with the schema's `NSManagedObjectModel` through `isConfiguration(withName:compatibleWithStoreMetadata:)`, in `Schema/StoreMetadata.swift`. Test `versionDetectionTellsV1FromAnotherSchema` (positive on the fixture, negative on a store of another shape).
  - REQ-08: tests copy the fixture through `TempDirectory`; md5 of the four fixture files is the same before and after the full suite.
  - INV-7: `opensThroughSchemaV1WithEveryFieldAndTag` compares every UUID, bit-exact time, title, note, category link, raw `colorHex`, tag name and link with `expected.json`: 0 diffs.
  - Assumption checked: the store directory holds only `store.sqlite`, `-wal`, `-shm` (no `_SUPPORT` external-storage folder).
  - Deviation: v1 has no API that leaves an entry without category, so that one record is made by a direct write of the v1 model through the same container; everything else goes through v1 `TimeStore`.
  - Author sign-off: PENDING (Vadim).
