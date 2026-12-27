# Measurement method for OKR-2 and OKR-5

Spike 1.3 of E01a exercised this method on 2026-12-16 (AD-19). Author sign-off is pending. E02, E03a, E05 and E07 repeat the approved method and add a row to the result tables. The signposts and results stay on the Mac (INV-12).

## Spans

| Span | Start event | End event | Where |
|---|---|---|---|
| `palette.open` | `PaletteController.show()`, called by the palette hotkey handler (and the menu bar button) | the palette input field holds focus: the run loop turn after the panel became key and focus was requested, or the `@FocusState` change, whichever comes first | `App/Support/PerfSignposts.swift`, `App/Palette/PaletteController.swift`, `App/Palette/PaletteView.swift` |
| `stats.period` | a period change in Stats | the final numbers on screen | defined in `PerfSignposts.statsPeriod`; E05 emits it (v1 has no Stats) |

Both are `OSSignposter` intervals with subsystem `dev.hesoyam.TimeTracker` and category `perf`. Read them in Instruments (os_signpost instrument, filter on the subsystem) or with the DEBUG harness below, which times the same begin and end calls.

## Dataset

- `SyntheticStore` (Core test support, `Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/Support/SyntheticStore.swift`).
- 50 000 entries, seed `0x5EED_2026`, injected clock at 2026-12-01T00:00:00Z.
- 8 categories, 400 titles, 10 % of entries with a short note, no tags.
- The newest entry is running. The other entries are closed, 5–120 minutes long, with gaps of 0–45 minutes, walking back from "now" (about 8 years of data, ~530 entries per month).
- Values come straight from SplitMix64 `next()`, not from `Int.random(in:using:)`, whose algorithm Swift may change between versions.
- Same seed, same store: same count and the same first and last UUID, read back from the saved store (`SyntheticStoreTests`, with a golden check at 500 entries). At 50 000 entries: first (newest) UUID `B4F0864F-96D0-435D-9803-036066D17847`, last (oldest) `3263763B-3D8F-4CDD-88D8-70D5398CA796`.
- The store uses the current models. Once E02 makes `SchemaV2` the live schema, `SyntheticStore` writes V2 and adds activities. The seed and the shape stay the same.

## Statistic

Five warm-up runs are discarded. Then 50 timed runs. The result is the p95 by nearest rank: the 48th of the 50 sorted values. The median and maximum are kept alongside.

## Core-level reading: Month period fetch (OKR-5 until Stats exists)

```bash
mkdir -p /tmp/tt-50k /tmp/tt-run
TT_PERF=1 TT_SYNTHETIC_STORE_OUT=/tmp/tt-50k \
  swift test -c release -Xswiftc -enable-testing --package-path Packages/TimeTrackerCore --filter PerfMeasurement
```

- Suite: `PerfMeasurementTests` (tag `.perf`). The default `swift test` skips it.
- It builds the 50k store on disk in a temporary directory, which takes about 75 s.
- It reads November 2026 (UTC, half-open) with the v1 query `TimeStore.entries(from:to:)`, two ways:
  - **warm**: on the main context;
  - **fresh**: a new `ModelContext` per run, which is the cost of an off-main reader (AD-11).
- `TT_SYNTHETIC_STORE_OUT` keeps a `VACUUM INTO` copy of the store for the app-level reading; an older copy there is replaced.
- The percentile is `Percentile.nearestRank` (Core, `Domain/Percentile.swift`), shared with the app harness.

## App-level reading: `palette.open` (OKR-2)

- **Build.** Release configuration, built with the DEBUG compilation condition (`SWIFT_ACTIVE_COMPILATION_CONDITIONS=DEBUG`). The store-path argument and the harness exist only under `#if DEBUG`, but the code is still optimised. Use a separate derived-data path.
- **Run** on a copy of the 50k store. The live store is never opened.

