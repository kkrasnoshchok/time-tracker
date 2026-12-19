---
title: "Start, switch and stop are one save each"
type: feature
ticket: 4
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

**Traces:** E02-REQ-23, E02-REQ-24, E02-REQ-25, E02-REQ-26, E02-REQ-27, E02-REQ-28, INV-1, INV-2, INV-3, INV-8, INV-16.

Every user intent is one TimeStore call with one save: switch closes the previous entry at the new start, a repeated start with the same ID writes nothing, and a failed save leaves no partial change.

</frozen-after-approval>

## Tasks & Acceptance

- [x] `Packages/TimeTrackerCore/Sources/TimeTrackerCore/Store/TimeStore+Entries.swift`
- [x] `Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/AtomicStoreTests.swift`

## Verification

Caller IDs, one transaction, real read-only save failure, historical titles and category validity are covered by the store tests.
