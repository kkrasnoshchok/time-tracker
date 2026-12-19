---
type: epic
title: "Store and upgrade"
parent: initiative-time-tracker-v2
covers: [E02, CAP-1, CAP-2, CAP-8]
okrs: [OKR-4, OKR-2, OKR-5]
invariants: [INV-1, INV-2, INV-3, INV-4, INV-5, INV-6, INV-7, INV-8, INV-9, INV-11, INV-12, INV-13, INV-16, INV-17]
sources:
  - _bmad-output/initiative-time-tracker-v2/initiative-time-tracker-v2.md
  - _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md
companions:
  - docs/application-design.md
  - _bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md
  - docs/v2/measurement.md
refined: true
risk: high
---

# Store and upgrade

## Description

The v2 schema (Activity, category symbol and archive, no tags), the migration behind a verified snapshot that keeps v1 tag data, the restore path that replaces `fatalError`, atomic start/stop/switch, the export column change, and reads off the main actor. Every later epic builds on this store. Parent: [initiative-time-tracker-v2](../../initiative-time-tracker-v2.md), PRD section [Epic map](../../prd-time-tracker-v2/prd-time-tracker-v2.md#epic-map).

## Outcome

The author's v1 data open in v2 with every entry unchanged (tags stay only in the snapshot), the palette shows the same recent items as v1, and a failed open or migration leads to a restore instead of a crash.

## OKRs

| ID | Measure | Baseline | Passable | Good | Excellent | How Measured | Owning Stories |
| --- | --- | --- | --- | --- | --- | --- | --- |
| OKR-4 | Migration and restore drills with 0 diffs over carried fields; tags checked in the snapshot | 0 | fixture + real-store copy | + interruption tests green | + repeatable drill script | Drill output (counts, UUID, field, export, snapshot tag diffs) | S1 (fixture drill), S2 (interruption tests), S3 (export diff) |
| OKR-2 | p95 hotkey → focused palette field, 50k synthetic entries | 2 077 ms (v1, E01a 2026-12-16) | ≤ 300 ms | ≤ 150 ms | ≤ 100 ms | E01a method ([measurement.md](../../../../docs/v2/measurement.md)); read at E02 done | S5 |
| OKR-5 | p95 period change → final numbers, Month, 50k entries | no Stats; Month fetch 10 ms | ≤ 1 s | ≤ 500 ms | ≤ 250 ms | E01a method; store reads only here | S5 |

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
- **INV-11 — Export contract:** The CSV exporter shall write the columns `start,end,duration_seconds,category,title,notes` in the v1 order and value formats.
- **INV-12 — Local only:** The app shall send no user data off the Mac.
- **INV-13 — CloudKit-safe models:** Every v2 model shall use default values, optional relationships and no `@Attribute(.unique)`.
- **INV-16 — Store-level uniqueness:** TimeStore shall check name uniqueness for categories and activities.
- **INV-17 — Tags kept in snapshot:** The pre-migration snapshot shall keep every v1 tag name and entry–tag link for rollback.

## Requirements

Source: PRD [E02 "Saved for this epic"](../../prd-time-tracker-v2/prd-time-tracker-v2.md#e02-store-and-upgrade), [Export compatibility](../../prd-time-tracker-v2/prd-time-tracker-v2.md#export-compatibility-v1-to-v2), the [arch spine](../../arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md) AD-2..AD-13, AD-16..AD-18, and the E01a verdicts of 2026-12-16 (OQ-4 match, `VACUUM INTO`, no index).

- **E02-REQ-01 — Activity model:** SchemaV2 shall add an `Activity` model with UUID, name, archive flag and an optional category link.
- **E02-REQ-02 — Entry activity link:** SchemaV2 shall add an optional `TimeEntry.activity` link.
- **E02-REQ-03 — Category symbol and archive:** SchemaV2 shall add an SF Symbol key and an archive flag to `EntryCategory`.
- **E02-REQ-04 — No tags:** SchemaV2 shall contain no `Tag` model and no `TimeEntry.tags`.
- **E02-REQ-05 — No index:** SchemaV2 shall declare no `#Index` on `TimeEntry.start` or `TimeEntry.end`.
- **E02-REQ-06 — Version detection:** WHEN the app starts, StoreBootstrap shall read the store schema version from store metadata before any container opens the live store.
- **E02-REQ-07 — Snapshot first:** WHEN the store version is SchemaV1, StoreBootstrap shall write and verify a snapshot with a manifest before any migration step.
- **E02-REQ-08 — Staged migration:** StoreBootstrap shall migrate only a staging copy, through one lightweight SchemaV1 to SchemaV2 stage.
- **E02-REQ-09 — Activity backfill:** WHEN the stage finishes, ActivityBackfill shall create one Activity per distinct pair of category and normalized title and link those entries.
- **E02-REQ-10 — Backfill repeat:** WHEN ActivityBackfill runs a second time, the staging store shall hold the same activities and links as after the first run.
- **E02-REQ-11 (OKR-4) — Upgrade verification:** WHEN staging is migrated, UpgradeVerifier shall report 0 count, UUID, carried-field and category-link diffs against the snapshot.
- **E02-REQ-12 — Default symbol:** WHEN a v1 category migrates, the migration shall give it the default SF Symbol key.
- **E02-REQ-13 — Generation switch:** StoreBootstrap shall activate a verified staging store through a persisted upgrade journal and keep the previous live files.
- **E02-REQ-14 (OKR-4) — Interrupted upgrade:** IF the app stops before activation, THEN the next start shall delete staging and restart the upgrade from the unchanged live store.
- **E02-REQ-15 (OKR-4) — Interrupted activation:** IF the app stops during activation, THEN the next start shall finish activation or move the previous live files back.
- **E02-REQ-16 — Recovery instead of crash:** IF the store or the upgrade fails, THEN the app shall show recovery actions instead of calling `fatalError`.
- **E02-REQ-17 — Restore snapshot:** WHEN the author chooses restore on the recovery screen, the app shall make the latest verified snapshot the live store.
- **E02-REQ-18 — Seed once:** The app shall seed default categories only on a fresh install with no store file.
- **E02-REQ-19 — Tag code removed:** TimeTrackerCore shall hold no tag input, tag draft field, tag palette field, tag start argument or tag export field.
- **E02-REQ-20 — CSV columns:** The CSV exporter shall write the header `start,end,duration_seconds,category,title,notes` with the v1 value formats.
- **E02-REQ-21 (OKR-4) — Export diff:** WHEN the migrated fixture is exported with a fixed now, the CSV shall equal the v1 CSV without the `tags` column.
- **E02-REQ-22 — No SQLite export:** TimeTrackerCore and the app shall hold no SQLite exporter and no SQLite export action.
- **E02-REQ-23 — Switch in one save:** WHEN an entry starts while another runs, TimeStore shall set the previous end equal to the new start in the same save.
- **E02-REQ-24 — Idempotent start:** IF a start carries the UUID of an existing entry, THEN TimeStore shall return that entry and write nothing.
- **E02-REQ-25 — Rollback:** IF a save fails, THEN TimeStore shall roll back every change of that operation before it rethrows the error.
- **E02-REQ-26 — Title history:** WHEN an Activity is renamed, TimeStore shall keep every entry `title` unchanged.
- **E02-REQ-27 — Activity category:** IF an entry links an Activity, THEN TimeStore shall keep the Activity category equal to the entry category.
- **E02-REQ-28 — Name uniqueness:** TimeStore shall reject a category name, or an activity name in one category, whose normalized key already exists.
- **E02-REQ-29 — Off-main reads:** StoreReader shall serve recent-activity and period reads off the main actor and return only Sendable value snapshots.
- **E02-REQ-30 — Stale results:** IF a read result carries an older revision or request key than the current one, THEN the view model shall drop it.
- **E02-REQ-31 — Recents parity:** WHEN the palette opens on the migrated fixture, the palette shall list the same recent items as v1 on that fixture.
- **E02-REQ-32 (OKR-2, OKR-5) — Readings:** WHEN the epic is done, the author shall record `palette.open` and Month read p95 on 50k entries with the E01a method.

## Story Coverage Matrix

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **S1** (entry 1) | v1 fixture → verified snapshot → staged V1→V2 stage → backfill → verifier, 0 diffs (Core only) | E02-REQ-01..12 | INV-3, INV-4, INV-5, INV-7, INV-12, INV-13, INV-16, INV-17 | OKR-4 (fixture drill) |
| **S2** (entry 2) | Generation switch with upgrade journal; interruption tests before and during activation | E02-REQ-13..15 | INV-5, INV-6, INV-7 | OKR-4 (Good band) |
| **S3** (entry 3) | The app opens v1 data as v2: bootstrap in `AppEnvironment`, recovery screen, seed once, tags and SQLite export gone, CSV v2 | E02-REQ-16..22 | INV-6, INV-9, INV-11, INV-12, INV-17 | OKR-4 (export diff) |
| **S4** (entry 4) | One save per intent: switch, idempotent start, rollback, activity rules, uniqueness | E02-REQ-23..28 | INV-1, INV-2, INV-3, INV-8, INV-16 | — |
| **S5** (entry 5) | Off-main reads with revisions, recents parity, readings on 50k | E02-REQ-29..32 | INV-3, INV-12 | OKR-2, OKR-5 |

## Done when

- A migration drill on the E01a fixture keeps every UUID, time, title, note, category link and raw `colorHex` (INV-7, OKR-4).
- The v2 schema has no `Tag` model and no `TimeEntry.tags`; the verified pre-migration snapshot holds every v1 tag name and entry–tag link (INV-17).
- After migration the fixture holds one Activity per distinct pair of category and normalized title, and the palette's recent list equals v1's for the same fixture.
- Interruption tests before and after generation activation pass, and a failed save rolls back the whole operation (INV-8).
- Opening a damaged store shows recovery actions instead of `fatalError` (INV-6).
- The CSV export of the migrated fixture equals the v1 CSV export with the `tags` column removed, for the same UUID set and fixed `now` (INV-11); `SQLiteExporter` and its tests are deleted (Decision 2026-12-14).
- Recent-activity and period reads on 50k synthetic entries run off `@MainActor` and are timed with the E01a method (OKR-2, OKR-5).

## Boundaries

- Non-goal: palette, journal, stats or menu bar UI — E03a, E03b, E04, E05.
- Non-goal: manual backup and restore UI with preview — E06 (this epic owns only the pre-migration snapshot and the open-failure restore).
- Touch point: v1 `Models.swift`, `TimeStore+Entries.swift`, `AppEnvironment.swift` — changed here; one owner for models and `project.yml` during integration.
- Touch point: Core tag code (`TagInput`, tag fields of `EntryDraft`, `ExportRow.tags`, the `tags` column in `CSVExporter`, and the whole `SQLiteExporter`) — removed here because the schema change breaks it, incl. the tag fields of `PaletteCommand` and the tag argument of the store start path; how the palette reads `#` text afterwards follows EXPERIENCE.md in epic-palette-note-luminous.

## References

- parent — _bmad-output/initiative-time-tracker-v2/initiative-time-tracker-v2.md, section Capabilities
- prd — _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md, section Epic map (E02)
- prd — _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md, section Shared nouns and seams
- prd — _bmad-output/initiative-time-tracker-v2/prd-time-tracker-v2/prd-time-tracker-v2.md, section Export compatibility (v1 to v2)
- design — docs/application-design.md, section 4. Данные

## Notes

- Waits on epic-spikes because: spike 1 decides between a lightweight `SchemaMigrationPlan` and an explicit converter, and fixes the snapshot and measurement methods.
- Decision: 2026-12-14 — tags are removed from v2 completely, export column included; the snapshot keeps them for rollback.
- Decision: 2026-12-14 — Winston runs `arch-spine` before this epic is refined (next BMAD step, separate session).
- Decision: 2026-12-14 — the SQLite export is removed from v2; CSV is the only export; the pre-migration snapshot is a backup, not an export, and stays.
- Architecture: follow arch-spine-time-tracker-v2 AD-2..AD-13, AD-16..AD-18 (../../arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md).
- Decision: 2026-12-16 — Sofia (headless, delegated by the orchestrator) refined the epic without a `prd-epic` or `arch-epic`: personal stakes; the PRD saved lines, the arch spine and the E01a verdicts settle the build questions. Exact attribute names are written as Assumptions below.
- Decision: 2026-12-16 — the E01a verdicts are taken as inputs while their author sign-off is PENDING: OQ-4 match (one lightweight stage, no converter), snapshot by `VACUUM INTO`, no `#Index` (Month p95 10 ms). If the author rejects one, S1 is re-planned.
- Decision: 2026-12-16 — slicing: five stories in one ordered lane (they share `Schema/`, `Upgrade/`, `Store/`). S1 proves the riskiest path (fixture to verified V2 staging) in Core only; S2 adds activation and interruption as its own failure domain; S3 switches the app to V2 and removes tags and the SQLite export together, because the schema switch breaks that code; S4 and S5 change the write and read paths.
- Assumption: SchemaV2 attribute names: `Activity {id, name, isArchived, category, entries}`, `EntryCategory.symbolName` (default `"circle.fill"`) and `EntryCategory.isArchived`, `TimeEntry.activity`; delete rules nullify. Confirm with the author.
- Assumption: the default SF Symbol for every migrated category is `circle.fill` until EXPERIENCE.md names one per tone (review M2).
- Assumption: snapshot folder and manifest follow AD-6 (`Snapshots/<UTC>-s1/store.sqlite` + `manifest.json` with format version, schema version, app version, created at, entry, category, tag and tag-link counts, running entry UUID, SHA-256); `upgrade-state.json` holds the AD-7 states.
- Assumption: ActivityBackfill links migrated entries to their Activity (spine assumption for OQ-17).
- Decision: OQ-17 — backfill links the migrated titled entries to their category-scoped Activity. The original title remains on each entry.
- Decision: OQ-18 — verify recent names on the migrated fixture against the v1 sequence ranked by use count and last use. The author still verifies the palette interaction.
- Decision: OQ-20 — recovery exports from the latest verified snapshot with the V2 CSV format. A damaged store goes to diagnostics with its bytes preserved.
- Open question: OQ-16 — where is the built v1 0.1.1 `.app` kept? Author; before the first E02 merge (AD-20).

- Decision: 2026-12-16 — E02 uses the technical results of spikes 1.1–1.3. The parent epic-wide gate is replaced by the pinned story dependencies. The 1.4 menu-bar/signing and 1.5 CI manual work remains in E01a. The spike 1.3 focus signal still needs author confirmation before using it as a final OKR result.
