---
title: "Time Tracker v2 — Architecture Spine"
template: arch-spine
label: "Architecture Spine"
version: 1.0.0
category: delivery
status: draft
created: "2026-12-14"
updated: "2026-12-14"
stakes: personal
mode: headless
altitude: initiative
parent: initiative-time-tracker-v2
sources:
  - _bmad-output/initiative-time-tracker-v2/initiative-time-tracker-v2.md
  - _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md
  - _bmad-output/initiative-time-tracker-v2/tickets/tickets.toml
  - _bmad-output/initiative-time-tracker-v2/tickets/epic-spikes/epic-spikes.md
  - _bmad-output/initiative-time-tracker-v2/tickets/epic-contracts-and-mockups/epic-contracts-and-mockups.md
  - _bmad-output/initiative-time-tracker-v2/tickets/epic-store-and-upgrade/epic-store-and-upgrade.md
  - _bmad-output/initiative-time-tracker-v2/tickets/epic-palette-note-luminous/epic-palette-note-luminous.md
  - _bmad-output/initiative-time-tracker-v2/tickets/epic-menu-bar-popover-settings/epic-menu-bar-popover-settings.md
  - docs/v2/DESIGN.md
  - docs/application-design.md
  - docs/testing.md
  - project.yml
  - Packages/TimeTrackerCore/Package.swift
  - Packages/TimeTrackerCore/Sources/TimeTrackerCore/Store/Models.swift
  - Packages/TimeTrackerCore/Sources/TimeTrackerCore/Store/TimeStore.swift
  - Packages/TimeTrackerCore/Sources/TimeTrackerCore/Store/TimeStore+Entries.swift
  - Packages/TimeTrackerCore/Sources/TimeTrackerCore/Export/ (CSVExporter, SQLiteExporter, ExportRow)
  - user update 2026-12-14 via orchestrator (SQLite export removed; user_version = 2 and E03b translation confirmed)
  - Packages/TimeTrackerCore/Sources/TimeTrackerCore/Journal/ (DayGrouping, JournalViewModel)
  - App/AppEnvironment.swift
  - App/AppModel.swift
  - App/Support/CategoryTone.swift
  - scripts/mutation.sh
  - scripts/coverage.sh
  - personal-orchestrator/.atlas/results/2026-12-10-timetracker-v2-full-plan.md (section 4, review amendments)
  - Apple Developer Forums threads 761735, 769149, 788198, 772903, 805865 (SwiftData versioning and custom-stage reports, read 2026-12-14)
---

# Time Tracker v2 — Architecture Spine

## Table of Contents

