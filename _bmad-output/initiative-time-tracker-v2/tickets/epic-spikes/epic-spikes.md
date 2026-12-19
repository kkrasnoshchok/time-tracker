---
type: epic
title: "Spikes"
parent: initiative-time-tracker-v2
covers: [E01a, CAP-1, CAP-9]
okrs: [OKR-4, OKR-2, OKR-5]
invariants: [INV-3, INV-4, INV-5, INV-7, INV-12, INV-13, INV-17]
sources:
  - _bmad-output/initiative-time-tracker-v2/initiative-time-tracker-v2.md
  - _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md
companions:
  - docs/v2/DESIGN.md
  - _bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md
after: []
refined: true
risk: high
---

# Spikes

## Description

Before any v2 code, short spikes prove on synthetic data that the unversioned v1 SwiftData store can be opened through an exact `VersionedSchema` and snapshotted consistently with its WAL, tag data included, and record verdicts for the menu bar glyph, signing and CI. The measurement method for the latency OKRs is fixed here. This removes the largest risk of the initiative and gives E02 its migration path. Parent: [initiative-time-tracker-v2](../../initiative-time-tracker-v2.md), PRD section [Epic map](../../prd-time-tracker-v2/prd-time-tracker-v2.md#epic-map). This is E01a; the contracts and mockups half of the old E01 is [epic-contracts-and-mockups](../epic-contracts-and-mockups/epic-contracts-and-mockups.md).

## Outcome

The author knows, from a passing spike on a v1 disk fixture, which upgrade path E02 builds (lightweight migration or converter) and that a backup-API snapshot restores with 0 field diffs, tags included.

## OKRs

| ID | Measure | Baseline | Passable | Good | Excellent | How Measured | Owning Stories |
| --- | --- | --- | --- | --- | --- | --- | --- |
| OKR-4 | Migration and restore drills with 0 diffs over carried fields; tags checked in the snapshot | 0 | fixture + real-store copy | + interruption tests green | + repeatable drill script | Drill output (counts, UUID, field, export, snapshot tag diffs) | S2 (fixture from S1) |
| OKR-2 | p95 hotkey → focused palette field, 50k synthetic entries | not measured | ≤ 300 ms | ≤ 150 ms | ≤ 100 ms | `palette.open` signpost, 50 runs, p95 (AD-19) | S3 (method and v1 baseline only) |
| OKR-5 | p95 period change → final numbers, Month, 50k entries | no Stats | ≤ 1 s | ≤ 500 ms | ≤ 250 ms | `stats.period` signpost; Core Month fetch timing until Stats exists (AD-19) | S3 (method and Month fetch only) |

This epic fixes the measurement method that OKR-2 and OKR-5 use and records the v1 baseline; it moves no band of OKR-2 or OKR-5. Bands are proposals (OQ-15).

## Invariants

- **INV-3 — Injected clock:** TimeTrackerCore shall read the current time only through `TimeProvider`.
- **INV-4 — UTC storage:** TimeStore shall store every entry boundary as an absolute instant in UTC.
- **INV-5 — Snapshot first:** IF no verified snapshot of the current store exists, THEN the app shall not start a schema migration.
- **INV-7 — Field preservation:** The migration shall keep every v1 UUID, time, title, note, category link and raw `colorHex` unchanged.
- **INV-12 — Local only:** The app shall send no user data off the Mac.
- **INV-13 — CloudKit-safe models:** Every v2 model shall use default values, optional relationships and no `@Attribute(.unique)`.
- **INV-17 — Tags kept in snapshot:** The pre-migration snapshot shall keep every v1 tag name and entry–tag link for rollback.

## Requirements

Source: PRD [Epic map, E01a](../../prd-time-tracker-v2/prd-time-tracker-v2.md#e01a-spikes) "Saved for this epic" and the [arch spine](../../arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md) AD-2, AD-4, AD-5, AD-6, AD-18, AD-19, AD-20. Spike 1 is split into S1 (open) and S2 (snapshot).

- **E01A-REQ-01 — v1 fixture source:** The fixture generator shall write the v1 fixture with TimeTrackerCore code checked out at tag `v1-0.1.1`.
- **E01A-REQ-02 — Fixture content:** The v1 fixture shall hold a running entry, entries without category, tagged entries, allowed overlaps, Unicode text and long notes.
- **E01A-REQ-03 — Non-empty WAL:** The v1 fixture shall keep at least one entry that exists only in `store.sqlite-wal`.
- **E01A-REQ-04 — Expected values:** The fixture generator shall write `expected.json` with counts, UUIDs, carried fields, tag names and entry–tag links.
- **E01A-REQ-05 — Checksum verdict:** WHEN a copy of the fixture opens through the exact `SchemaV1`, the spike shall report whether the version checksum matches.
- **E01A-REQ-06 — Converter fallback:** IF the checksum does not match, THEN the spike shall prove a v1-compatible reader that copies every UUID and link into a new store.
- **E01A-REQ-07 — Version detection:** The spike shall record the store-version detection method E02 uses: store metadata or a trial `SchemaV1` open on a copy.
- **E01A-REQ-08 — Copies only:** The spike shall open only temporary copies of the committed fixture.
- **E01A-REQ-09 — Backup API:** The snapshot spike shall copy the store through the SQLite online backup API or `VACUUM INTO`, never by a file copy.
- **E01A-REQ-10 — WAL content kept:** WHEN the snapshot opens on a separate path, the spike shall show the WAL-only entry of the fixture.
- **E01A-REQ-11 (OKR-4) — Zero field diffs:** WHEN the snapshot opens on a separate path, the spike shall report 0 UUID and 0 carried-field diffs against `expected.json`.
- **E01A-REQ-12 — Tags kept:** WHEN the snapshot opens on a separate path, the spike shall show every v1 tag name and entry–tag link unchanged.
- **E01A-REQ-13 — Diff failure:** IF any count, UUID, field or tag diff is not zero, THEN the spike shall list each differing record and fail.
- **E01A-REQ-14 — Synthetic store:** The measurement spike shall build a 50k-entry synthetic store from a fixed seed through an injected clock.
- **E01A-REQ-15 — Signpost spans:** The measurement method shall define the `palette.open` and `stats.period` signpost intervals of AD-19.
- **E01A-REQ-16 (OKR-2) — Palette baseline:** The measurement spike shall record the p95 of 50 `palette.open` runs on the v1 app with the 50k store.
- **E01A-REQ-17 (OKR-5) — Month read:** The measurement spike shall record the p95 of 50 Month period fetches on the 50k store.
- **E01A-REQ-18 — Index verdict:** IF the Month fetch p95 exceeds 250 ms, THEN the measurement spike shall mark `#Index` on `start` and `end` as required for `SchemaV2`.
- **E01A-REQ-19 — CloudKit and index:** The measurement spike shall record whether `#Index` keeps the models CloudKit-safe (OQ-22).
- **E01A-REQ-20 — Method note:** The measurement spike shall write the method note that E02, E03a, E05 and E07 repeat unchanged.
- **E01A-REQ-21 — Colored glyph:** The menu bar spike shall show a colored category glyph through `MenuBarExtra` in light and dark menu bars.
- **E01A-REQ-22 — AppKit fallback:** IF `MenuBarExtra` cannot show the colored glyph, THEN the menu bar spike shall show the glyph through `NSStatusItem`.
- **E01A-REQ-23 — Menu bar verdict:** The menu bar spike shall record the chosen technology with screenshots for the E03b menu bar story (OQ-5).
- **E01A-REQ-24 — Notifications:** The signing spike shall record whether an ad-hoc signed build can request permission and post a local notification.
- **E01A-REQ-25 — Login item:** The signing spike shall record whether an ad-hoc signed build can register a login item that starts the app at login.
- **E01A-REQ-26 — Signing options:** The signing spike shall give the author each OQ-9 option with its observed consequences.
- **E01A-REQ-27 — Runner check:** The CI spike shall record whether a macOS CI runner offers a pinned Xcode 27.x and what it costs.
- **E01A-REQ-28 — Local sequence:** IF no runner is chosen, THEN the CI spike shall run the local check sequence of the arch spine with one command.
- **E01A-REQ-29 — Synthetic data only:** The CI spike shall give the runner only code, the v1 fixture and synthetic stores.

## Story Coverage Matrix

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **S1** (entry 1) | v1 fixture from tag `v1-0.1.1` opens through exact `SchemaV1`; checksum verdict (OQ-4) | E01A-REQ-01..08 | INV-4, INV-7, INV-12, INV-13 | — (feeds OKR-4) |
| **S2** (entry 2) | Backup-API snapshot of the fixture with non-empty WAL restores with 0 diffs, tags included | E01A-REQ-09..13 | INV-5, INV-7, INV-12, INV-17 | OKR-4 |
| **S3** (entry 3) | 50k synthetic store, signpost method, v1 baseline, index verdict (AD-4, OQ-22) | E01A-REQ-14..20 | INV-3, INV-12, INV-13 | OKR-2, OKR-5 (method only) |
| **S4** (entry 4) | Menu bar glyph and ad-hoc signing verdicts for E03b (OQ-5, OQ-9) | E01A-REQ-21..26 | INV-12 | — |
| **S5** (entry 5) | CI runner verdict and local check sequence | E01A-REQ-27..29 | INV-12 | — |

## Done when

- Spike 1: a disk fixture written by real v1 code (running entry, entries without category, entries with tags, allowed overlaps, Unicode, long notes, non-empty WAL) opens through the exact v1 `VersionedSchema`, and the checksum verdict is recorded.
- Spike 1: a snapshot taken through the SQLite backup API (or `VACUUM INTO`) opens on a separate path with 0 UUID, field and tag diffs against the fixture (OKR-4, INV-17).
- Spikes 2–4 have written verdicts: colored glyph via `MenuBarExtra` or `NSStatusItem`; ad-hoc signing against notifications and login item; macOS CI runner or local equivalent.
- The measurement method for OKR-2 and OKR-5 on 50k synthetic entries is written down and run once, and the `#Index` verdict for `SchemaV2` is recorded (AD-4).
- Each verdict (OQ-4, OQ-5, OQ-9, OQ-22, CI) has a `Decision:` line in this epic's Notes signed off by the author.
- No live user data is touched; all evidence uses synthetic fixtures (INV-12).

## Boundaries

- Non-goal: v2 schema, migration code for production, or any UI change — E02 and later.
- Non-goal: HTML mockups and EXPERIENCE.md — epic-contracts-and-mockups (E01b).
- Touch point: `App/AppEnvironment.swift` store opening — read only here; owner: epic-store-and-upgrade.
- Touch point: `Packages/TimeTrackerCore/Sources/TimeTrackerCore/Store/Models.swift` v1 models incl. `Tag` — frozen into `VersionedSchema` v1 by the spike; owner: epic-store-and-upgrade.

## References

- parent — _bmad-output/initiative-time-tracker-v2/initiative-time-tracker-v2.md, section Capabilities
- prd — _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md, section Epic map (E01a)
- prd — _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md, section Decisions, deferred questions and risks (OQ-4, OQ-5, OQ-9)
- design — docs/v2/DESIGN.md, section Components (menu bar item)
- architecture — _bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md, sections AD-2, AD-4, AD-5, AD-6, AD-18, AD-19, AD-20

## Notes

- Decision: 2026-12-14 — E01 is split; this epic is E01a (spikes).
- Decision: 2026-12-15 — Sofia (headless) refined the epic without a `prd-epic`: the PRD "Saved for this epic" lines and the arch spine settle every question at personal stakes.
- Decision: 2026-12-15 — requirement ids are `E01A-REQ-NN` (uppercase A): `tickets.py` and `spec_lint.py` do not parse `E01a-REQ-NN`; the epic id stays E01a.
- Decision: 2026-12-15 — review L6 settled: slicing ran from the installed v7 global skill (`~/.agents/skills/bmad-agent-po`, rendered by `_bmad` 7.x); the project's `.claude/skills` holds no `bmad-agent-po`.
- Decision: 2026-12-15 — slicing: five spikes, not stories; each answers one question that named tickets wait on. Spike 1 of the PRD is split into S1 (open, OQ-4) and S2 (snapshot) because they are separate failure domains and S2 reuses the S1 fixture; PRD spikes 2 and 3 are merged into S4, because both are waited on by E03b and need one sitting of the author on the Mac.
- Decision: 2026-12-15 — order: S1 first (largest risk, blocks E02), then S2 (needs the S1 fixture), S3 (needs S1 test support: temporary directory helper), S4 and S5. S4 and S5 have no prerequisite and may run in parallel with S1–S3.
- Decision: 2026-12-15 — tag `v1-0.1.1` exists (commit `e57d65d`, version 0.1.1 build 2; no change to `App/`, `Packages/` or `project.yml` since): the source half of AD-20 and OQ-16 is met. Where the built 0.1.1 `.app` is kept is still open (OQ-16).
- Assumption: S4 prototype code is not merged; only the verdict and screenshots stay. Confirm with the author.
- Assumption: the method note lives at `docs/v2/measurement.md` and the local check sequence at `scripts/ci-local.sh`. Confirm with the author.
- Assumption: S1 keeps `SchemaV1.swift`, the fixture and `expected.json` as lasting outputs (spine Contract index); S2 snapshot code is reference code that E02 `StoreSnapshotter` replaces.
- Open question: estimate unit of the plan's 4–6 days for E01 (both halves) is unknown — the author does not know (OQ-7).
- Open question: where is the built v1 0.1.1 `.app` kept outside the repo (OQ-16, AD-20)? Author; before the first E02 merge, not before S1.
- Open question: may S5 use a paid or metered macOS runner (GitHub Actions minutes) on the author's personal account? Author; when S5 runs.
- Proposed (not a Decision): 2026-12-16 — CI (E01A-REQ-27..29): hosted macOS runner with Xcode 27 exists (GitHub image label `xcode-27`, arm64, Xcode 27.2 build 27B52 installed, default 27.1; $0.062 per standard macOS minute; $12 monthly allowance on the Free plan, about 193 minutes; read 2026-12-16 from docs.github.com and the runner-images readme); until E07 the local sequence `scripts/ci-local.sh` is the check (55 s on a clean export, exit 0). Details and sources: `docs/v2/ci-verdict.md`. Author sign-off: PENDING (Vadim).
- Proposed (not a Decision): 2026-12-16 — Menu bar (OQ-5, E01A-REQ-21..23): in-process renders show a plain SwiftUI `foregroundStyle` glyph in `MenuBarExtra` as system-tinted monochrome (category color ignored), while `.symbolRenderingMode(.palette)` and pre-colored non-template `NSImage` glyphs are colored in light and dark, in `MenuBarExtra` and in `NSStatusItem`. Real light/dark screenshots, glyph plus live text, wallpaper translucency: PENDING author run. Details: `docs/v2/menubar-signing-verdict.md`. Author sign-off: PENDING (Vadim).
- Proposed (not a Decision): 2026-12-16 — Signing (OQ-9, E01A-REQ-24..26): ad-hoc `SMAppService.mainApp.register()` returned `enabled` without a dialog; notification permission prompt, banner, start after logout/login and survival over a rebuild: PENDING author run (6-step, 15-minute script in the same note). Author sign-off: PENDING (Vadim).
- Finding: 2026-12-16 — the app-hosted `TimeTrackerTests` run launches the real app, which opens the live store (INV-12); `scripts/ci-local.sh` redirects the host's home with `TEST_RUNNER_CFFIXED_USER_HOME`. Two earlier runs on the author's Mac opened the live store before the guard; see `docs/v2/ci-verdict.md`, section Live store guard. E02 and any CI workflow must keep the redirect or give the app a test store override.
- Decision: 2026-12-16 — OQ-4 (spike 1.1): checksum **match**. The v1 fixture written by tag `v1-0.1.1` code opens through the exact `SchemaV1` (store metadata hashes equal the model hashes on two fresh copies; a migration plan starting at `SchemaV1` opens it). E02 builds one lightweight V1 → V2 stage; the AD-5 converter is not needed. Author sign-off: PENDING (Vadim).
- Decision: 2026-12-16 — store-version detection (spike 1.1, REQ-07): Core Data store metadata compared with each schema's model (`StoreMetadata.compatibility`, test `versionDetectionTellsV1FromAnotherSchema`). E02 reads it on a snapshot or temporary copy, not on the live file. Author sign-off: PENDING (Vadim).
- Decision: 2026-12-16 — snapshot method (spike 1.2): `VACUUM INTO` recommended over the backup API; both restore the fixture with 0 UUID, field, tag and link diffs and keep the WAL-only entries. `VACUUM INTO` is one statement and writes a true single file; AD-6 wording needs "or `VACUUM INTO`". Author sign-off: PENDING (Vadim).
- Decision: 2026-12-16 — measurement method (spike 1.3, AD-19): [fixed-seed 50k store, five warm-ups and 50 measured runs](../../../../docs/v2/measurement.md). v1 `palette.open` p95 was 2,077 ms and 2,229 ms on repeat with zero repeat timeouts. Author sign-off: PENDING (Vadim).
- Decision: 2026-12-16 — AD-4 (spike 1.3): no `#Index` on `SchemaV2` `start` or `end`. Month fetch p95 was 11 ms warm and 10 ms in a fresh context, below the 250 ms trigger. Author sign-off: PENDING (Vadim).
- Decision: 2026-12-16 — OQ-22 (spike 1.3): the `#Index` probe produced fetch indexes without uniqueness constraints. The indexed model loaded in a local CloudKit model validation probe, which rejected the uniqueness control. Author sign-off: PENDING (Vadim).
