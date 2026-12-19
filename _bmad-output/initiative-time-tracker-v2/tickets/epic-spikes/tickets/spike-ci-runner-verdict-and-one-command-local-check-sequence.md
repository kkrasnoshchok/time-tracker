---
id: 5
type: spike
title: "CI runner verdict and one-command local check sequence"
parent: epic-spikes
covers: [E01A-REQ-27, E01A-REQ-28, E01A-REQ-29]
invariants: [INV-12]
context: [_bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md, docs/testing.md, project.yml]
after: []
refined: true
hitl: true
risk: low
---

# CI runner verdict and one-command local check sequence

## Description

Question: is there a macOS CI runner with a pinned Xcode 27.x that the author wants to use, and at what cost? Until E07 sets CI up, the check sequence of the arch spine runs locally with one command. E07 waits on the verdict. The author decides on any paid runner. The answer goes to a `Decision:` line in the [epic Notes](_bmad-output/initiative-time-tracker-v2/tickets/epic-spikes/epic-spikes.md).

## Approach

1. Read the current runner images for macOS and Xcode 27.x and the minute price for a personal account.
2. Write one local script that runs lint, token guard and its tests, `swift test`, coverage, XcodeGen, build and AppTests.
3. Run the script on the author's Mac and record the duration.
4. Time box: half a working session.

## Acceptance Criteria

1. **E01A-REQ-27 — Runner check:** The CI spike shall record whether a macOS CI runner offers a pinned Xcode 27.x and what it costs.
   Verify: The Notes cite the runner image page and the price, with the reading date.
2. **E01A-REQ-28 — Local sequence:** IF no runner is chosen, THEN the CI spike shall run the local check sequence of the arch spine with one command.
   Verify: The script exits 0 on a clean checkout; the Notes record its duration.
3. **E01A-REQ-29 — Synthetic data only:** The CI spike shall give the runner only code, the v1 fixture and synthetic stores.
   Verify: The script and any workflow file read no path under `~/Library/Application Support/TimeTracker/` (INV-12).
4. **Owner sign-off:** The author shall choose a runner or the local sequence.
   Verify: A dated `Decision:` line in the epic Notes.

## Invariants & Boundaries

- Binding invariants: `INV-12` (local only).
- Must not change: existing scripts in `scripts/`; the drill step joins the sequence in E02.

## References

- parent — _bmad-output/initiative-time-tracker-v2/tickets/epic-spikes/epic-spikes.md, section Requirements
- architecture — _bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md, section Structural seed and operations

## Notes

- Assumption: the local script is `scripts/ci-local.sh`.
- Open question: may a paid or metered macOS runner run on the author's personal account? Author; when this spike runs.
- Result (2026-12-16): `scripts/ci-local.sh` (8 steps, 55 s cold build dir, exit 0 on a clean `git archive HEAD` export) and `docs/v2/ci-verdict.md`; verdict proposed in the epic Notes; Author sign-off: PENDING (Vadim). Open question about a metered runner is needed only at E07 and stays inside the free allowance by estimate.
