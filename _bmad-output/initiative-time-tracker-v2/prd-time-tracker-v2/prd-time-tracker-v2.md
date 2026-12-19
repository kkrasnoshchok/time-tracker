---
title: "Time Tracker v2"
template: prd
label: "Initiative PRD"
version: 1.7.0
status: draft
created: "2026-12-14"
updated: "2026-12-14"
stakes: personal
mode: headless
sources:
  - personal-orchestrator/.atlas/results/2026-12-10-timetracker-v2-full-plan.md
  - personal-orchestrator/.atlas/results/2026-12-10-timetracker-v2-full-plan-review.md
  - personal-orchestrator/.atlas/results/2026-12-10-timetracker-v2-directions.md
  - personal-orchestrator/.atlas/results/2026-12-10-timetracker-v2-proto.md
  - personal-orchestrator/.atlas/results/2026-12-11-tt-v2-decision-pack.md
  - personal-orchestrator/.atlas/results/2026-12-11-tt-v2-decision-pack/index.html
  - personal-orchestrator/.atlas/results/2026-12-11-tt-v2-design-rework.md
  - personal-orchestrator/.atlas/results/2026-12-12-tt-v2-design-decisions.md
  - personal-orchestrator/.atlas/results/2026-12-12-tt-v2-type-color-lab.md
  - personal-orchestrator/.atlas/results/2026-12-12-tt-v2-DESIGN.md
  - personal-orchestrator/.atlas/checkpoints/2026-12-14-tt-v2-bmad-start.md (user answers 2026-12-14)
  - docs/v2/DESIGN.md
  - docs/application-design.md
  - docs/design.md
  - _bmad-output/initiative-time-tracker/initiative-time-tracker.md
  - _bmad-output/initiative-time-tracker/deferred-work.md
---

# Time Tracker v2

## Table of Contents

