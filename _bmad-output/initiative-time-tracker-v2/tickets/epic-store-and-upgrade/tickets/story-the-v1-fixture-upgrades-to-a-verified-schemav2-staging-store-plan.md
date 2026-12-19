---
title: "Verify the v1 fixture in a v2 staging store"
type: feature
ticket: 1
created: "2026-12-16"
status: in-review
baseline_revision: "72c575979515e8d48803b7f8efd6247d002789f3"
route: full
route_source: pinned
risk: high
context:
  - _bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md
  - Packages/TimeTrackerCore/Sources/TimeTrackerCore/Schema/SchemaV1.swift
  - Packages/TimeTrackerCore/Sources/TimeTrackerCore/Schema/StoreMetadata.swift
  - Packages/TimeTrackerCore/Sources/TimeTrackerCore/Upgrade/SQLiteSnapshot.swift
  - Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/Support/V1Fixture.swift
  - docs/testing.md
---

<frozen-after-approval reason="implementation authorized by the author">

## Intent

**Traces:** E02-REQ-01, E02-REQ-02, E02-REQ-03, E02-REQ-04, E02-REQ-05, E02-REQ-06, E02-REQ-07, E02-REQ-08, E02-REQ-09, E02-REQ-10, E02-REQ-11, E02-REQ-12, OKR-4.

Upgrade a copy of the v1 fixture to a verified V2 staging store.

**Always:** INV-3, INV-4, INV-5, INV-7, INV-12, INV-13, INV-16, INV-17. Use the injected clock. Preserve UTC instants, UUIDs, fields, category links and the running entry. Keep v1 tags and links in the verified snapshot. Keep models CloudKit-compatible and normalize Activity names per category.

| ID | Input | Expected behavior |
| --- | --- | --- |
| E02-REQ-01..05 | V2 model | Activity and category symbol/archive support, optional links, no Tag, no date index |
| E02-REQ-06..08 | v1 with WAL | Identify by metadata, verify one-file snapshot with manifest, migrate a separate copy in one stage |
| E02-REQ-07 | Damaged snapshot | Refuse before creating staging |
| E02-REQ-09..10 | Equivalent titles in the same category | First spelling, one activity, same links on repeat |
| E02-REQ-11..12 | Migrated fixture | Zero diffs in carried records, categories use circle.fill |
| INV-17 | V1 snapshot | All tags and links remain readable |

</frozen-after-approval>

## Code Map

- `Packages/TimeTrackerCore/Sources/TimeTrackerCore/Schema/SchemaV1.swift` holds the frozen v1 model.
- `Packages/TimeTrackerCore/Sources/TimeTrackerCore/Schema/StoreMetadata.swift` detects compatibility without opening a SwiftData container.
- `Packages/TimeTrackerCore/Sources/TimeTrackerCore/Upgrade/SQLiteSnapshot.swift` implements the two snapshot methods tested in spike 1.2.
- `Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/Support/V1Fixture.swift` copies the fixture including its WAL into a temporary directory.

## Tasks & Acceptance

- [x] Add SchemaV2 and a lightweight plan. Prove persistence and schema shape.
- [x] Add verified snapshot and staging. Compare against source records and fixture expectations.
- [x] Backfill activities deterministically and test the repeat and category boundaries.
- [x] Check the full coverage gate and build locally.

## Implementation Notes

The author authorized technical decisions and continued implementation. Live activation and app wiring are later stories. Manual 1.3–1.5 checks and spike sign-offs remain open.

## Verification

Run the disk upgrade suite, the source-data parity drill, the workspace coverage gate and the local builds.
