---
title: "Recent activities and period reads come off the main actor"
type: feature
ticket: 5
created: "2026-12-16"
status: in-review
baseline_revision: "72c575979515e8d48803b7f8efd6247d002789f3"
route: full
route_source: pinned
risk: medium
context: [_bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md, docs/testing.md]
---

<frozen-after-approval reason="implementation authorized by the author">

## Intent

**Traces:** E02-REQ-29, E02-REQ-30, E02-REQ-31, E02-REQ-32, INV-3, INV-12, OKR-2, OKR-5.

Recent activities and period entries are read by a background reader as value snapshots with a revision, the palette shows the v1 recent items for the migrated fixture, and the 50k readings are recorded.

</frozen-after-approval>

## Tasks & Acceptance

- [x] `Packages/TimeTrackerCore/Sources/TimeTrackerCore/Store/StoreReader.swift`
- [x] `Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/StoreReaderTests.swift`

## Verification

SwiftData reads use a serial background executor and return Sendable values. The palette updates its cache after focus. The journal filters and groups snapshots in the background. Views discard stale revisions and obsolete requests. Author focus verification remains open.