- [Problem and users](#problem-and-users) — who, why now, inputs
- [OKRs](#okrs) — six key results with bands, counter-metrics
- [Scope and non-goals](#scope-and-non-goals) — in, later, never; what stays and changes from v1; export compatibility
- [Invariants](#invariants) — INV-1..INV-17, EARS rules every epic inherits
- [Shared nouns and seams](#shared-nouns-and-seams) — entry, activity, projection, snapshot; disk, menu bar, hotkeys
- [Journeys](#journeys) — UJ-1..UJ-4 capture, correct, review, upgrade
- [Capabilities Matrix](#capabilities-matrix) — CAP-1..CAP-9 to E01a..E07
- [Epic map](#epic-map) — E01a, E01b, E02, E03a, E03b, E04..E07, critical path, first epic, saved EARS lines
- [Decisions, deferred questions and risks](#decisions-deferred-questions-and-risks) — decisions of 2026-12-14, open OQ table, risks
- [Assumptions](#assumptions) — every standing headless guess
- [Open questions for the user](#open-questions-for-the-user) — what only the author can answer

## Problem and users

Readers: the author (sole user and builder), Winston and Sofia for the next steps, and coding agents running `bmad-build`. This PRD builds on the v2 plan, its cross-review, the decision pack of 2026-12-11, the design rework, the v2 design contract [docs/v2/DESIGN.md](../../../docs/v2/DESIGN.md), and the author's answers of 2026-12-14. The v1 initiative is done (5 epics, 21 stories) and stays untouched in [initiative-time-tracker](../../initiative-time-tracker/initiative-time-tracker.md).

**Problem.** v1 records time but makes the author's top three jobs slow. Starting a *new* activity and then describing it takes several steps. Correcting time or notes in the evening happens in a side panel. There is no view of where the time went over a day, week or month.

**What v2 is.** A rebuild of the same local macOS menu-bar tracker around three jobs, in the author's priority order: (1) start a new activity from the palette and add a note, (2) correct time and notes in place in the journal, (3) see a day, week or month in a separate Stats tab and compare it with the previous period. v2 also adopts the Luminous design (DESIGN.md, chosen 2026-12-12), prototype B for every screen, and an English-only UI.

**User.** One person: the author, a JS/TS developer learning Swift, who tracks the whole working day. Non-users: teams, clients, billing, other Macs. Public release is a separate decision after personal use.

**Why now.** The v1 design system shipped, and the v2 design and type/color system were approved on 2026-12-11/12; the open product decisions were closed on 2026-12-14. The only unproven risk that blocks all later work is the upgrade of the existing SwiftData store, which v1 did not version.

## OKRs

All bands below are John's proposals for the author to sharpen. [ASSUMPTION: no band was confirmed by the user (2026-12-14: the author asked to see them first); plan figures are hypotheses from the v2 plan, section 2 R16 and section 1.]

**Objective O1 — Capture and correct the day in seconds.**

| ID | Measure | Today | Passable | Good | Excellent | How measured, when read | Epics |
|---|---|---|---|---|---|---|---|
| **OKR-1 — Start cost** | User actions from hotkey to a running timer for a new activity with the default category | v1: hotkey, type, Return (no activity entity, no category chip) — not measured | hotkey + typing + 2 confirmations | hotkey + typing + 1 Return | same as Good, plus a note in the same line (`//`) with no extra step | Scripted count in XCUITest on an isolated store; read at E03a done and at E07 | E03a |
| **OKR-2 — Palette latency** | p95 time from hotkey to a focused palette field, warm app, 50k synthetic entries | not measured | ≤ 300 ms | ≤ 150 ms | ≤ 100 ms | Method fixed in E01a; signpost timing over 50 runs on the author's Mac; read at E02 and E07 | E01a, E02, E03a |
| **OKR-3 — Correction cost** | Actions to change the time or note of a saved entry | v1: select row, edit in side panel, save — not measured | ≤ 3 actions | 1 action to open the inline editor + 1 save | Same as Good, full keyboard path with visible `kbd` hints | Scripted count in XCUITest; read at E04 done | E04 |

**Objective O2 — Upgrade to v2 without losing a single entry.**

| ID | Measure | Today | Passable | Good | Excellent | How measured, when read | Epics |
|---|---|---|---|---|---|---|---|
| **OKR-4 — Upgrade proof** | Successful migration + restore drills on fixtures and on a copy of the real store; diffs over the carried fields (tag data are dropped by decision and checked in the snapshot instead) | 0 (no versioned schema) | 1 drill on the v1 disk fixture and 1 on a copy of the real store, both with 0 field diffs | Passable + interruption tests (before and after activation) green | Passable + Good + a scripted drill that the author can repeat before every later schema change | Drill script output (counts, UUID diff, field diff, export diff, snapshot tag diff); read at E02 done and before the first launch on the real store | E01a, E02, E06 |

Data loss is not a band: zero lost or changed entries is a binary rule (INV-6, INV-7). Tag data leave the v2 store by decision, not by loss: the pre-migration snapshot keeps them (INV-17).

**Objective O3 — See where the time went.**

| ID | Measure | Today | Passable | Good | Excellent | How measured, when read | Epics |
|---|---|---|---|---|---|---|---|
| **OKR-5 — Stats latency** | p95 time from a period change to final numbers, Month view, 50k synthetic entries | no Stats | ≤ 1 s | ≤ 500 ms | ≤ 250 ms | Same method as OKR-2; read at E05 done and E07 | E02, E05 |
| **OKR-6 — Personal week** | Consecutive days of real use of v2 as the only tracker | 0 | 5 working days, 0 lost or damaged entries | 7 days, 0 lost entries, ≤ 3 blocking remarks | 14 days with no blocking remark | Author's daily log (date, remarks, lost entries), checked against an export; read at E07 | E03b, E07 |

**Counter-metrics.**
- Entries edited within 24 h of start for a wrong category keep **OKR-1 — Start cost** honest (a quick start in the wrong category is not a win). Read from the personal-week log.
- Share of starts with an empty note keeps the D3 decision honest: the palette closes at once, so the note depends on `//`, `⌃⌥N`, the nudge and "+ Add note". Revisit the note paths if empty notes exceed half of the starts (decision pack threshold). Read from the store at E07.
- Journal day total equal to the Stats day total for the same filters keeps **OKR-5 — Stats latency** honest (a quick but different number fails; see INV-10).

## Scope and non-goals

**In now (personal v2, all Must of the v2 plan as amended by the cross-review and the user decisions of 2026-12-10 evening; Decision 2026-12-14: every Must stays Must in the first release):**
- Palette with activities, category chip, ghost completion, `-15m` shift, `// note`, create a category from the palette; the palette closes right after start (R01, design rework section 3, D3).
- Activity entity inside a category; title and note per entry (R02, R03).
- Inline editing and manual entry through one composer in the journal (R04).
- Journal with day strip, gaps, summary card (R05), search and filters (R07), prototype B layout (D1).
- Stats tab: Day / Week / Month, comparison with the full previous period, table mode, drill-down to the journal (R06, D2).
- Menu bar with category glyph, name and minutes; popover with seconds, always-visible note, Stop, Switch (R08, D1).
- Settings: hotkeys, theme, report zone, week starts Monday (R09; language selection removed).
- CSV export in the v2 format (the v1 CSV contract without the `tags` column, see [Export compatibility](#export-compatibility-v1-to-v2)) (R10 export part); no SQLite export (Decision 2026-12-14); manual backup and restore of the store with preview (R13).
- Passive "long entry" indicator with the v1 8 h rule (R11 Must part).
- Accessibility (R14), English-only UI with a String Catalog (R15 as amended), performance budgets (R16), privacy (R17).
- Luminous tokens, type set A, the confirmed 6-step type scale, blue-black as the default dark theme, motion tokens from DESIGN.md.

**Later (with what brings it in):**
- Should items of R02, R04, R05, R06, R07, R09, R11, R13 — after the personal week shows a need.
- CSV/SQLite import (R10, now Could) — when a real import source appears.
- Optional local reminder for a long entry (R11 Should) — after a signing decision (OQ-9).
- macOS Shortcuts actions (R12, Could) — after the personal week.
- Sync between Macs — needs a conflict design for the running entry.
- Public release, notarization, distribution — after personal acceptance.

**Never (not this product):** accounts, team tracking, billing, mobile, Pomodoro or pause, app blocking, automatic activity capture, scores, goals or judgments on the user's time, tags (Decision 2026-12-14). Reconstruction of missed entries stays in the backlog, outside v2.

**What stays, changes, is added (v1 → v2):**

| Area | Stays | Changes | Added | Must not change |
|---|---|---|---|---|
| Timer | `end == nil` is the only running flag; at most one running entry; start closes the previous one | — | atomic switch with rollback | no pause state |
| Data | UUIDs, times, `title`, `notes`, raw `colorHex` | category gets an SF Symbol key and archive; `Tag` model and `TimeEntry.tags` are not in the v2 schema | `Activity` entity, versioned schema | v1 rows readable after upgrade |
| Tags | — (the v1 snapshot keeps them for rollback) | removed everywhere: UI, palette `#tag` grammar, v2 schema, `tags` export column (Decision 2026-12-14) | — | v1 snapshot holds every tag name and link (INV-17) |
| Palette | `⌃⌥T`, v1 grammar for category and `-20m` | rich input, ghost chip, completion; closes right after start; `#tag` tokens no longer parsed | `// note`, new category from palette | hotkey fallback on conflict |
| Journal | day grouping | inline composer replaces the side panel; filter by overlap instead of start day; prototype B | gaps, day strip, summary card, "+ Add note" | — |
| Menu bar | text label | glyph + name + `h:mm`, minutes only | popover live card, always-visible note, 3 s nudge | closing a window keeps the timer running |
| Export | CSV: ISO 8601, formula guard, column order of the kept columns | `tags` column removed; CSV write becomes atomic; SQLite export removed (Decision 2026-12-14) | — | order and format of the kept CSV columns |
| Store open | `~/Library/Application Support/TimeTracker/store.sqlite` | `fatalError` in `AppEnvironment.makeStore` becomes diagnostics + restore | snapshot before migration | bundle id `dev.hesoyam.TimeTracker` |
| Language | — | Russian UI → English UI | String Catalog `en` | user titles and notes are not translated |

### Export compatibility (v1 to v2)

Decision 2026-12-14: tags leave v2 completely, export included. The v1-compatible export format therefore changes.

Decision 2026-12-14 (later the same day): the SQLite export leaves v2. CSV is the only export format. The store snapshot (backup API) is a backup, not an export, and stays (INV-5, INV-17, E06 backup and restore).

| Format | v1 (0.1.1) | v2 |
|---|---|---|
| CSV header | `start,end,duration_seconds,category,tags,title,notes` | `start,end,duration_seconds,category,title,notes` |
| CSV values | `tags` holds tag names joined with `;` | the column is absent; the other columns keep the v1 order, ISO 8601 times and the formula guard |
| SQLite | one `entries` table with the CSV columns incl. `tags TEXT NOT NULL`, `PRAGMA user_version = 1` | removed: v2 writes no SQLite export (Decision 2026-12-14) |

Consequences:
- A reader that maps CSV columns by position breaks on v2 files: `title` moves from the 6th to the 5th column. A reader that maps by name only loses `tags`.
- A reader of the v1 SQLite export (for example DuckDB or Python) gets no v2 equivalent; it reads the v2 CSV instead.
- v1 and v2 CSV exports of the same data differ by exactly the `tags` column. Export checks in E02 and E06 compare v2 CSV with v1 CSV with the `tags` column removed, for the same UUID set and a fixed `now`.
- **Migration v1 → v2 and tag data.** The migration does not carry `Tag` records or entry–tag links into the v2 store. The v2 UI and the v2 exports never show them. The verified pre-migration snapshot (INV-5) keeps every tag name and entry–tag link (INV-17). To get tag data back, the author restores the snapshot and runs the saved v1 build, which also exports them in the v1 CSV or SQLite format.
- Palette text that starts with `#` is no longer a tag. How the v2 palette reads such text goes to EXPERIENCE.md (OQ-13).

**Size check.** The plan estimates 32–50 days before reserve (40–63 with 25%); the critical path alone is about 30–46 (decision pack, hypothesis). The unit of these numbers is unknown: the author does not know whether they are author days or agent days (OQ-7, open). For one author who is learning Swift, this is ambitious. Decision 2026-12-14: every Must stays Must; nothing is cut or postponed from the first release. Re-estimate after E01a slicing and the trial migration in E02.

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

Process rules of [CLAUDE.md](../../../CLAUDE.md) (logic in `TimeTrackerCore`, TDD with a failing test first, manual pass once per epic) bind every epic and are not repeated here. **OKR-2 — Palette latency** and **OKR-5 — Stats latency** hold the performance floors; no invariant repeats their numbers.

## Shared nouns and seams

| Noun | What it is | Major states | Record held by |
|---|---|---|---|
| **TimeEntry** | One interval with its own title and note | running (`end == nil`), finished, deleted (undo window) | SwiftData store via TimeStore |
| **Activity** | New in v2: a repeatable subject inside a category, stable UUID | active, archived | SwiftData store |
| **EntryCategory** | Color slot, SF Symbol, order | active, archived (in use), deleted (unused, with undo) | SwiftData store |
| **Tag** | v1 label on an entry; not in v2 (Decision 2026-12-14) | v1 only | pre-migration snapshot (INV-17) |
| **Note** | Multi-line text in `TimeEntry.notes` | empty, draft (unsaved), saved | SwiftData store; draft in view model |
| **DayProjection** | Per-day contributions, coverage and gaps in the report zone | computed, never stored | TimeTrackerCore (owner E04) |
| **Gap** | Positive break between covered parts inside one local day | computed | DayProjection |
| **ReportPeriod** | Half-open `[start, end)` day, week (Monday start) or month in the report zone | current (partial), finished | TimeTrackerCore |
| **Comparison** | A period against the full previous period (D2); a current period carries the "so far" label | with base, no base (zero) | TimeTrackerCore (owner E05) |
| **StoreSnapshot** | Consistent copy of store + WAL via the SQLite backup API, with format and schema version | taken, verified, restored | Files beside the store (owner E02) |
| **SchemaVersion** | `VersionedSchema` v1 (exact) and v2 with a `SchemaMigrationPlan` | v1, migrating, v2 | Store metadata (owner E02) |
| **Design tokens** | Luminous colors, type set A, 6-step type scale, spacing, motion | — | `App/Design/` + asset catalog (owner E03a) |
| **Hotkey settings** | `⌃⌥T` palette, `⌃⌥J` journal, `⌃⌥N` note, `⌘.` stop | default, custom, conflict-rejected | UserDefaults (KeyboardShortcuts); settings UI owner E03b |
| **ExportFile** | CSV file in the v2 format (no SQLite export, Decision 2026-12-14) | written atomically | User-chosen path (owner E06) |

```mermaid
erDiagram
  EntryCategory ||--o{ Activity : groups
  EntryCategory ||--o{ TimeEntry : colors
  Activity |o--o{ TimeEntry : "optional link (v2)"
  TimeEntry ||--o{ DayProjection : "contributes per day"
  DayProjection ||--o{ Gap : contains
```

```mermaid
stateDiagram-v2
  [*] --> Running: start (palette, resume, switch)
  Running --> Finished: stop or next start
  [*] --> Finished: manual entry (composer)
  Finished --> Finished: inline edit (time, note, category)
  Running --> Running: edit title, note, start
  Finished --> Deleted: delete
  Deleted --> Finished: undo
  Deleted --> [*]
```

**Seams.**

| System or contract | What crosses | Other side owned by |
|---|---|---|
| SwiftData / SQLite on disk (`store.sqlite`, `-wal`, `-shm`) | all records; snapshot and restore | Apple framework; layout owned by E02 |
| Saved v1 build (0.1.1, build 2) | rollback target that opens the v1 snapshot, the only way to read or export tag data after the upgrade | author (tag + `.app` kept before the first v2 launch) |
| macOS menu bar (`MenuBarExtra` or `NSStatusItem`) | glyph, name, minutes; popover; nudge | Apple; choice by E01a spike 2 |
| KeyboardShortcuts 1.10.0 | global hotkeys, conflict fallback | third-party library (pinned) |
| UserNotifications, login item | Should features only | Apple; depends on signing (OQ-9) |
| File system (export, backup package) | CSV export, backup files | user-chosen destination |
| CI (none today) | lint, guard, tests, build, migration drill | E01a checks a macOS runner; E07 sets it up |

```mermaid
flowchart LR
  Palette[Palette / Popover / Journal / Stats] --> VM[View models]
  VM --> Core[TimeTrackerCore: TimeStore, DayProjection, Comparison]
  Core <--> Disk[(store.sqlite + WAL)]
  Core --> Snap[(StoreSnapshot)]
  Core --> Export[(CSV export)]
  Hotkeys[KeyboardShortcuts] --> Palette
  MenuBar[Menu bar item] --> VM
  V1[Saved v1 build] -.rollback.-> Snap
```

## Journeys

**UJ-1 — Capture a new activity (author, mid-day).** The author is in another app and starts something new.

```mermaid
flowchart LR
  A[⌃⌥T opens palette, ghost chip shows default category] --> B[Type activity, ⇥ completes or new category offered]
  B --> C[Optional `// note` in the same line]
  C --> D[Return starts; start time fixed; palette closes at once]
  D --> E[Menu bar: glyph + name + minutes; 3 s nudge 'Add note ⌃⌥N']
  E --> F[Later note: ⌃⌥N opens popover with focus in the note, or '+ Add note' in the journal]
  F --> G[⌘. stops, or the next start closes this entry]
```

Epics: E03a (palette, `//` note) and E03b (menu bar, nudge, popover, `⌃⌥N`) on top of E02 (atomic start and switch); "+ Add note" in the journal is E04.

**UJ-2 — Correct the day (author, evening).** Journal (`⌃⌥J`) → pick the day in the day strip → see entries and gaps → open the inline composer on a row, on "+ Add note" for a row without a note, or on "+ Log 20m" for a gap → change time or note → overlap warning offers "Trim" → `⌘↩` saves → day total and summary update. Epics: E04 on E02 and E03a tokens.

**UJ-3 — Review a period (author, end of week).** Stats tab → Day / Week / Month → hero total and comparison with the full previous period, exact ranges shown ("+1h 05m vs full Nov 30 – Dec 6"); a current period says "so far" and "Week in progress · day N of 7" → stacked bars or table → click a bar or category → journal opens with the same period and filter. Epics: E05 on E04's DayProjection.

**UJ-4 — Upgrade to v2 (author, once).** Keep the v1 build → launch v2 → app takes and verifies a snapshot → migrates on a working copy (tag data stay only in the snapshot) → palette shows the same recent activities as v1 → IF anything fails, restore the snapshot and run the saved v1 build. Epics: E01a (proof on fixture), E02 (migration, restore), E06 (manual backup and restore later), E07 (procedure).

## Capabilities Matrix

| ID | Capability | Owning Epics | OKRs Moved |
|---|---|---|---|
| **CAP-1 — Safe upgrade path** | v1 disk fixture, exact `VersionedSchema`, verified snapshot that keeps tag data, migration, rollback to v1 | E01a, E02 | OKR-4 |
| **CAP-2 — v2 store** | Activity, category symbol and archive, no tags, atomic start/stop/switch, background reads | E02 | OKR-2, OKR-5 |
| **CAP-3 — Luminous visual system** | Tokens, 6-step type scale, blue-black dark default, components, motion, guard | E03a | OKR-6 |
| **CAP-4 — Fast capture** | Palette with `//` note (E03a); menu bar, nudge, popover with `⌃⌥N` note, hotkey and theme settings, English UI (E03b) | E03a, E03b | OKR-1, OKR-2, OKR-6 |
| **CAP-5 — Journal and in-place editing** | Day strip, entries, gaps, composer, "+ Add note", categories, search and filters | E04 | OKR-3 |
| **CAP-6 — Day projection** | Day boundaries, contributions, coverage, gaps, DST | E04 (owner), consumed by E05 | OKR-3, OKR-5 |
| **CAP-7 — Statistics** | Periods, comparison with the full previous period, charts, table, drill-down | E05 | OKR-5 |
| **CAP-8 — Data portability** | v2 CSV export (v1 CSV format without `tags`; no SQLite export, Decision 2026-12-14), manual backup and restore of the store with preview | E06, E02 (pre-migration snapshot, export column change, SQLite exporter removal) | OKR-4 |
| **CAP-9 — Personal delivery** | CI, accessibility and language pass, upgrade procedure, personal week | E07, E01a (runner check) | OKR-6 |

## Epic map

IDs and order come from the v2 plan and the decision pack; Decision 2026-12-14 splits E01 into E01a/E01b and E03 into E03a/E03b, as the cross-review asked (M6, H4). Detailed EARS requirements per epic belong in each epic's `prd-epic` or refined epic ticket; the lines under *Saved for this epic* keep the source details, in EARS form where they are rules, with the plan's `R01..R17` ids. The plan's estimates (E01 4–6, E03 6–9) cover both halves of each split and are not re-split here.

```mermaid
flowchart LR
  E01a[E01a Spikes] --> E02[E02 Store and upgrade]
  E01a -- menu bar, signing verdicts --> E03b
  E01b[E01b Contracts and mockups] --> E03a
  E01b --> E03b
  E01b --> E04
  E02 --> E03a[E03a Palette, note, Luminous]
  E03a --> E03b[E03b Menu bar, popover, settings]
  E02 --> E04[E04 Journal and editing]
  E03a -. tokens .-> E04
  E04 -- DayProjection --> E05[E05 Statistics]
  E04 -- filter contract --> E06[E06 Data portability]
  E03b --> E07[E07 Personal delivery]
  E04 --> E07
  E05 --> E07
  E06 --> E07
  classDef crit stroke-width:3px
  class E01a,E02,E03a,E04,E05,E07 crit
```

**Critical path:** E01a → E02 → E03a (tokens) → E04 (DayProjection) → E05 → E07, about 30–46 of 32–50 days (hypothesis; unit unknown, OQ-7). In parallel: E01b with E01a and E02; tokens (part of E03a) with E02; the v1 fixture; pure period math (part of E05). If DayProjection is the first story after E02 (review M5), E05 can start before the journal UI.

**Decision gates.** D1–D3 are decided (2026-12-14), so no epic waits for a product decision. E02 refinement waits for the E01a spike 1 verdict and for Winston's architecture spine (next step, OQ-12 resolved). The first E03a/E03b/E04 UI story waits for EXPERIENCE.md from E01b (OQ-13).

### E01a: Spikes

CAP-1, CAP-9. Proves on a synthetic copy that the v1 store can be opened, versioned and snapshotted, records the menu bar, signing and CI verdicts, and fixes the measurement method, before any v2 code. Done when spike 1 shows the exact v1 schema opening through `VersionedSchema` and a backup-API snapshot with a non-empty WAL restoring with 0 field diffs, tag data included. Moves OKR-4 and the method of OKR-2/OKR-5. Needs nothing. **First epic to take up**, because spike 1 removes the largest risk of the plan and blocks E02.

Saved for this epic:
- Spike 1 (first): disk fixture built by real v1 code with a running entry, entries without category, entries with tags, allowed overlaps, Unicode, long notes, non-empty WAL.
- WHEN the fixture is opened through the exact v1 `VersionedSchema`, the spike shall report whether the checksum matches the unversioned store.
- IF the checksum does not match, THEN the spike shall prove a converter path with a v1-compatible reader into a new v2 store.
- The snapshot shall use the SQLite backup API or `VACUUM INTO`, not a copy of `store.sqlite` alone (review H2).
- WHEN the snapshot is restored, the spike shall show every v1 tag name and entry–tag link unchanged (INV-17).
- Spike 2: colored category glyph in the menu bar through `MenuBarExtra`; fallback `NSStatusItem` (review M2/M3).
- Spike 3: ad-hoc signing (`CODE_SIGN_IDENTITY: "-"`) against notifications and login item (review M4).
- Spike 4: macOS CI runner with pinned Xcode 27.x; without one, the same sequence runs locally.
- Fix the measurement method for OKR-2 and OKR-5 on 50k synthetic entries.
- Choose the BMAD skill path (v7 global vs legacy v6 in `.claude/skills`) before slicing stories (review L6).

### E01b: Contracts and mockups

CAP-3, CAP-4. Fixes the behavior and screen contracts that every UI epic builds on: HTML mockups of prototype B and Sally's EXPERIENCE.md. Done when the mockups show the capture, journal and stats routes in English with no pause states, and EXPERIENCE.md covers palette grammar, errors, empty states and the keyboard map. Moves no OKR band directly; unblocks OKR-1 and OKR-3 work. Needs nothing; runs in parallel with E01a and E02.

Saved for this epic:
- HTML mockups of prototype B for palette, popover, journal and stats (D1): no pause or resume states, English copy, minutes in the menu bar, seconds in the popover (review M1).
- The mockups shall show the palette closing at once after start and the note paths `//`, `⌃⌥N`, the 3 s nudge and "+ Add note" (D3).
- The Stats mockup shall show the comparison with the full previous period, the "so far" label and "Week in progress · day N of 7" (D2).
- Sally's `EXPERIENCE.md` (OQ-13): palette grammar incl. how `#` text reads now that tags are gone, errors such as `-15h` and a start before the previous end, empty states, cheat sheet (`⌘/`), undo, overlap.
- Check `⌘.` and `⌃⌥N` for system conflicts and record the result in EXPERIENCE.md.

### E02: Store and upgrade

CAP-1, CAP-2, CAP-8 (pre-migration snapshot, export column change). Delivers the v2 schema without tags, the migration with a verified snapshot, the restore path and atomic operations, so every later epic builds on v2 data. Done when a migration and a restore drill on the E01a fixture keep every UUID, carried field and link, the snapshot keeps every tag, and interruption and failed-save tests pass. Moves OKR-4, OKR-2, OKR-5. Needs the spike 1 verdict from E01a and Winston's architecture spine.

Saved for this epic:
- The v2 schema shall add an optional `TimeEntry.activity` link and an `Activity` model with UUID, name, category link and archive flag (plan section 4).
- The v2 schema shall add an SF Symbol key and an archive flag to `EntryCategory`.
- The v2 schema shall not contain the `Tag` model or `TimeEntry.tags` (Decision 2026-12-14).
- WHEN the migration finishes, the store shall hold one Activity per distinct pair of category and normalized title (review H1).
- WHEN the migrated palette opens, the palette shall show the same recent items as v1 for the same fixture (review H1).
- WHEN an Activity is renamed, TimeStore shall keep each historical `title` unchanged; export writes `title` (review H1).
- IF the store fails to open, THEN `AppEnvironment` shall show recovery actions instead of calling `fatalError` (review H2).
- Recent-activity and period reads shall run off `@MainActor` (a `ModelActor` or equivalent) (review H3).
- WHEN an entry switches, TimeStore shall set the previous end equal to the new start in one transaction.
- IF the user confirms a start twice, THEN TimeStore shall create one entry.
- Default SF Symbol per migrated category (for example by `CategoryTone`) (review M2).
- No repeated seeding after migration (`seedDefaultCategoriesIfEmpty`).
- Generation switch with tests for interruption before and after activation (plan section 4, item 2).
- Remove the tag code paths in Core that the schema change breaks (`TagInput`, tag fields of `EntryDraft` and `PaletteCommand`, the tag argument of the store start path, `ExportRow.tags`, the `tags` column in `CSVExporter`); export checks compare with v1 CSV minus `tags` (see Export compatibility).
- Delete `SQLiteExporter` and its tests: the SQLite export leaves v2 (Decision 2026-12-14).

### E03a: Palette, note and Luminous

CAP-3, CAP-4 (palette part). Delivers the Luminous tokens and the palette path: activity start, ghost chip, completion, `-15m`, `// note`, new category from the palette, palette closes after start. Done when the author starts a new activity with a `//` note by keyboard only, in light and dark themes, and the token guard passes. Moves OKR-1, OKR-2. Needs E02 store and E01b contracts; tokens can start in parallel with E02.

Saved for this epic:
- WHEN the user presses the palette hotkey, the palette shall focus the activity field (R01).
- The palette shall show the default category as a ghost chip before any typing (design rework).
- WHEN the user starts an entry, TimeStore shall fix the start time before any note input (R03).
- WHEN the user presses Return on a valid input, the palette shall start the entry and close at once (D3).
- WHERE the input contains `//`, the palette shall save the text after `//` as the note of the new entry (D3).
- The palette shall not parse `#` tokens as tags (Decision 2026-12-14); EXPERIENCE.md says how it reads them.
- Re-map the type ramp to the confirmed 6-step scale 11 · 13 · 16 · 20 · 30 · 44 and re-run the contrast table with Luminous values (DESIGN.md, confirmed 2026-12-14).
- Blue-black is the default dark theme; Deep Green stays an experiment (confirmed 2026-12-14).
- New palette strings go into the `en` String Catalog from the first story (R15).

### E03b: Menu bar, popover and settings

CAP-4 (menu bar, popover, settings, language part). Delivers the menu bar item, the start nudge, the popover with the always-visible note and `⌃⌥N`, hotkey and theme settings, and the English UI. Done when the author runs UJ-1 end to end by keyboard, adds a note through `⌃⌥N`, and the state survives a relaunch, in light and dark themes. Moves OKR-1 (note paths after start), OKR-6 (daily use needs the menu bar). Needs E03a, the E01a spike 2 and 3 verdicts, and E01b mockups.

Saved for this epic:
- WHILE a timer runs, the menu bar item shall show the category glyph, name and elapsed time in minutes (R08, user 2026-12-10).
- WHILE the popover is open, the popover shall show elapsed time with seconds.
- WHEN an entry starts, the app shall show a nudge under the menu bar for 3 s: "Started … · Add note ⌃⌥N", or "note saved" if the entry has a note (D3).
- WHEN the user presses `⌃⌥N`, the app shall open the popover with focus in the note field (D3).
- The popover note field shall stay visible and save automatically (DESIGN.md, Components).
- IF a new hotkey conflicts, THEN Settings shall keep the previous working combination (R09).
- Translate about 250 Russian v1 strings from 25 Swift files; add a "no Cyrillic in UI" guard test (user 2026-12-10).

### E04: Journal and editing

CAP-5, CAP-6 (owner). Delivers the prototype B journal by day with gaps, the inline composer for add and edit, "+ Add note", categories, search and filters, and the shared DayProjection. Done when an edit updates the entry and the day totals, an overlap leads to a clear result, and both halves of a midnight-crossing entry open one editor. Moves OKR-3, OKR-5. Needs E02, E03a tokens and E01b mockups.

Saved for this epic:
- WHEN an entry crosses local midnight, the journal shall show the entry in both days with each day's share (R05).
- WHEN the user opens either half, the journal shall open one editor bound to the entry UUID (R04).
- IF an edited time overlaps another entry, THEN the composer shall name the conflicting entry and offer "Trim" (design rework).
- IF a historical overlap is unchanged, THEN the composer shall allow a text-only edit (R04).
- WHEN the pointer is over an entry without a note, the journal shall show "+ Add note", which opens the editor with focus in the note (D3).
- WHILE a filter is active, the journal shall hide gaps (R07).
- The period filter shall select entries by overlap with the period, not by start day (R07; v1 change).
- A category in use can only be archived; an unused one can be deleted with undo (design rework).
- Define behavior when the start of the running entry is edited (review L4).
- DayProjection, `DayGrouping` and `JournalViewModel` move from `Calendar.current` to the report zone (review M5).

### E05: Statistics

CAP-7. Delivers the Stats tab with Day / Week / Month, comparison with the full previous period, charts, table mode and drill-down. Done when a fixed dataset gives the same values in the journal and in Stats, and zero base, overlaps, DST and the current period pass. Moves OKR-5. Needs E02, navigation and DayProjection from E04.

Saved for this epic:
- Stats shall compare a period with the full previous period of the same kind (D2).
- WHILE the period is current, Stats shall label its value "so far" and show "Week in progress · day N of 7" (D2).
- Stats shall show the exact date ranges of both compared periods, for example "+1h 05m vs full Nov 30 – Dec 6" (D2).
- WHEN the comparison has a zero base, Stats shall show the absolute difference and "no comparison base" (plan section 4).
- WHEN the user clicks a bar or category, Stats shall open the journal with the same period and filter (R06).
- Every chart shall have a table equivalent reachable by keyboard (R14).
- Local midnight with the app open: "Today", cache and the running entry's split (review L2).

### E06: Data portability

CAP-8. Delivers the v2 CSV export with atomic file replacement, and manual backup and restore of the store with a preview. No SQLite export (Decision 2026-12-14). Done when the CSV export matches v1 CSV minus the `tags` column for the same UUID set and a fixed `now`, and a failed export leaves the old file intact. Moves OKR-4. Needs E02 and the filter contract of E04.

Saved for this epic:
- IF a CSV export fails midway, THEN the app shall keep the previous target file (review L1; v1 SQLite export deleted the target first, and the SQLite export is removed in v2).
- WHEN a restore starts, the app shall show the snapshot date, entry count and running-entry status before replacing the store.
- WHEN a restore replaces the store, the app shall first save a snapshot of the current store.
- Export scope "All" or "Current filter", with the entry count before saving (R10).
- Import is Could: no import work in this epic.

### E07: Personal delivery

CAP-9. Delivers CI, the accessibility and language pass, the upgrade and rollback procedure, and the personal week. Done when CI or the local equivalent is green, the VoiceOver matrix has recorded results, and OKR-6 reaches Passable. Moves OKR-6. Needs E03a, E03b, E04, E05, E06.

Saved for this epic:
- Pipeline: SwiftLint with zero warnings, token guard and its tests, Swift Testing, XcodeGen, build, AppTests and XCUITest when ready, migration drill (plan section 5).
- Keep v1 quality gates: folder coverage ≥ 90 %, mutation testing, token guard (review M8).
- Close open v1 VoiceOver debts: menu bar, long entry, row selection, palette, errors, hotkey settings (R14; v1 retro items C3, D3).
- Upgrade procedure tells the author that tag data stay only in the snapshot and the saved v1 build.
- Personal week exit: number of days, 0 lost or damaged entries, list of remarks (review M7).
- Pick the Should items with proven use after the week.

## Decisions, deferred questions and risks

**Decisions of the author (2026-12-14).** They replace the working assumptions of the earlier draft; the v2 design record [DESIGN.md, Design decisions](../../../docs/v2/DESIGN.md#design-decisions-2026-12-12-user) is the source.

- **Decision: 2026-12-14 — D1 Layout:** journal, popover, palette and stats follow prototype B.
- **Decision: 2026-12-14 — D2 Comparison:** a period is compared with the full previous period; a current period carries the "so far" label and "Week in progress · day N of 7"; both exact ranges are shown.
- **Decision: 2026-12-14 — D3 Note after start:** the palette closes right after start; the note comes through `//` in the same line, `⌃⌥N` (popover with focus in the note), the 3 s nudge under the menu bar, or "+ Add note" in the journal.
- **Decision: 2026-12-14 — Tags:** removed from v2 completely: UI, palette grammar, v2 schema and the `tags` column of the CSV export. The pre-migration snapshot keeps tag data for rollback (INV-17); see Export compatibility.
- **Decision: 2026-12-14 — SQLite export removed:** v2 exports CSV only; store backup and restore through snapshots stay. The `user_version = 2` assumption is confirmed by the author but has no export to apply to.
- **Decision: 2026-12-14 — Translation:** the English translation of the v1 strings sits in E03b; E03a writes its new strings in English from the start (author confirmed).
- **Decision: 2026-12-14 — First release size:** every Must stays Must.
- **Decision: 2026-12-14 — Epic splits:** E01 → E01a Spikes + E01b Contracts and mockups; E03 → E03a Palette, note and Luminous + E03b Menu bar, popover and settings. No stories yet; Sofia slices E01a/E01b separately.
- **Decision: 2026-12-14 — Type ramp and dark theme:** the 6-step scale 11 · 13 · 16 · 20 · 30 · 44 and blue-black as the default dark theme are confirmed.
- **Decision: 2026-12-14 — Architecture spine:** Winston runs `arch-spine` before E02 refinement, as the next BMAD step in a separate session.
- **Decision: 2026-12-14 — Design source:** `docs/v2/` is committed to git as the design source of truth.

**Open deferred questions.**

| ID | Decision or question | Settled by | Needed by |
|---|---|---|---|
| **OQ-4 — Upgrade path** | Lightweight `SchemaMigrationPlan` or explicit converter | E01a spike 1 | before E02 refinement |
| **OQ-5 — Menu bar technology** | `MenuBarExtra` or `NSStatusItem` for the colored glyph | E01a spike 2 | before the E03b menu bar story |
| **OQ-7 — Estimate unit** | The unit of the 32–50 estimate is unknown; the author does not know whether it is author days or agent days | author (open) | before the re-estimate after E01a slicing |
| **OQ-9 — Signing** | Stay ad-hoc (no reminders, no login item) or get a development identity | E01a spike 3, then author | before any R11 Should work |
| **OQ-13 — EXPERIENCE.md** | Sally writes behavior rules (palette grammar, errors, empty states, keyboard map) | author with Sally, in E01b | before the first E03a UI story |
| **OQ-15 — OKR bands** | Passable / Good / Excellent bands of OKR-1..OKR-6 are not confirmed; the author asked to see them first | author | before E07 reads OKR-6; before E03a reads OKR-1 |

Resolved on 2026-12-14 (see Decisions above): OQ-1 (D1), OQ-2 (D2), OQ-3 (D3), OQ-6 (tags), OQ-8 (type ramp), OQ-10 (release size), OQ-11 (epic splits), OQ-12 (architecture spine), OQ-14 (commit `docs/v2/`).

**Risks to the whole.**

| Risk | What is being done |
|---|---|
| The v1 store is not recognized as v1, or migrates partially | E01a spike 1 on a fixture first; E02 needs a verified snapshot (INV-5) and drills before the real store |
| Double counting or false gaps between Journal and Stats | One DayProjection owned by E04 (INV-10); fixed-dataset test in E05 |
| Colored glyph or focus fails in the system menu bar | E01a spike 2 with an AppKit fallback |
| Scope too large for one author learning Swift, with every Must kept | Re-estimate after E01a slicing and the trial migration in E02; the estimate unit is still unknown (OQ-7) |
| Removing the `tags` column breaks a reader of v1 CSV that maps columns by position; tag data become reachable only through the snapshot and the v1 build | Export compatibility recorded above; INV-17; E07 upgrade procedure names the rollback path |
| Notes are skipped more often because the palette closes at once (D3) | Counter-metric on empty notes; nudge and `⌃⌥N` in E03b, "+ Add note" in E04 |
| Legacy v6 skills shadow v7 skills of the same name | E01a picks the skill path before story slicing |

## Assumptions

- [ASSUMPTION: all OKR bands are John's proposals; no band was confirmed — affects OKR-1..OKR-6 (OQ-15).]
- [ASSUMPTION: the epic IDs and order of the plan stand, with the 2026-12-14 splits E01a/E01b and E03a/E03b; the split of content between the halves follows review M6 and H4.]
- [ASSUMPTION: stakes are personal; no reviewers or polish passes beyond one inline check were run.]
- [ASSUMPTION: the document language is English per `document_output_language` in `_bmad/config.toml`; the author reads the summary in Russian.]
- [ASSUMPTION: `docs/design.md` (Duna style reference) is a v1 mood source and does not bind v2; `docs/v2/DESIGN.md` wins.]

## Open questions for the user

1. **Estimate unit (OQ-7).** The unit of the 32–50 estimate is unknown (the author does not know). It stays open until the re-estimate after E01a slicing; until then the numbers are relative only.
2. **OKR bands (OQ-15).** Accept or change the Passable / Good / Excellent bands for OKR-1..OKR-6, in particular OKR-6 (personal week length). The author asked to see them; they are shown in the OKRs section.
