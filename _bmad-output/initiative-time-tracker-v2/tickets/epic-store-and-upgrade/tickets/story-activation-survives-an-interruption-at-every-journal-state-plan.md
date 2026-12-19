---
title: "Activation survives an interruption at every journal state"
type: feature
ticket: 2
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

**Traces:** E02-REQ-13, E02-REQ-14, E02-REQ-15, INV-5, INV-6, INV-7, OKR-4.

A verified staging store becomes the live store through a persisted journal, and a stop before or during activation leaves a store the next start can finish or roll back.

</frozen-after-approval>

## Tasks & Acceptance

- [x] `Packages/TimeTrackerCore/Sources/TimeTrackerCore/Upgrade/GenerationSwitch.swift`
- [x] `Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/GenerationSwitchTests.swift`

## Verification

Restart can resume at nine cut points. A missing stage during activation restores the archived files.