- [Context and inherited invariants](#context-and-inherited-invariants) — OKR bounds, INV-1..17, ratified v1 conventions, gaps found in code
- [Coupling radar](#coupling-radar) — cross-epic signals from the PRD "Saved for this epic" notes
- [Design paradigm and boundaries](#design-paradigm-and-boundaries) — Core vs App, writer/reader split, upgrade pipeline, telemetry
- [Invariants and decisions](#invariants-and-decisions) — AD-1..AD-20: schema, upgrade, snapshot, recovery, atomic writes, reads, DayProjection, export, tests, measurement
- [Consistency conventions](#consistency-conventions) — names, files, dates, errors, clocks
- [Stack](#stack) — pinned toolchain and libraries, verified locally
- [Structural seed and operations](#structural-seed-and-operations) — disk layout, upgrade sequence, ERD, folders, gates
- [Contract index](#contract-index) — shared contracts and their owners
- [Capability map](#capability-map) — epics to modules and ADs
- [Explicitly deferred decisions](#explicitly-deferred-decisions) — what waits for arch-epic or spikes
- [Open questions](#open-questions) — OQ-16..OQ-22
- [Assumptions](#assumptions) — every standing headless guess

## Context and inherited invariants

This spine binds every epic of [initiative-time-tracker-v2](../initiative-time-tracker-v2.md) under the [PRD](../prd-time-tracker-v2/prd-time-tracker-v2.md). It is written before E02 refinement, as the PRD [Decisions](../prd-time-tracker-v2/prd-time-tracker-v2.md#decisions-deferred-questions-and-risks) require. There is no parent `arch-enterprise`. Readers: the author, Sofia (slicing), and coding agents running `bmad-build`.

**OKR bounds the ADs must clear** (bands are John's proposals, OQ-15):

| OKR | Passable | Good | Spine levers |
|---|---|---|---|
| Palette latency (OKR-2) | p95 ≤ 300 ms | p95 ≤ 150 ms | AD-11 (off-main reads, cached recents), AD-19 (measurement) |
| Stats latency (OKR-5) | p95 ≤ 1 s | p95 ≤ 500 ms | AD-11, AD-14 (pure projection), AD-4 (index decision before V2 freezes) |
| Upgrade proof (OKR-4) | fixture + real-copy drill, 0 diffs | + interruption tests | AD-5..AD-9, AD-18 |
| Start cost (OKR-1), correction cost (OKR-3), personal week (OKR-6) | — | — | AD-10, AD-12 keep start/switch to one call; no spine-level number |

**Inherited invariants** (cited, not restated): one running entry (INV-1), running flag (INV-2), injected clock (INV-3), UTC storage (INV-4), snapshot first (INV-5), no empty reset (INV-6), field preservation (INV-7), atomic operations (INV-8), draft survives errors (INV-9), one day projection (INV-10), export contract (INV-11), local only (INV-12), CloudKit-safe models (INV-13), tokens only (INV-14), English UI (INV-15), store-level uniqueness (INV-16), tags kept in snapshot (INV-17).

**Ratified brownfield conventions** (read from code on 2026-12-14):
- All logic lives in `Packages/TimeTrackerCore`; `TimeStore` is the only door to SwiftData ([TimeStore.swift](../../../Packages/TimeTrackerCore/Sources/TimeTrackerCore/Store/TimeStore.swift)).
- `TimeStore` is `@MainActor` and writes through `container.mainContext`; every method validates first, then mutates, then saves once.
- Typed throws (`throws(StoreError)`) on store methods; `StoreError` is `Equatable`.
- `TimeProvider` is the only source of "now"; tests use `TestTimeProvider` and a fixed reference day.
- `TimeSpan` is half-open `[start, end)`; touching spans do not overlap.
- Stored `colorHex` is never rewritten; `CategoryTone(storedHex:)` maps it to a tone at render time ([CategoryTone.swift](../../../App/Support/CategoryTone.swift)).
- Quality gates: per-folder line coverage ≥ 90 % (`scripts/coverage.sh`), Muter 16 plus a manual mutation log (`scripts/mutation.sh`, [testing.md](../../../docs/testing.md)), token guard.

**Gaps found in v1 code that the spine closes:**
- `TimeStore.save()` throws `saveFailed` but does not call `context.rollback()`, so a failed save leaves dirty objects in the main context. INV-8 is not met today. Closed by AD-9.
- `AppEnvironment.makeStore()` calls `fatalError` when the store does not open. Closed by AD-8.
- `TimeStore.makeContainer` opens an unversioned schema (`for: EntryCategory.self, Tag.self, TimeEntry.self`). Closed by AD-4 and AD-5.
- `SQLiteExporter.write` deletes the target before it writes. Moot: the SQLite export leaves v2 (Decision 2026-12-14); E02 deletes `SQLiteExporter`, and AD-16 makes the CSV write atomic.
- `DayGrouping` and `JournalViewModel` take `Calendar.current` and filter by start day. Closed by AD-14.
- No git tag marks the v1 build 0.1.1 (build 2) that is the rollback target. Logged as OQ-16.

## Coupling radar

Cross-cutting signals swept from every PRD "Saved for this epic" list (E01a..E07). Single-epic details stay in the epics.

| Signal | Epics that touch it | Settled by |
|---|---|---|
| One snapshot format for the pre-migration snapshot, the open-failure restore, the manual backup and the "snapshot before restore" rule | E01a, E02, E06, E07 | AD-6 |
| One name normalization for the migration backfill, store uniqueness, palette matching and recents | E02, E03a, E04 | AD-13 |
| Store write path for start, switch, resume, stop and note: palette, popover "Switch", journal "+ Add note", `⌃⌥N` | E02, E03a, E03b, E04 | AD-9, AD-10, AD-12 |
| Background reads and stale-result handling: palette recents, journal day, stats period | E02, E03a, E04, E05 | AD-11 |
| Report calendar (zone, Monday start), half-open periods, filter by overlap, midnight split | E04, E05, E06 | AD-14 |
| Error surfaces that keep drafts and never crash | E02, E03a, E03b, E04, E06 | AD-8, AD-17 |
| CSV-only export: row shape without `tags`, atomic file replace; snapshot is not an export | E02, E06 | AD-6, AD-16 |
| Signpost names and the 50k synthetic store for OKR-2/OKR-5 | E01a, E02, E03a, E05, E07 | AD-19 |
| v1 fixture and drill script reused by CI and the upgrade procedure | E01a, E02, E06, E07 | AD-18 |
| Tag removal: Core plumbing first, palette `#` reading later | E02, E03a | AD-3 |

## Design paradigm and boundaries

**Paradigm: functional core, imperative shell, with a single writer.** `TimeTrackerCore` holds every rule, query, projection, upgrade step and exporter. `App/` wires windows, focus, hotkeys, menu bar, String Catalog text and design tokens, and renders view-model state. Pure computations (projection, comparison, parser, verifier diffs, normalization) take value types and one `now`; only `TimeStore`, `StoreReader` and the upgrade pipeline touch disk.

| Module (Core folder unless noted) | Owns | May depend on | Must not depend on |
|---|---|---|---|
| `Domain/` | `TimeSpan`, `TimeProvider`, `NameKey`, `ReportCalendar`, value snapshots | Foundation | SwiftData, App |
| `Schema/` | `SchemaV1` (frozen), `SchemaV2`, `TimeTrackerMigrationPlan`, module typealiases | SwiftData, Domain | Store, App |
| `Store/` | `TimeStore` (writer, `@MainActor`), `StoreReader` (serial background executor), `StoreError`, revision counter | Schema, Domain | App, Upgrade |
| `Upgrade/` | `StoreBootstrap`, `StoreSnapshotter`, `UpgradeVerifier`, `ActivityBackfill`, `GenerationSwitch`, `UpgradeState` | Schema, Domain, SQLite3 | App, Store writes |
| `Report/` | `ReportPeriod`, `DayProjection`, `Comparison` | Domain | SwiftData, App |
| `Export/` | `ExportRow`, `CSVExporter`, atomic file write (CSV only; no SQLite exporter, no `ExportService`) | Domain, Report | App |
| `Palette/`, `Journal/`, `Stats/`, `Hotkey/` | view models and pure helpers | Store, Report, Domain | App |
| `App/` (target) | windows, menu bar, popover, recovery screen, String Catalog, tokens, signposts at UI edges | Core, KeyboardShortcuts | SwiftData directly, `Date()` in logic |

Core entity ownership: `TimeEntry`, `EntryCategory`, `Activity` — `TimeStore` writes, `StoreReader` reads. `StoreSnapshot` and `UpgradeState` — `Upgrade/`. `DayProjection` — `Report/` (owner epic E04). Auth and tenancy: none (one local user, INV-12). Audit: the upgrade journal file and snapshot manifests (AD-6, AD-7).

Telemetry hooks: local `OSSignposter` intervals only (AD-19). No analytics, no network (INV-12).

```mermaid
flowchart TD
  subgraph App["App target (thin shell)"]
    Views[Views: palette, popover, journal, stats, recovery] --> VMs
    Signposts[[OSSignposter at UI edges]]
  end
  subgraph Core["TimeTrackerCore"]
    VMs[View models] --> Writer[TimeStore @MainActor single writer]
    VMs --> Reader[StoreReader background executor]
    VMs --> Report[Report: DayProjection, Comparison]
    Report --> Domain[Domain: TimeSpan, NameKey, ReportCalendar, snapshots]
    Reader --> Schema[Schema: V1 frozen, V2, plan]
    Writer --> Schema
    Boot[Upgrade: StoreBootstrap] --> Schema
    Boot --> Snap[StoreSnapshotter + Verifier]
    Export[Export] --> Domain
  end
  Writer --> Disk[(store.sqlite + WAL)]
  Reader --> Disk
  Snap --> Snaps[(Snapshots/)]
  Boot --> Disk
  App -. no direct SwiftData .-> Disk
```

Settled out: AI and probabilistic boundaries — the system has no LLM, RAG, agent loop or ML component.

## Invariants and decisions

### AD-1 — Core owns logic; App is a thin shell [ADOPTED]
- **Binds:** all
- **Prevents:** rules duplicated in views; untestable logic in `App/`.
- **Rule:** Every rule, query, projection, upgrade step and exporter lives in `TimeTrackerCore`. `App/` holds only wiring, layout, tokens, String Catalog text and system adapters.
- **Why:** CLAUDE.md rule; keeps TDD in `swift test`.

### AD-2 — Frozen versioned schemas
- **Binds:** E01a, E02, every later schema change
- **Prevents:** a v2 edit that silently changes the v1 checksum; two epics editing models in parallel.
- **Rule:** `SchemaV1` (`Schema.Version(1, 0, 0)`) is a byte-for-byte copy of the v1 models in `Models.swift`, `Tag` included, and nobody edits it after E01a. `SchemaV2` (`2, 0, 0`) is the only live schema. App code uses module typealiases (`typealias TimeEntry = SchemaV2.TimeEntry`). Every later change adds `SchemaV3` and a stage; it never edits a shipped schema.
- **Why:** SwiftData matches an existing store by version checksum; a drifted V1 copy has no starting point (forum threads 761735, 769149).

### AD-3 — v2 model shape and tag removal
- **Binds:** E02, E03a, E04, E05, E06
- **Prevents:** tag fields surviving in Core; incompatible guesses about Activity links.
- **Rule:** `SchemaV2` adds `Activity` (UUID, name, archive flag, optional category, optional entries) and gives `EntryCategory` an SF Symbol key and an archive flag. `SchemaV2` adds an optional `TimeEntry.activity`. `SchemaV2` holds no `Tag` model and no `TimeEntry.tags`. Every property has a default and every relationship is optional (INV-13). E02 removes every tag code path in Core (`TagInput`, tag fields of `EntryDraft` and `PaletteCommand`, the tag argument of store start, `ExportRow.tags`). E02 also deletes `SQLiteExporter` and its tests (Decision 2026-12-14: SQLite export leaves v2). E03a decides how the palette reads `#` text, per EXPERIENCE.md.
- **Why:** Decision 2026-12-14 (tags) and PRD E02 notes; exact attribute names are E02 `arch-epic` work.

### AD-4 — SchemaV2 freezes at E02 done, index decision included
- **Binds:** E01a, E02, E05
- **Prevents:** a V3 migration (with its snapshot and drill) only to add an index later.
- **Rule:** E01a measures the Month period read on the 50k synthetic store. IF the measured fetch exceeds half of the OKR-5 Good bound (250 ms), THEN E02 adds `#Index` on `TimeEntry.start` and `TimeEntry.end` to `SchemaV2`. After E02 done, `SchemaV2` does not change.
- **Why:** The plan says "index only the measured bottleneck"; the measurement must come before the freeze, not after.

### AD-5 — Offline staged upgrade before any container opens the live store
- **Binds:** E01a, E02, E06, E07
- **Prevents:** SwiftData migrating `store.sqlite` in place on first open; a half-migrated live store.
- **Rule:** `StoreBootstrap` runs before the app builds any `ModelContainer` on the live path. IF store metadata shows `SchemaV1`, THEN `StoreBootstrap` runs the pipeline: snapshot → verify snapshot → copy to staging → migrate staging → backfill activities → verify staging against snapshot → activate. Only the staging copy is ever migrated. The migration plan holds one lightweight stage V1 → V2. `ActivityBackfill` runs after the stage as ordinary code on a V2 context of the staging store. `ActivityBackfill` is idempotent.
- **Why:** Forum reports show objects created in a custom stage's `didMigrate` that do not persist (thread 805865) and crashes when entities are dropped in custom stages (thread 772903). A plain post-stage step is testable with TDD.
- **Fallback:** IF the E01a spike 1 verdict is "checksum mismatch" (OQ-4), THEN the migrate step becomes a converter: a raw SQLite reader of the v1 tables writes a fresh V2 staging store with the same UUIDs and links. Every other step stays the same, so E02 stories do not depend on the verdict beyond one story.

### AD-6 — One snapshot format for every copy of the store
- **Binds:** E01a, E02, E06, E07
- **Prevents:** a manual backup that a restore cannot read; a plain file copy that misses the WAL (review H2).
- **Rule:** `StoreSnapshotter` writes a snapshot with `VACUUM INTO` (E01a 1.2; the SQLite online backup API is also compatible with this contract) into a single-file database, while no `ModelContainer` holds the source open. Each snapshot is a folder `Snapshots/<UTC yyyyMMdd'T'HHmmss'Z'>-s<schema major>/` with `store.sqlite` and `manifest.json` (format version, schema version, app version, created at, entry count, category count, tag count, tag-link count, running entry UUID, SHA-256 of `store.sqlite`). A snapshot is verified when a temporary copy passes `PRAGMA integrity_check`, opens through its schema, and matches every manifest count and the hash. The app never opens a snapshot file itself; it opens a temporary copy.
- **Why:** One contract serves INV-5, INV-17, the open-failure restore (E02) and the manual backup and restore (E06).

### AD-7 — Generation switch with a persisted upgrade journal
- **Binds:** E02, E06, E07
- **Prevents:** a crash between file moves that leaves no store or a mixed WAL set; restore code that each epic writes differently.
- **Rule:** `GenerationSwitch` writes `upgrade-state.json` atomically before each step (`snapshotted`, `staged`, `verified`, `activating`, `active`). Activation moves the live `store.sqlite`, `-wal` and `-shm` into `Generations/<timestamp>-s<n>/`, then renames the staged single-file store to `store.sqlite`. On launch, `StoreBootstrap` reads `upgrade-state.json` first. IF the state is before `activating`, THEN `StoreBootstrap` deletes staging and starts over. IF the state is `activating`, THEN `StoreBootstrap` completes the rename or moves the previous generation back. The live path `~/Library/Application Support/TimeTracker/store.sqlite` does not change.
- **Why:** Keeps the path the PRD fixes and gives the interruption tests (OKR-4 Good) two exact cut points. E06 restore uses the same switch with a snapshot as the staged file.

### AD-8 — Bootstrap outcome and recovery screen instead of `fatalError`
- **Binds:** E02, E06, E07
- **Prevents:** a crash or an empty store on open failure (INV-6); seeding default categories over migrated data.
- **Rule:** `StoreBootstrap.open()` returns `ready(TimeStore)`, `freshInstall(TimeStore)` or `recovery(RecoveryReport)`. The App shows a recovery screen for `recovery`, with actions: restore the latest verified snapshot, export CSV from that snapshot, show the folder in Finder. The App seeds default categories only on `freshInstall`, which needs no store file and no snapshot. No `fatalError`, `try!` or `precondition` stands in the store, upgrade, snapshot or export paths.
- **Why:** Review H2; today `seedDefaultCategoriesIfEmpty` runs after every open.

### AD-9 — One save per user intent, rollback on failure
- **Binds:** E02, E03a, E03b, E04, E06
- **Prevents:** partial writes (INV-8); dirty context objects that a later unrelated save commits.
- **Rule:** Each user intent (start, switch, resume, stop, add, edit, set note, delete, create category or activity inside a start) is one `TimeStore` method with one `save()`. IF `save()` throws, THEN `TimeStore` calls `context.rollback()` before it rethrows. View models keep the typed draft on any thrown error (INV-9). `TimeStore` stays the only writer and stays on `@MainActor`.
- **Why:** Writes are small and rare; one main-actor writer removes cross-context merge conflicts.

### AD-10 — Caller-generated IDs make create commands idempotent
- **Binds:** E02, E03a, E03b, E04
- **Prevents:** a double Return creating two entries; palette, popover and journal each inventing a different de-duplication.
- **Rule:** Every create command carries a caller-generated UUID that becomes the new entry's `id`. IF an entry with that UUID exists, THEN `TimeStore` returns that entry and writes nothing. Switch is start while an entry runs: `TimeStore` sets the previous `end` equal to the new `start` in the same save. `TimeStore` checks UUID uniqueness in code (INV-13 forbids `.unique`).
- **Why:** PRD E02 note "confirm a start twice → one entry".

### AD-11 — Background reads return value snapshots tagged with a revision
- **Binds:** E02, E03a, E04, E05
- **Prevents:** `@Model` objects crossing actors under Swift 6 strict concurrency; stale stats overwriting fresh ones; a palette that waits on a fetch.
- **Rule:** `StoreReader` uses a serial background executor with a fresh `ModelContext` on the same container per request. `StoreReader` returns only `Sendable` value types (`EntrySnapshot`, `ActivitySnapshot`, `CategorySnapshot`) and takes one `now` per request. `TimeStore` increments an in-memory `revision` after each successful save. A view model drops any result whose request revision or request key (period, zone, filter) is older than its current one. The palette shows cached recents at once and refreshes them after the window has focus.
- **Why:** Review H3; OKR-2 and OKR-5 budgets on 50k entries.

### AD-12 — Title, activity and category rule
- **Binds:** E02, E03a, E04, E06
- **Prevents:** renames that rewrite history; an entry whose activity sits in another category.
- **Rule:** `TimeEntry.title` is the entry's own historical text. A start from an Activity copies the activity name into `title`. An Activity rename does not change any `title`. `TimeEntry.category` is the entry's category of record. IF an entry links an Activity, THEN `TimeStore` keeps the Activity's category equal to the entry's category. Export writes `title` (INV-11).
- **Why:** Review H1 and PRD E02 notes.

### AD-13 — One name key for uniqueness, backfill, matching and recents
- **Binds:** E02, E03a, E04
- **Prevents:** the backfill creating activities that runtime uniqueness then rejects, or the palette missing a migrated activity.
- **Rule:** `NameKey.normalize` (Domain) is the only normalizer. It trims, collapses inner whitespace to one space and case-folds. `TimeStore` uses `NameKey` for category uniqueness and for Activity uniqueness per category (INV-16). `ActivityBackfill` creates one Activity per distinct pair of category and `NameKey(title)`, links those entries, and keeps the first-seen spelling as the name. Recents rank activities with one Core function (use count, then latest start).
- **Why:** PRD E02 "one Activity per distinct pair of category and normalized title".

### AD-14 — DayProjection is a pure Core function over a report calendar
- **Binds:** E04 (owner), E05, E06
- **Prevents:** Journal and Stats totals that differ (INV-10); `Calendar.current` and DST math scattered over view models.
- **Rule:** `DayProjection` takes `[EntrySnapshot]`, a half-open period, a `ReportCalendar` and one `now`, and returns per-day contributions, coverage, gaps and totals. `ReportCalendar` is Gregorian, uses the report zone from Settings, and starts weeks on Monday. Core code never reads `Calendar.current` or `TimeZone.current`. Periods select entries by overlap with `[start, end)`. Journal, Stats and the export filter call the same projection and period types.
- **Why:** Review M5; E05 can start once the projection story lands, before the journal UI.

### AD-15 — Midnight and live values come from one tick
- **Binds:** E03b, E04, E05
- **Prevents:** "Today" that stays on yesterday after midnight; two timers that drift.
- **Rule:** `AppModel`'s one-second tick is the only live clock in the App. WHEN the tick crosses a local day boundary of the `ReportCalendar`, the App asks the open journal and stats view models to reload. Live totals add the running entry's share from the same `now`.
- **Why:** Review L2.

### AD-16 — CSV-only export with atomic file write
- **Binds:** E02 (columns, SQLite exporter removal), E06 (atomic write, scope)
- **Prevents:** a half-written export file; a second export format or an `ExportService` layer creeping back; a snapshot treated as an export.
- **Rule:** v2 has one export format: CSV. `ExportRow` holds no tags. `CSVExporter` writes the header `start,end,duration_seconds,category,title,notes` (INV-11). `CSVExporter` output goes to a temporary file in the target directory. The App replaces the target only after the write succeeds. The export golden check compares v2 CSV with v1 CSV minus the `tags` column, for the same UUID set and a fixed `now`. Store snapshots (AD-6) are backups, not exports, and stay.
- **Why:** Decision 2026-12-14 (user): SQLite export is removed from v2; review L1 for atomic replace. The confirmed `user_version = 2` assumption has no export to apply to and is retired.

### AD-17 — Typed errors in Core, user text in App
- **Binds:** E02, E03a, E03b, E04, E06
- **Prevents:** new Russian or hard-coded strings in Core (INV-15); crash paths for recoverable errors.
- **Rule:** Each Core area throws its own typed error (`StoreError`, `UpgradeError`, `SnapshotError`, `ExportError`). New error cases from E02 on carry no user text in Core. The App maps each case to a String Catalog entry. `StoreError.message` moves to the App during the E03b translation (translation of v1 strings in E03b confirmed by the author, 2026-12-14). [ASSUMPTION: the String Catalog lives in the App target only.]
- **Why:** Keeps the "no Cyrillic in UI" guard on one target.

### AD-18 — Test tiers, fixtures and mutation discipline
- **Binds:** all
- **Prevents:** migration code that only passes on in-memory stores; a v1 fixture regenerated by v2 code; mutation gaps in store and upgrade code.
- **Rule:**
  - Tier 1, pure: Swift Testing, in-memory store, `TestTimeProvider`, no disk.
  - Tier 2, disk: each test gets a fresh temporary directory with real SQLite files and WAL. Snapshot, migration, activation and recovery tests run here.
  - Tier 3, fixture: a committed v1 fixture (`store.sqlite`, `-wal`, `-shm`, `expected.json`) written once by the v1 0.1.1 code. Tests copy it to a temporary directory and never open it in place. v2 code never regenerates it.
  - Interruption tests inject failure through a `FileOps` seam and an `UpgradeStep` hook at each journal state. They use no `sleep` and no real time.
  - The red test comes first for every behavior. Coverage stays ≥ 90 % per Core folder, new folders included.
  - Pure decision helpers (verifier diff, `NameKey`, projection math) live in files that Muter 16 can mutate: ASCII only, no `throws(E) -> T`, no multi-line strings. Store and upgrade files get a manual mutation log in `docs/testing.md`.
- **Why:** `scripts/mutation.sh` skips `TimeStore*.swift` today; risk sits exactly there.

### AD-19 — Measurement of OKR-2 and OKR-5
- **Binds:** E01a (method), E02, E03a, E05, E07
- **Prevents:** each epic timing a different span on a different dataset.
- **Rule:** The App emits `OSSignposter` intervals with subsystem `dev.hesoyam.TimeTracker` and category `perf`. `palette.open` runs from the hotkey handler to the focused activity field. `stats.period` runs from a period change to the final numbers on screen. Each read uses the 50k synthetic store from `SyntheticStore` (Core test support, fixed seed), a Release build, a warm app, and 50 runs; the result is p95. Core-level timings of `StoreReader` and `DayProjection` run in a perf suite that the default `swift test` skips. Signposts stay local (INV-12).
- **Why:** PRD OKR-2/OKR-5 "method fixed in E01a"; the names and dataset are the cross-epic part.

### AD-20 — v1 rollback target is pinned before v2 code lands
- **Binds:** E01a, E02, E07
- **Prevents:** a rollback path that points at a build nobody can rebuild; tag data that no binary can read.
- **Rule:** Before the first E02 story merges, the author pins the v1 0.1.1 (build 2) source with a git tag and keeps the built `.app` outside the repo. The E07 upgrade procedure names both. The v1 fixture generator runs on that tag.
- **Why:** No tag exists today (`git tag` is empty); INV-17 depends on a runnable v1.

Check against OKR and invariants: AD-5..AD-8 keep INV-5, INV-6, INV-7 and INV-17 and serve OKR-4 Passable and Good. AD-9 and AD-10 keep INV-1, INV-2 and INV-8. AD-11 and AD-19 give OKR-2 and OKR-5 a path; neither band is proven until the E01a measurement. AD-14 keeps INV-10. AD-16 keeps INV-11. AD-17 keeps INV-15. No AD adds a network path (INV-12) or a `.unique` attribute (INV-13).

**Conflict with an input:** [DESIGN.md, SwiftUI implementation](../../../docs/v2/DESIGN.md#swiftui-implementation) says category slots are "stored by slot, not by hex". INV-7 and the ratified `CategoryTone(storedHex:)` mapping keep raw `colorHex` in the store; the spine follows INV-7, and the App maps hex to a slot at render time. DESIGN.md should be amended (OQ-19).

## Consistency conventions

| Concern | Convention |
|---|---|
| Model names | `TimeEntry`, `EntryCategory`, `Activity` via typealiases to `SchemaV2`; `SchemaV1` names appear only in `Schema/`, `Upgrade/` and tests |
| IDs | `UUID` on every model; create commands pass the ID in (AD-10); no `@Attribute(.unique)` |
| Time | Stored as absolute `Date` (UTC); "now" only from `TimeProvider`; one `now` per computation; periods half-open `[start, end)` |
| Calendar | `ReportCalendar` passed in; no `Calendar.current` / `TimeZone.current` in Core |
| Names | Compare and de-duplicate only through `NameKey.normalize` |
| Mutations | Only through `TimeStore`; one save per intent; rollback on failure |
| Cross-actor data | Only `Sendable` value snapshots; never pass `@Model` objects off the main actor |
| Errors | Typed throws per area; no user text in new Core errors; no `fatalError` / `try!` in data paths |
| Files on disk | Atomic replace via a temporary file in the same directory; snapshots immutable; tests use a fresh temporary directory |
| Snapshot folders | `Snapshots/<UTC yyyyMMdd'T'HHmmss'Z'>-s<schema major>/` with `store.sqlite` + `manifest.json` |
| Export dates | ISO 8601 UTC, as v1 |
| Signposts | subsystem `dev.hesoyam.TimeTracker`, category `perf`, interval names `<area>.<action>` |
| Tests | Swift Testing; `@Suite` per type; disk tests tagged `.disk`, perf tests tagged `.perf` and skipped by default |
| UI strings | English, String Catalog in the App; user titles, notes and export columns untranslated |
| Commits | `feat(<story>): …` as in CLAUDE.md |

## Stack

Verified on the author's Mac on 2026-12-14 (local commands and `project.yml`; no web check of newer versions was needed, since the stack is fixed).

| Name | Version |
|---|---|
| Xcode | 27.2 (27B52) |
| Swift toolchain | 6.4.2; package `swift-tools-version: 6.2`; Swift 6 language mode, strict concurrency complete |
| macOS deployment target | 26.0 (`project.yml`, `Package.swift`) |
| SwiftData, Swift Testing, OSLog `OSSignposter`, SQLite3 C API | system frameworks of the SDK above |
| System SQLite (CLI, for drills) | 3.54.0 |
| KeyboardShortcuts | 1.10.0, `exactVersion` |
| XcodeGen | 2.49.0 |
| SwiftLint | 0.65.1 |
| Muter | 16 per `docs/testing.md` [ASSUMPTION: the binary is not on PATH now; `muter --version` returned nothing] |

No new third-party dependency enters v2 through this spine.

## Structural seed and operations

**Deployment and environments.** One local app on the author's Mac, ad-hoc signed (`CODE_SIGN_IDENTITY: "-"`), bundle id `dev.hesoyam.TimeTracker`. Environments: tests (in-memory and temporary directories), a drill environment (copies of the fixture and of the real store under a temporary directory), and the live store. No server, no cloud, no metered dependency, so no cost envelope.

**Disk layout** (`~/Library/Application Support/TimeTracker/`):

```text
store.sqlite, store.sqlite-wal, store.sqlite-shm   live store (path unchanged)
upgrade-state.json                                  persisted journal (AD-7)
Staging/                                            working copy during upgrade or restore
Snapshots/<ts>-s1/{store.sqlite, manifest.json}     pre-migration v1 snapshot, kept
Snapshots/<ts>-s2/...                               later snapshots (E06)
Generations/<ts>-s1/                                previous live file set after activation
```

**Upgrade sequence (first v2 launch on a v1 store):**

```mermaid
sequenceDiagram
  participant App
  participant Boot as StoreBootstrap
  participant Snap as StoreSnapshotter
  participant Mig as Migrator + ActivityBackfill
  participant Ver as UpgradeVerifier
  participant Gen as GenerationSwitch
  App->>Boot: open()
  Boot->>Boot: read upgrade-state.json and store metadata
  Boot->>Snap: snapshot live store (backup API)
  Snap-->>Boot: verified snapshot s1 (counts, tags, hash)
  Boot->>Mig: copy s1 to Staging, run V1→V2 stage, backfill
  Mig-->>Boot: staged V2 store
  Boot->>Ver: compare staged with s1
  Ver-->>Boot: 0 UUID / field / link diffs, tags only in s1
  Boot->>Gen: activate
  Gen-->>Boot: live store is V2
  Boot-->>App: ready(TimeStore)
  Note over Boot,App: any failure → recovery(RecoveryReport), live v1 files untouched until activation
```

**Operational envelope.**
- Backups: the pre-migration snapshot is never deleted by the app. [ASSUMPTION: the app keeps the five newest other snapshots; E06 owns retention.]
- Pre-ship gates for the upgrade path: the drill script on the v1 fixture and on a copy of the real store reports counts, UUID diff, field diff, export diff and snapshot tag diff, all zero (OKR-4). The drill runs before the first launch on the real store and before every later schema change.
- Performance gates: AD-19 readings at E02, E03a, E05 and E07.
- CI: none today. E01a records the runner verdict; until E07 sets CI up, the same sequence runs locally (lint, token guard and its tests, `swift test`, coverage, XcodeGen, build, AppTests, drill).
- Privacy: no network calls; signposts and logs stay on the Mac (INV-12).

**Minimal Core scaffold** (new folders only; existing folders stay):

```text
Packages/TimeTrackerCore/Sources/TimeTrackerCore/
  Schema/    SchemaV1.swift, SchemaV2.swift, MigrationPlan.swift, Aliases.swift
  Upgrade/   StoreBootstrap.swift, StoreSnapshotter.swift, UpgradeVerifier.swift,
             ActivityBackfill.swift, GenerationSwitch.swift, UpgradeState.swift
  Report/    ReportCalendar.swift, ReportPeriod.swift, DayProjection.swift, Comparison.swift
Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/
  Fixtures/v1/   store.sqlite, store.sqlite-wal, store.sqlite-shm, expected.json
  Support/       SyntheticStore.swift (50k, fixed seed), TempDirectory.swift, FaultyFileOps.swift
App/Boot/        RecoveryView.swift (renders RecoveryReport)
```

**Core entities (v2):**

```mermaid
erDiagram
  EntryCategory ||--o{ Activity : groups
  EntryCategory |o--o{ TimeEntry : "category of record"
  Activity |o--o{ TimeEntry : "optional link"
  StoreSnapshot ||--|| SnapshotManifest : describes
```

## Contract index

| Contract | Status | Owning epic | Canonical path |
|---|---|---|---|
| `SchemaV1` (frozen copy of v1 models) | planned | E01a, then E02 | `Packages/TimeTrackerCore/Sources/TimeTrackerCore/Schema/SchemaV1.swift` |
| `SchemaV2` and migration plan | planned | E02 | `.../Schema/SchemaV2.swift`, `.../Schema/MigrationPlan.swift`; detail in E02 `arch-epic` |
| Snapshot folder and `manifest.json` | planned | E02 (E06 reuses) | E02 `arch-epic` (`tickets/epic-store-and-upgrade/arch-epic-store-and-upgrade/`) |
| `upgrade-state.json` states | planned | E02 | E02 `arch-epic` |
| v1 fixture and `expected.json` | planned | E01a | `Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/Fixtures/v1/` |
| `EntrySnapshot` and the other value snapshots | planned | E02 | `.../Domain/` |
| `DayProjection` input and output | planned | E04 (E05 consumes) | E04 `arch-epic` |
| Export v2 columns (CSV only) | settled in PRD | E02 (E06 atomic write) | [PRD Export compatibility](../prd-time-tracker-v2/prd-time-tracker-v2.md#export-compatibility-v1-to-v2) |
| Signpost names and the 50k dataset | planned | E01a | AD-19; method note from E01a |
| Palette grammar, error and empty states | planned | E01b | `EXPERIENCE.md` (Sally) |

## Capability map

| Epic | Module location | Governing ADs and conventions |
|---|---|---|
| E01a Spikes | `Schema/SchemaV1`, `Upgrade/StoreSnapshotter` (spike code), `Tests/Fixtures/v1`, `SyntheticStore`, signpost method | AD-2, AD-4, AD-5 (verdict), AD-6, AD-18, AD-19, AD-20 |
| E01b Contracts and mockups | `docs/v2/` mockups, `EXPERIENCE.md` | AD-17 (error surfaces), conventions: UI strings |
| E02 Store and upgrade | `Schema/`, `Upgrade/`, `Store/`, `Export/`, `App/Boot/`, `App/AppEnvironment.swift` | AD-2..AD-13, AD-16, AD-17, AD-18 |
| E03a Palette, note and Luminous | `Palette/`, `App/Palette/`, `App/Design/` | AD-9..AD-13, AD-17, AD-19 |
| E03b Menu bar, popover and settings | `App/MenuBar/`, `App/Settings/`, `Hotkey/`, String Catalog | AD-9, AD-10, AD-15, AD-17 |
| E04 Journal and editing | `Report/DayProjection`, `Journal/`, `App/Journal/` | AD-9, AD-11, AD-12, AD-14, AD-15 |
| E05 Statistics | `Report/ReportPeriod`, `Report/Comparison`, `Stats/`, `App/Stats/` | AD-11, AD-14, AD-15, AD-19 |
| E06 Data portability | `Export/` (CSV), `Upgrade/` (manual backup and restore via snapshot and switch) | AD-6, AD-7, AD-14, AD-16 |
| E07 Personal delivery | CI, drill script, upgrade procedure | AD-18, AD-19, AD-20 |

## Explicitly deferred decisions

| Deferred | Owner | Revisit when |
|---|---|---|
| Exact attribute names, defaults and delete rules of `SchemaV2` | E02 `arch-epic` | E01a spike 1 verdict lands |
| Lightweight stage or converter (OQ-4) | E01a spike 1 | before E02 refinement |
| Whether `SchemaV2` gets `#Index` on `start`/`end` | E01a measurement, AD-4 rule | before the `SchemaV2` story |
| Store-version detection API (Core Data store metadata or a trial V1 open on a copy) | E01a spike 1, E02 `arch-epic` | spike 1 |
| `manifest.json` and `upgrade-state.json` field lists | E02 `arch-epic` | first E02 upgrade story |
| `DayProjection` and `Comparison` types, DST cases, "so far" math | E04 / E05 `arch-epic` | E04 refinement |
| Concurrent edit protection between windows (version check per entry) | E04 `arch-epic` | E04 refinement |
| Editing the start of the running entry (review L4) | E04 with EXPERIENCE.md | E04 refinement |
| Menu bar technology (OQ-5) | E01a spike 2 | before the E03b menu bar story |
| Snapshot retention beyond the pre-migration snapshot | E06 | E06 refinement |
| Manual backup package contents (settings, hotkeys) | E06 | E06 refinement |
| Import | later (Could) | a real import source appears |
| Sync between Macs | later | conflict design for the running entry |

## Open questions

Numbering continues above the PRD's highest open question (OQ-15).

- **OQ-16 — v1 build identity:** which commit is 0.1.1 (build 2), and where is the `.app` kept? Author; before the first E02 merge (AD-20).
- **OQ-17 — Backfill links:** should the backfill also link migrated entries to their new Activity, or only create activities and leave links empty (the earlier plan text)? Author; E02 refinement. The spine assumes links are created.
- **OQ-18 — Recents parity:** v1 ranks titles across categories; v2 ranks activities per category. Is "same recent items" met when the de-duplicated title sequence matches? Author; E02 refinement.
- **OQ-19 — DESIGN.md colour storage:** amend DESIGN.md "stored by slot, not by hex" to "raw hex stored, slot mapped at render"? Author with Sally; E03a.
- **OQ-20 — Recovery export:** is a CSV export from the latest snapshot enough for INV-6, or must the recovery screen export from the damaged store too? Author; E02 refinement.
- **OQ-21 — Muter on PATH:** reinstall Muter 16 or pick another mutation tool for Swift 6.4? Author; E02 first story.
- **OQ-22 — CloudKit and `#Index`:** confirm that `#Index` keeps the models CloudKit-safe (INV-13) before AD-4 adds one. E01a; before the `SchemaV2` story.

## Assumptions

- [ASSUMPTION: an identical `SchemaV1` copy opens the unversioned v1 store by checksum match — forum answers only; E01a spike 1 proves it (AD-2, AD-5).]
- [ASSUMPTION: SwiftData's lightweight stage drops the `Tag` entity and the join table and adds `Activity` and optional attributes without a custom stage (AD-5).]
- [ASSUMPTION: releasing the staging `ModelContainer` lets the backup API read a consistent file; the staged file for activation is always produced by `VACUUM INTO` (AD-6, AD-7).]
- [ASSUMPTION: the v1 store has no external-storage blobs beside `store.sqlite` (no `_SUPPORT` folder) — check in spike 1 (AD-6).]
- [ASSUMPTION: the backfill links migrated entries to their Activity (AD-13, OQ-17).]
- [ASSUMPTION: the String Catalog lives in the App target only (AD-17).]
- [ASSUMPTION: the app keeps the five newest snapshots besides the pre-migration one (Operational envelope).]
- [ASSUMPTION: Muter 16 is the mutation tool, though not on PATH now (Stack, OQ-21).]
- [ASSUMPTION: stakes are personal; the review was one inline rubric pass, no reviewer subagents.]
