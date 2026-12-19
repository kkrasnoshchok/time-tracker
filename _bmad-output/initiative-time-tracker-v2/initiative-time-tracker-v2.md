---
type: initiative
title: "Time Tracker v2"
okrs: [OKR-1, OKR-2, OKR-3, OKR-4, OKR-5, OKR-6]
sources:
  - _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md
companions:
  - _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md
  - docs/v2/DESIGN.md
risk: high
---

<!-- Container contract: hold only the reconciled contract — Outcome, OKRs, verbatim Capabilities (`INIT-01..`, `CAP-N`, `E01..`), EARS Invariants, `Done when`, Boundaries, typed `References`, and `Notes`. Keep full PRD prose, journeys, and architecture backlinked in `sources:` or `companions:`. -->

# Time Tracker v2

## Description

The author's local macOS tracker is rebuilt around three jobs: start a new activity and add a note in seconds, correct time and notes in place in the journal, and see a day, week or month in a Stats tab. The upgrade keeps every v1 entry; tags leave v2 and stay only in the pre-migration snapshot. Contract: [prd-time-tracker-v2](prd-time-tracker-v2/prd-time-tracker-v2.md) (draft); design: [docs/v2/DESIGN.md](../../docs/v2/DESIGN.md).

## Outcome

The author starts, notes, corrects and reviews the whole working day in v2 as the only tracker for at least 5 working days with 0 lost or damaged entries (OKR-6 Passable).

## OKRs

| ID | Measure | Baseline | Passable | Good | Excellent | How Measured | Owning Children |
| --- | --- | --- | --- | --- | --- | --- | --- |
| OKR-1 | User actions from hotkey to a running timer for a new activity | not measured | hotkey + typing + 2 confirmations | hotkey + typing + 1 Return | Good + note in the same line | XCUITest action count; E03a done, E07 | epic-palette-note-luminous |
| OKR-2 | p95 hotkey → focused palette field, 50k synthetic entries | not measured | ≤ 300 ms | ≤ 150 ms | ≤ 100 ms | Method from E01a; 50 runs on author's Mac; E02, E07 | epic-spikes, epic-store-and-upgrade, epic-palette-note-luminous |
| OKR-3 | Actions to change time or note of a saved entry | not measured | ≤ 3 | 1 open + 1 save | Good, full keyboard path | XCUITest action count; E04 done | E04 |
| OKR-4 | Migration and restore drills with 0 diffs over carried fields; tags checked in the snapshot | 0 | fixture + real-store copy | + interruption tests green | + repeatable drill script | Drill output (counts, UUID, field, export, snapshot tag diffs); E02 done | epic-spikes, epic-store-and-upgrade, E06 |
| OKR-5 | p95 period change → final numbers, Month, 50k entries | no Stats | ≤ 1 s | ≤ 500 ms | ≤ 250 ms | Method from E01a; E05 done, E07 | epic-spikes, epic-store-and-upgrade, E05 |
| OKR-6 | Consecutive days of real use as the only tracker | 0 | 5 working days, 0 lost entries | 7 days, ≤ 3 blocking remarks | 14 days, no blocking remark | Author's daily log checked against an export; E07 | epic-menu-bar-popover-settings, E07 |

Bands are proposals, not confirmed by the author (OQ-15).

## Capabilities

| ID | Capability / Workstream | Owning Children | OKRs Moved |
| --- | --- | --- | --- |
| CAP-1 | Safe upgrade path: v1 fixture, exact `VersionedSchema`, verified snapshot that keeps tag data, migration, rollback | epic-spikes, epic-store-and-upgrade | OKR-4 |
| CAP-2 | v2 store: Activity, category symbol and archive, no tags, atomic operations, background reads | epic-store-and-upgrade | OKR-2, OKR-5 |
| CAP-3 | Luminous visual system: tokens, 6-step type scale, blue-black dark default, components, motion, guard | epic-palette-note-luminous, epic-contracts-and-mockups (mockups) | OKR-6 |
| CAP-4 | Fast capture: palette with `//` note; menu bar, nudge, popover with `⌃⌥N`, settings, English UI | epic-palette-note-luminous, epic-menu-bar-popover-settings, epic-contracts-and-mockups (EXPERIENCE.md) | OKR-1, OKR-2, OKR-6 |
| CAP-5 | Journal and in-place editing, "+ Add note" | E04 (parked) | OKR-3 |
| CAP-6 | Day projection: boundaries, coverage, gaps, DST | E04 (parked), consumed by E05 | OKR-3, OKR-5 |
| CAP-7 | Statistics, comparison with the full previous period | E05 (parked) | OKR-5 |
| CAP-8 | Data portability: v2 CSV export (v1 CSV format without `tags`; no SQLite export), store backup and restore | E06 (parked), epic-store-and-upgrade (pre-migration snapshot, export column change, SQLite exporter removal) | OKR-4 |
| CAP-9 | Personal delivery: CI, accessibility and language pass, personal week | E07 (parked), epic-spikes (runner check) | OKR-6 |
| E01a | Spikes | epic-spikes | OKR-4 |
| E01b | Contracts and mockups | epic-contracts-and-mockups | OKR-1, OKR-3 |
| E02 | Store and upgrade | epic-store-and-upgrade | OKR-4, OKR-2, OKR-5 |
| E03a | Palette, note and Luminous | epic-palette-note-luminous | OKR-1, OKR-2 |
| E03b | Menu bar, popover and settings | epic-menu-bar-popover-settings | OKR-1, OKR-6 |
| E04 | Journal and editing | parked, not yet sliced | OKR-3, OKR-5 |
| E05 | Statistics | parked, not yet sliced | OKR-5 |
| E06 | Data portability | parked, not yet sliced | OKR-4 |
| E07 | Personal delivery | parked, not yet sliced | OKR-6 |