```bash
cp /tmp/tt-50k/store.sqlite /tmp/tt-run/store.sqlite
<DerivedData>/Build/Products/Release/TimeTracker.app/Contents/MacOS/TimeTracker \
  -TTStorePath /tmp/tt-run/store.sqlite -TTPerfPaletteRuns 50 -TTPerfOut /tmp/tt-run/palette.json
```

- **Arguments** (all DEBUG-only):
  - `-TTStorePath` opens that file instead of `~/Library/Application Support/TimeTracker/store.sqlite` (`AppEnvironment.debugStoreURL`).
  - `-TTPerfPaletteRuns N` (N > 0) waits 2 s after launch, then opens the palette `N + 5` times, 300 ms apart, through the same `show()` the hotkey handler calls. It writes the samples, median, p95, timeouts (10 s) and the "settled" time as JSON and quits (`App/Support/PerfHarness.swift`). A timed run without `-TTStorePath` exits before the app opens its default store.
  - "Settled" is the time from `show()` until the main actor is free again. It is not part of `palette.open`, but it shows main-thread work that still follows focus.
- **What is not counted.** The OS delivery of the key press to the handler is outside the span, as AD-19 defines it.
- **Screen.** The palette appears on screen during the run, about 6 minutes for 55 openings on 50k entries. Do not type during the run.
- **v1 baseline.** It was built from tag `v1-0.1.1` in a temporary worktree with the store-path argument, signposts, and harness patched in. Both runs passed an explicit store copy. The temporary worktree retains the uncommitted instrumentation.

## Results

| Date | Build | Mac | macOS | Reading | p50 | p95 | max |
|---|---|---|---|---|---|---|---|
| 2026-12-16 | v1 0.1.1 (`e57d65d`), Release + DEBUG condition | Mac14,15 | 27.2.1 | `palette.open`, 50k | 2 064 ms | **2 077 ms** | 2 103 ms |
| 2026-12-16 | same | Mac14,15 | 27.2.1 | `palette.open`, 50k repeat | 2 199 ms | **2 229 ms** | 2 234 ms |
| 2026-12-16 | same | Mac14,15 | 27.2.1 | Main actor settled, 50k repeat | 4 261 ms | **4 372 ms** | 4 391 ms |
| 2026-12-16 | same | Mac14,15 | 27.2.1 | `palette.open`, 8-entry fixture (sanity check) | 15 ms | 18 ms | — |
| 2026-12-16 | Core at `72c5759` + spike, `swift test -c release` | Mac14,15 | 27.2.1 | Month fetch, warm main context | 10 ms | **11 ms** | 15 ms |
| 2026-12-16 | same | Mac14,15 | 27.2.1 | Month fetch, fresh context | 10 ms | **10 ms** | 10 ms |
| 2026-12-16 | same | Mac14,15 | 27.2.1 | Month fetch repeat, warm main context, 535 entries | 10 ms | **11 ms** | 11 ms |
| 2026-12-16 | same | Mac14,15 | 27.2.1 | Month fetch repeat, fresh context, 535 entries | 10 ms | **10 ms** | 11 ms |

- **v1 `palette.open` p95 is 2 077 ms on 50k entries, about 7× the OKR-2 Passable bound (300 ms).** On 8 entries it is 18 ms. So the cost grows with the store: `PaletteViewModel.reset()` calls `recentTitles`, which fetches every titled entry on each opening. AD-11 (cached recents, refreshed after focus) is the lever; E03a reads this span again after it.
- The repeat recorded 50 measured openings after five warm-ups, with zero timeouts. The live store modification time matched before and after the repeat.
- **Month fetch p95 is 11 ms, far below the 250 ms threshold of AD-4. Verdict: no `#Index` on `start`/`end` in `SchemaV2`.** `stats.period` is not read yet: there is no Stats screen.
- The two saved synthetic stores agreed on the 50,000-entry count, both endpoint UUIDs, and 535 entries overlapping November 2026 UTC.

## E02 working-tree results

