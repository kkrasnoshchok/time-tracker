---
id: 3
type: spike
title: "Measurement method for palette and period latency on 50k entries"
parent: epic-spikes
covers: [E01A-REQ-14, E01A-REQ-15, E01A-REQ-16, E01A-REQ-17, E01A-REQ-18, E01A-REQ-19, E01A-REQ-20]
okrs: [OKR-2, OKR-5]
invariants: [INV-3, INV-12, INV-13]
context: [_bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md, docs/testing.md]
after: [1]
refined: true
hitl: true
risk: medium
---

# Measurement method for palette and period latency on 50k entries

## Description

Question: how are OKR-2 (palette latency) and OKR-5 (Stats latency) measured, what is the v1 palette baseline, and does `SchemaV2` need `#Index` on `start` and `end` (AD-4, OQ-22)? E02 (the `SchemaV2` freeze), E03a, E05 and E07 wait on the method and the index verdict. The method goes to the method note; the verdicts go to `Decision:` lines in the [epic Notes](_bmad-output/initiative-time-tracker-v2/tickets/epic-spikes/epic-spikes.md). It reuses the temporary-directory support from S1. The author runs the 50 palette runs on the author's Mac and signs off.

## Approach

1. Add `SyntheticStore` to Core test support: 50k entries, fixed seed, injected clock (AD-19).
2. Add `OSSignposter` spans `palette.open` and `stats.period` (subsystem `dev.hesoyam.TimeTracker`, category `perf`).
3. Time the Month period fetch in a perf suite that the default `swift test` skips.
4. Read `palette.open` on a Release build of the v1 app, warm, over 50 runs; take p95.
5. Check `#Index` against CloudKit-safe model rules in a throwaway model.
6. Run the v1 app against the 50k store without opening the live store (see Notes).
7. Time box: two working sessions.

## Acceptance Criteria

1. **E01A-REQ-14 — Synthetic store:** The measurement spike shall build a 50k-entry synthetic store from a fixed seed through an injected clock.
   Verify: Two builds with the same seed give the same entry count and the same first and last UUID (INV-3).
2. **E01A-REQ-15 — Signpost spans:** The measurement method shall define the `palette.open` and `stats.period` signpost intervals of AD-19.
   Verify: The method note names each span's start and end event, subsystem and category.
3. **E01A-REQ-16 (OKR-2) — Palette baseline:** The measurement spike shall record the p95 of 50 `palette.open` runs on the v1 app with the 50k store.
   Verify: The method note holds the run table and p95 in ms, with build type, Mac model and macOS version.
4. **E01A-REQ-17 (OKR-5) — Month read:** The measurement spike shall record the p95 of 50 Month period fetches on the 50k store.
   Verify: The perf suite prints p95 in ms; the value is in the method note.
5. **E01A-REQ-18 — Index verdict:** IF the Month fetch p95 exceeds 250 ms, THEN the measurement spike shall mark `#Index` on `start` and `end` as required for `SchemaV2`.
   Verify: A dated `Decision:` line in the epic Notes says "index required" or "no index", with the measured p95.
6. **E01A-REQ-19 — CloudKit and index:** The measurement spike shall record whether `#Index` keeps the models CloudKit-safe (OQ-22).
   Verify: The Notes cite the source or test that answers OQ-22 (INV-13).
7. **E01A-REQ-20 — Method note:** The measurement spike shall write the method note that E02, E03a, E05 and E07 repeat unchanged.
   Verify: The note lists dataset, seed, build, warm-up, run count, statistic and the command to run it.
8. **Owner sign-off:** The author shall confirm the method and the index verdict before the `SchemaV2` story.
   Verify: Dated `Decision:` lines in the epic Notes.

## Invariants & Boundaries

- Binding invariants: `INV-3` (injected clock), `INV-12` (local only: signposts and results stay on the Mac), `INV-13` (CloudKit-safe models).
- Must not change: the live store at `~/Library/Application Support/TimeTracker/`; its modification time stays the same through the spike (INV-12, epic Done when).
- Must not change: OKR-2 and OKR-5 bands (OQ-15); this spike moves no band. `stats.period` is defined, not read, because v1 has no Stats.

## References

- parent — _bmad-output/initiative-time-tracker-v2/tickets/epic-spikes/epic-spikes.md, section Requirements
- architecture — _bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md (AD-4, AD-19, OQ-22)
- prd — _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md, section OKRs
- test — docs/testing.md

## Notes

- Decision: 2026-12-16, Vadim approved the DEBUG-only `-TTStorePath` argument for opening the 50k copy from `App/AppEnvironment.swift`.
- Decision: 2026-12-16, the [method note](../../../../../docs/v2/measurement.md) records v1 palette p95 of 2,077 ms and a repeat of 2,229 ms. The repeat had zero timeouts and a main-actor settled p95 of 4,372 ms. Author sign-off: PENDING (Vadim).
- Decision: 2026-12-16, no index on `SchemaV2` `start` or `end`. The Month fetch p95 was 11 ms warm and 10 ms in a fresh context, below the 250 ms trigger. For OQ-22, a local CloudKit model validation probe accepted the indexed model and rejected the uniqueness control. Author sign-off: PENDING (Vadim).
- Assumption: the `palette.open` signpost stays in the App after the spike, because E03a and E07 read it.