## Invariants

- **INV-1 — One running entry:** TimeStore shall keep at most one TimeEntry with `end == nil`.
- **INV-2 — Running flag:** The app shall decide that a timer runs only from `end == nil`.
- **INV-3 — Injected clock:** TimeTrackerCore shall read the current time only through `TimeProvider`.
- **INV-4 — UTC storage:** TimeStore shall store every entry boundary as an absolute instant in UTC.
- **INV-5 — Snapshot first:** IF no verified snapshot of the current store exists, THEN the app shall not start a schema migration.
- **INV-6 — No empty reset:** IF the store fails to open, THEN the app shall show a diagnostic with restore and export actions instead of an empty store.
- **INV-7 — Field preservation:** The migration shall keep every v1 UUID, time, title, note, category link and raw `colorHex` unchanged.
- **INV-8 — Atomic operations:** IF a start, stop, switch, edit or delete write fails, THEN TimeStore shall roll back every change of that operation.
- **INV-9 — Draft survives errors:** IF a save fails, THEN the app shall keep the user's typed text in the open field.
- **INV-10 — One day projection:** Journal and Stats shall take day boundaries, totals, coverage and gaps from one shared Core projection.
- **INV-11 — Export contract:** The CSV exporter shall write the columns `start,end,duration_seconds,category,title,notes` in the v1 order and value formats.
- **INV-12 — Local only:** The app shall send no user data off the Mac.
- **INV-13 — CloudKit-safe models:** Every v2 model shall use default values, optional relationships and no `@Attribute(.unique)`.
- **INV-14 — Tokens only:** App views shall take colors, type sizes and motion only from the v2 token layer that `scripts/check-tokens.sh` guards.
- **INV-15 — English UI:** The app shall show interface strings only in English; user titles, notes and export columns stay untranslated.
- **INV-16 — Store-level uniqueness:** TimeStore shall check name uniqueness for categories and activities.
- **INV-17 — Tags kept in snapshot:** The pre-migration snapshot shall keep every v1 tag name and entry–tag link for rollback.

## Done when

- A migration and a restore drill on the v1 fixture and on a copy of the real store show 0 UUID, carried-field and export diffs, and the snapshot holds every v1 tag (OKR-4 Passable, INV-5, INV-7, INV-17).
- The author runs UJ-1..UJ-3 of the PRD by keyboard on the migrated store in light and dark themes (OKR-1, OKR-3 Good).
- Signpost timings on 50k synthetic entries meet OKR-2 and OKR-5 Good.
- A fixed dataset gives equal day totals in Journal and Stats (INV-10).
- The personal week log reaches OKR-6 Passable with 0 lost or damaged entries.

## Boundaries

- Non-goal: accounts, team tracking, billing, mobile, Pomodoro or pause, app blocking, automatic activity capture, scores or goals, reconstruction of missed entries, tags.
- Non-goal: CSV/SQLite import (Could), sync between Macs, public release — later, per PRD Scope.
- Touch point: SwiftData / SQLite store files `store.sqlite`, `-wal`, `-shm` — layout; owner: epic-store-and-upgrade.
- Touch point: v1 export format (CSV header and SQLite `entries` with `tags`) — v2 keeps CSV without `tags` and drops the SQLite export; owner: epic-store-and-upgrade (column change, SQLite exporter removal), E06 (atomic write, scope).
- Touch point: KeyboardShortcuts 1.10.0 — global hotkeys, consumed; owner: epic-menu-bar-popover-settings.
- Touch point: saved v1 build 0.1.1 (build 2) — rollback target and the only reader of tag data after the upgrade; owner: author, procedure in E07.
- Touch point: v1 initiative `initiative-time-tracker` — history only, never edited.

