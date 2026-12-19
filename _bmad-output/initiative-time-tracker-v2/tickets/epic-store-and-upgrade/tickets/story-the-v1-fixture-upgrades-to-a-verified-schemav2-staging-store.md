---
id: 1
type: story
title: "The v1 fixture upgrades to a verified SchemaV2 staging store"
parent: epic-store-and-upgrade
covers: [E02-REQ-01, E02-REQ-02, E02-REQ-03, E02-REQ-04, E02-REQ-05, E02-REQ-06, E02-REQ-07, E02-REQ-08, E02-REQ-09, E02-REQ-10, E02-REQ-11, E02-REQ-12]
okrs: [OKR-4]
invariants: [INV-3, INV-4, INV-5, INV-7, INV-12, INV-13, INV-16, INV-17]
context: [_bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md, Packages/TimeTrackerCore/Sources/TimeTrackerCore/Schema/SchemaV1.swift, Packages/TimeTrackerCore/Sources/TimeTrackerCore/Schema/StoreMetadata.swift, Packages/TimeTrackerCore/Sources/TimeTrackerCore/Upgrade/SQLiteSnapshot.swift, Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/Support/V1Fixture.swift, docs/testing.md]
after: ["1.1", "1.2", "1.3"]
refined: true
hitl: false
risk: high
---

# The v1 fixture upgrades to a verified SchemaV2 staging store

## Description

The riskiest path of the epic, proven in Core only: a copy of the E01a v1 fixture is snapshotted, migrated on a staging copy through one lightweight V1 → V2 stage, backfilled with activities and verified with 0 diffs, while the snapshot keeps every tag. The live app and its models stay on v1 until story 3.

## Requirements

- **E02-REQ-01 — Activity model:** SchemaV2 shall add an `Activity` model with UUID, name, archive flag and an optional category link.
- **E02-REQ-02 — Entry activity link:** SchemaV2 shall add an optional `TimeEntry.activity` link.
- **E02-REQ-03 — Category symbol and archive:** SchemaV2 shall add an SF Symbol key and an archive flag to `EntryCategory`.
- **E02-REQ-04 — No tags:** SchemaV2 shall contain no `Tag` model and no `TimeEntry.tags`.
- **E02-REQ-05 — No index:** SchemaV2 shall declare no `#Index` on `TimeEntry.start` or `TimeEntry.end`.
- **E02-REQ-06 — Version detection:** WHEN the pipeline starts, StoreBootstrap shall read the store schema version from store metadata before any container opens the store.
- **E02-REQ-07 — Snapshot first:** WHEN the store version is SchemaV1, StoreBootstrap shall write and verify a snapshot with a manifest before any migration step.
- **E02-REQ-08 — Staged migration:** StoreBootstrap shall migrate only a staging copy, through one lightweight SchemaV1 to SchemaV2 stage.
- **E02-REQ-09 — Activity backfill:** WHEN the stage finishes, ActivityBackfill shall create one Activity per distinct pair of category and normalized title and link those entries.
- **E02-REQ-10 — Backfill repeat:** WHEN ActivityBackfill runs a second time, the staging store shall hold the same activities and links as after the first run.
- **E02-REQ-11 (OKR-4) — Upgrade verification:** WHEN staging is migrated, UpgradeVerifier shall report 0 count, UUID, carried-field and category-link diffs against the snapshot.
- **E02-REQ-12 — Default symbol:** WHEN a v1 category migrates, the migration shall give it the default SF Symbol key.
- **Snapshot verification failure:** IF the snapshot fails its integrity check, manifest counts or hash, THEN StoreBootstrap shall stop before staging and report the snapshot failure.
- **Verifier failure:** IF any verifier diff is not zero, THEN StoreBootstrap shall stop, keep the live store unchanged and report each differing UUID.

## Invariants & Boundaries

- Binding invariants: `INV-3` (injected clock: snapshot timestamps come from `TimeProvider`), `INV-4` (UTC instants), `INV-5` (snapshot first), `INV-7` (field preservation), `INV-12` (local only), `INV-13` (CloudKit-safe: defaults, optional relationships, no `.unique`), `INV-16` (one `NameKey` for the backfill), `INV-17` (tags kept in the snapshot).
- Must not change: the live app, `App/`, the v1 top-level models in `Store/Models.swift`, `TimeStore` behaviour, the CSV and SQLite exporters (story 3), the committed fixture, and `SchemaV1` (frozen, AD-2).
- Out: activation of staging as the live store and the upgrade journal (story 2); `AppEnvironment` wiring and the recovery screen (story 3).

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| E02-REQ-01..05 | `SchemaV2` model | `Activity` with the four fields; `EntryCategory.symbolName`, `isArchived`; `TimeEntry.activity`; no `Tag`, no `tags`; no fetch index; every attribute optional or defaulted, no uniqueness constraint | unit test on `NSManagedObjectModel` of `SchemaV2` |
| E02-REQ-06 | fixture copy; a V2 store; a non-store file | detection says `v1`, `v2`, unreadable | disk test |
| E02-REQ-07 | fixture copy | `Snapshots/<UTC>-s1/store.sqlite` + `manifest.json` (counts incl. 5 tags and 8 tag links, running UUID, SHA-256); verification passes | fixture test |
| E02-REQ-07 failure | snapshot file altered after writing | verification fails, no staging folder exists | negative test |
| E02-REQ-08 | fixture copy | only the staging copy changes; the source copy keeps its bytes and V1 metadata | fixture test |
| E02-REQ-09, E02-REQ-12 | staged V2 store | one Activity per (category, `NameKey(title)`), first-seen spelling; entries linked; untitled entries unlinked; every category `circle.fill` | fixture test |
| E02-REQ-10 | backfill twice | same activity set and links | test |
| E02-REQ-11 (OKR-4) | staged store vs snapshot | `count_diffs=0 uuid_diffs=0 field_diffs=0 link_diffs=0`; edited title in staging → that UUID listed, pipeline stops | fixture test + negative test |

Verify: `swift test --package-path Packages/TimeTrackerCore --filter Upgrade` prints the drill line with every diff at 0 for the fixture, and the snapshot manifest shows the v1 tag and link counts.

## References

- parent — _bmad-output/initiative-time-tracker-v2/tickets/epic-store-and-upgrade/epic-store-and-upgrade.md, section Requirements
- architecture — _bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md (AD-2, AD-3, AD-4, AD-5, AD-6, AD-13, AD-18)
- spike — _bmad-output/initiative-time-tracker-v2/tickets/epic-spikes/tickets/spike-v1-fixture-opens-through-the-exact-schemav1.md, section Notes
- spike — _bmad-output/initiative-time-tracker-v2/tickets/epic-spikes/tickets/spike-backup-api-snapshot-of-the-v1-fixture-restores-with-0-diffs.md, section Notes
- test — docs/testing.md

## Notes

- Assumption: SchemaV2 names as in the epic Notes; `NameKey.normalize` trims, collapses inner whitespace and case-folds (AD-13).
- Assumption: snapshot by `VACUUM INTO` (E01a spike 1.2 recommendation, author sign-off pending).
- Assumption: the backfill links entries (OQ-17 open; the backfill is idempotent, so a "no links" answer changes one step).