| Date | Build | Reading | p50 | p95 | max |
|---|---|---|---:|---:|---:|
| 2026-12-16 | E02 on `72c5759`, Release + DEBUG condition | `palette.open`, 50k | 40.7 ms | 59.7 ms | 64.8 ms |
| 2026-12-16 | same | Main actor settled, 50k | — | 61.6 ms | — |
| 2026-12-16 | E02 on `72c5759`, `swift test -c release` | Month, background reader with 535 entry snapshots | 77 ms | 79 ms | 82 ms |

E02 measured 50 native palette openings after five warm-ups, with zero timeouts. The run used an explicit copy of the synthetic V2 store. The app now clears the field's focus state on hide and requests focus again on show. A reused field editor on a key panel can also end the span. These signals support the automated comparison. The author still checks the actual first keystroke after a global hotkey and on reopening.

The same opt-in Core command now exercises `StoreReader.period` and includes the transfer of entry snapshots. The period remains November 2026 UTC, with the same seed and 535 matching entries. Palette and Month logs are stored locally under the orchestrator task result. The display of final Stats numbers belongs to E05.

## OQ-22: `#Index` and CloudKit

- **Test.** `PerfMeasurementTests.indexBecomesAFetchIndexWithoutUniqueness` shows that `#Index<Model>([\.start], [\.end])` becomes two Core Data fetch indexes, with no uniqueness constraint. `#Unique` adds one.
- **CloudKit validation probe.** Run outside the test host: inside it, CloudKit mirroring traps without a bundle id. The probe loads `NSPersistentCloudKitContainer`, configured for CloudKit with a made-up container id, on a throwaway file. Results:
  - model with two fetch indexes: loads, no error;
  - same model with a uniqueness constraint (control): rejected with "CloudKit integration does not support unique constraints";
  - plain model: loads.
- **Verdict.** An index keeps the models CloudKit-safe (INV-13). AD-4 needs no index today, though, so `SchemaV2` adds none.

The probe, run with `swift probe.swift` (writes only under the temporary directory):

```swift
import CoreData
func model(index: Bool, unique: Bool) -> NSManagedObjectModel {
    let entity = NSEntityDescription(); entity.name = "TimeEntry"
    entity.managedObjectClassName = NSStringFromClass(NSManagedObject.self)
    let start = NSAttributeDescription(); start.name = "start"; start.attributeType = .dateAttributeType; start.isOptional = true
    let end = NSAttributeDescription(); end.name = "end"; end.attributeType = .dateAttributeType; end.isOptional = true
    let id = NSAttributeDescription(); id.name = "id"; id.attributeType = .UUIDAttributeType; id.isOptional = true
    entity.properties = [id, start, end]
    if index { entity.indexes = [start, end].map { NSFetchIndexDescription(name: "by_\($0.name)",
        elements: [NSFetchIndexElementDescription(property: $0, collationType: .binary)]) } }
    if unique { entity.uniquenessConstraints = [["id"]] }
    let model = NSManagedObjectModel(); model.entities = [entity]; return model
}
for (label, index, unique) in [("index", true, false), ("unique", false, true), ("plain", false, false)] {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("oq22-\(label)-\(UUID()).sqlite")
    let container = NSPersistentCloudKitContainer(name: "Probe", managedObjectModel: model(index: index, unique: unique))
    let description = NSPersistentStoreDescription(url: url)
    description.cloudKitContainerOptions = NSPersistentCloudKitContainerOptions(containerIdentifier: "iCloud.dev.hesoyam.oq22probe")
    container.persistentStoreDescriptions = [description]
    container.loadPersistentStores { _, error in print(label, error.map { "\($0)" } ?? "loads") }
}
```

## Caveats