## References

- prd — _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md, section Capabilities Matrix
- prd — _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md, section Epic map
- prd — _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md, section Export compatibility (v1 to v2)
- prd — _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md, section Decisions, deferred questions and risks
- design — docs/v2/DESIGN.md, section Design decisions (2026-12-12, user)
- design — docs/application-design.md, section 4. Данные
- experience — docs/v2/EXPERIENCE.md (draft 2026-12-16, author sign-off pending); mockups docs/v2/mockups/index.html
- history — _bmad-output/initiative-time-tracker/initiative-time-tracker.md

## Notes

- Decision: 2026-12-14 — D1: journal, popover, palette and stats follow prototype B (DESIGN.md).
- Decision: 2026-12-14 — D2: a period is compared with the full previous period; the current period is labelled "so far" with "Week in progress · day N of 7".
- Decision: 2026-12-14 — D3: the palette closes right after start; the note comes through `//`, `⌃⌥N`, the 3 s nudge under the menu bar, or "+ Add note" in the journal.
- Decision: 2026-12-14 — tags are removed from v2 completely, export column included; the pre-migration snapshot and the saved v1 build keep tag data for rollback (INV-17).
- Decision: 2026-12-14 — every Must stays Must in the first release.
- Decision: 2026-12-14 — E01 is split into epic-spikes (E01a) and epic-contracts-and-mockups (E01b); E03 into epic-palette-note-luminous (E03a) and epic-menu-bar-popover-settings (E03b). No stories; Sofia slices E01a/E01b separately.
- Decision: 2026-12-14 — the 6-step type scale and blue-black as the default dark theme are confirmed.
- Decision: 2026-12-14 — `docs/v2/` is committed as the design source of truth.
- Decision: 2026-12-14 — the one-BMAD-step-per-session stop in `_bmad/custom/*.toml` was overridden by the orchestrator brief, which asked for the PRD and the first slice in one run.
- Done 2026-12-14: Winston `arch-spine` draft at arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md. Former next step: Winston `arch-spine` before E02 refinement (schema without tags, migration path, `ModelActor`, DayProjection ownership), in a separate session — not run in the 2026-12-14 decision pass (one BMAD step per session).
- Parked: E04 — Journal and editing; D1 and D3 are decided, not yet sliced; add at the next slice after the architecture spine.
- Parked: E05 — Statistics; D2 is decided, not yet sliced; add at the next slice.
- Parked: E06 — Data portability; not yet sliced; add at the next slice.
- Parked: E07 — Personal delivery; not yet sliced; add at the next slice.
- Parked: CAP-5 — Journal and in-place editing; owner E04.
- Parked: CAP-6 — Day projection; owner E04, consumed by E05.
- Parked: CAP-7 — Statistics; owner E05.
- Parked: CAP-9 — Personal delivery; owner E07 (epic-spikes checks the CI runner only).
- Parked: OKR-3 — Correction cost; owner E04.
- Decision: 2026-12-14 — the SQLite export is removed from v2; CSV is the only export; store snapshots (backup API) stay as backup and restore. The `user_version = 2` assumption is confirmed but has no export to apply to.
- Decision: 2026-12-14 — the English translation of v1 strings sits in E03b; E03a writes its new strings in English from the start (author confirmed).
- Open question: estimate unit of the 32–50 days is unknown — the author does not know (OQ-7; before the re-estimate after E01a slicing).
- Open question: OKR bands for OKR-1..OKR-6 are not confirmed; the author asked to see them (OQ-15).
- Decision: 2026-12-16 — epic-contracts-and-mockups sliced into two stories (capture contract 2.1, correct-and-review contract 2.2); Sally drafted `docs/v2/mockups/` and `docs/v2/EXPERIENCE.md` the same day. Author sign-off: PENDING (Vadim).
- Decision: 2026-12-16 — epic-palette-note-luminous (3 stories) and epic-menu-bar-popover-settings (4 stories) sliced as PRELIMINARY on DESIGN.md and the mockup drafts; both stay `refined: false`; epic `needs` are pinned to entries 2.1, 4.1, 4.2, 1.3 and 1.4.
- Decision: 2026-12-16 — OQ-16..OQ-22 belong to the arch spine; questions from the 2026-12-16 slice are OQ-23..OQ-29.
- Open question: OQ-23..OQ-28 — Sally's proposals for palette grammar, shift limits, `⌘.` in the note field, `⌃⌥N` with no timer, type-role mapping and the idle popover (EXPERIENCE.md, Open questions). Author; before E03a S1 / S2 and E03b S1 / S2.
- Open question: OQ-29 — whether list navigation keys count as actions in OKR-3. Author; before E04 reads OKR-3.
