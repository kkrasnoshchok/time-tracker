# Personal upgrade and rollback

## Before upgrading

1. Quit v1 and keep a copy of the v1 application. Copy the Time Tracker support directory, including `store.sqlite` and any `-wal` / `-shm` files, into a separate folder. Keep that folder as the original.
2. Build v2 and open a second copy with the Debug build's `-TTStorePath /absolute/path/to/store.sqlite` argument. Check the Journal, active timer, report time zone and CSV export before opening personal data with v2.
3. For an update of the installed app, run `scripts/install.sh` after quitting Time Tracker. It stages a signed Release build, increments the build number, creates a pre-install database backup when a store exists, and prints the path to the saved previous app. Keep both paths for rollback.
4. On its first open of a v1 store, v2 writes a verified snapshot under `Snapshots` before activating the migrated store. The upgraded store and CSV omit tags. The v1 snapshot keeps tags and their links. Keep it with the v1 build if you need tags or want to roll back.

## Restoring a backup in v2

In Settings, choose **Create backup…** to make a verified backup. To restore, choose **Restore backup…**, select the backup folder and confirm the date, entry count and running timer status. The app quits. On next launch it backs up the current store in `Snapshots` before activating the selected backup. After restoring, check a known entry and the active timer.

## Rolling back to v1

Use an actual v1 build and a schema 1 snapshot from the migration, usually named `Snapshots/<UTC timestamp>-s1` with an optional uniqueness suffix. The app saved by the installer may already be a v2 build. A pre-install backup under `Backups` may also use schema 2.

1. Export entries added since the snapshot as CSV if you need them, then quit Time Tracker v2.
2. In `~/Library/Application Support`, rename the existing `TimeTracker` directory to a name that does not exist, such as `TimeTracker-v2-saved`. Keep the entire directory, including its `store.sqlite`, any `store.sqlite-wal` or `store.sqlite-shm`, and `Snapshots`.
3. Create a new, empty `~/Library/Application Support/TimeTracker`. Copy only `store.sqlite` from the saved directory’s verified `Snapshots/<UTC timestamp>-s1` folder into it. Leave any WAL and SHM files in the saved directory. The snapshot is a standalone SQLite file.
4. Launch the saved v1 build. It opens `~/Library/Application Support/TimeTracker/store.sqlite` by design. Verify the tag list, a tagged entry and the active timer.
5. To return to the preserved v2 store, quit v1, rename its `TimeTracker` directory to another unused name, and rename `TimeTracker-v2-saved` back to `TimeTracker` before launching v2.

If you set `TT_SUPPORT_DIR` when running the installer, point it to the directory containing the existing `store.sqlite`. For a first install without a database, leave the override unset.

## Personal week

Use v2 as the only tracker for five working days. Each day, log the date, any blocking problem and the count of lost or damaged entries. Compare the log with the final CSV export. The proposed Passable threshold is five working days and zero lost or damaged entries.

| Date | Blocking problems | Lost or damaged entries |
|---|---|---|
| | | |

## VoiceOver checks

| Surface | What to listen for | Result |
|---|---|---|
| Menu bar and popover | Running item reads title, category and elapsed minutes. The popover reads the seconds on focus. Hotkey opens the note field. | Pending |
| Palette | Input, category completion, selected suggestion and named errors have distinct announcements. | Pending |
| Journal | A long row announces its duration and status. Moving selection announces the selected row. Opening an entry reaches its editor. | Pending |
| Settings | Each recorder announces its action, assigned shortcut and conflict error. | Pending |
| Stats | Chart days have dates and totals. The keyboard can reach the table and open a filtered Journal. | Pending |