- The `palette.open` end event is the first of: the `@FocusState` value flips to true, or one run loop turn after the panel became key and focus was requested. It is not a first-responder or pixel check. The 15 ms on a tiny store bounds that overhead; the "settled" column shows work that follows.
- A begin while an interval is still open closes the stale one as "abandoned", so it never stretches into the next reading.
- One Mac, one evening, the author's normal background load. Repeat readings on the same Mac model when comparing epics.

## E03a working-tree results

| Date | Build | Reading | p50 | p95 | max |
|---|---|---|---:|---:|---:|
| 2026-12-17 | E03a S2 palette, first cut, Release + DEBUG condition | `palette.open`, 50k | 94.4 ms | 112.9 ms | 117.5 ms |
| 2026-12-17 | same, after one newest-entry fetch per reload | `palette.open`, 50k | 91.1 ms | 111.8 ms | — |
| 2026-12-17 | same, category names and hexes cached in the view model | `palette.open`, 50k | 25.9 ms | **32.6 ms** | 47.4 ms |
| 2026-12-17 | same, `swift test -c release` | Month, background reader with 535 entry snapshots | 77 ms | 81 ms | 86 ms |

The first cut of the v2 palette regressed `palette.open` to 112.9 ms p95: every option row and chip asked the store for all categories while the panel drew. Doubling up the newest-entry fetch was not the cause (111.8 ms after removing it). With the category names and hexes fetched once per `reload()` the p95 is 32.6 ms, inside OKR-2 Excellent (≤ 100 ms). Same seed, 50 openings after five warm-ups, zero timeouts, settled p95 34.0 ms; the 50k store matched the golden first and last UUID.

## E04 working-tree results: OKR-3 route count

Scripted in Core (`Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/OKR3RouteTests.swift`, 2026-12-19), through the same `JournalViewModel` and `EntryEditor` calls the inline composer makes. There is no XCUITest target yet, so key presses are not driven through AppKit. Counting rule: an action is an open, an edit (one typed value, one ↑/↓ step or one preset) or a save. List navigation (`↓` to the row, `⇥` between fields) is counted separately, because OQ-29 is still open.

| Route | Actions | Navigation | Band |
|---|---|---|---|
| Change the note (click the row → type → `⌘↩`) | 3 | 0 | Good (≤ 3) |
| "+ Add note" (opens with focus in the note → type → `⌘↩`) | 3 | 0 | Good |
| Change the end by typing (`↩` → `⇥` → type `14:10` → `⌘↩`) | 3 | 1 | Good |
| Change the end by arrows (J2: `↓` `↩` `⇥` `↑` `↑` `⌘↩`) | 4 | 2 | Passable: 6 key presses after `⌃⌥J` |
| Log a gap with a preset ("+ Log" → `15m` → `⌘↩`) | 3 | 0 | Good |

Not measured: real key handling in the app (focus, `↑↓` inside the time field, `⌘↩` inside `List`). That needs the XCUITest run at E04 done or the author's manual pass.

## E05 working-tree results

The Release build with the DEBUG compilation condition can time native Month transitions on an explicit copy of the synthetic 50k store. In UTC the runner alternates November and October 2026 after five warm-ups. It uses the report's appearance callback for the final numbers and excludes automated key delivery and display scanout.

```bash
TimeTracker -TTStorePath /absolute/path/to/copy/store.sqlite -reportTimeZoneIdentifier UTC \
  -TTPerfStatsRuns 50 -TTPerfOut /absolute/path/to/stats.json
```

| Date | Reading | p50 | p95 | max |
|---|---|---:|---:|---:|
| 2026-12-20 | November fetch and snapshot transfer, Core, Release | 95 ms | 143 ms | 214 ms |
| 2026-12-20 | November and full previous month, Core projection and daily totals, Release | 155 ms | 192 ms | 211 ms |
| 2026-12-20 | October / November transitions in the native Stats window, Release + DEBUG | 186.0 ms | 196.5 ms | 201.5 ms |

The app completed 50 timed samples with zero timeouts. 196.5 ms is within the proposed OKR-5 Excellent band (≤ 250 ms).
