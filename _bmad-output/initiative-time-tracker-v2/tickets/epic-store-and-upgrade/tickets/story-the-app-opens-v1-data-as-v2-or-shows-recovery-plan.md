---
title: "The app opens v1 data as v2 or shows recovery"
type: feature
ticket: 3
created: "2026-12-16"
status: in-review
baseline_revision: "72c575979515e8d48803b7f8efd6247d002789f3"
route: full
route_source: pinned
risk: high
context: [_bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md, docs/testing.md]
---

<frozen-after-approval reason="implementation authorized by the author">

## Intent

**Traces:** E02-REQ-16, E02-REQ-17, E02-REQ-18, E02-REQ-19, E02-REQ-20, E02-REQ-21, E02-REQ-22, INV-6, INV-9, INV-11, INV-12, INV-17, OKR-4.

The app starts through StoreBootstrap on SchemaV2, shows a recovery screen instead of crashing, seeds categories only on a fresh install, and exports CSV without tags; tag code and the SQLite export are gone.

</frozen-after-approval>

## Tasks & Acceptance

- [x] `Packages/TimeTrackerCore/Sources/TimeTrackerCore/Upgrade/StoreBootstrap.swift`
- [x] `Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/StoreBootstrapTests.swift`

## Verification

Recovery opens on damaged or missing data, preserves the source and offers actions from a verified snapshot. Core compares the migrated CSV byte for byte with the version produced by v1 minus tags. Author UI review remains open.
