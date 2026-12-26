# Personal upgrade and rollback

## Before upgrading

1. Quit v1 and keep a copy of the v1 application. Copy the Time Tracker support directory, including `store.sqlite` and any `-wal` / `-shm` files, into a separate folder. Keep that folder as the original.
2. Build v2 and open a second copy with the Debug build's `-TTStorePath /absolute/path/to/store.sqlite` argument. Check the Journal, active timer, report time zone and CSV export before opening personal data with v2.
3. For an update of the installed app, run `scripts/install.sh` after quitting Time Tracker. It stages a signed Release build, increments the build number, creates a pre-install database backup when a store exists, and prints the path to the saved previous app. Keep both paths for rollback.
4. On its first open of a v1 store, v2 writes a verified snapshot under `Snapshots` before activating the migrated store. The upgraded store and CSV omit tags. The v1 snapshot keeps tags and their links. Keep it with the v1 build if you need tags or want to roll back.

## Restoring a backup in v2

In Settings, choose **Create backup…** to make a verified backup. To restore, choose **Restore backup…**, select the backup folder and confirm the date, entry count and running timer status. The app quits. On next launch it backs up the current store in `Snapshots` before activating the selected backup. After restoring, check a known entry and the active timer.

## Rolling back to v1

Quit v2. Save its support directory and export any time entered since upgrading as CSV. In a separate support directory, copy the pre-upgrade snapshot's `store.sqlite` by itself. Use a fresh directory so that no older WAL or SHM attaches to the restored file. Open it with the saved v1 build and verify the tag list, a tagged entry and the active timer. To use that copy as the personal v1 store, keep the current support directory under a separate name before putting the restored directory in its place. Entries made after the snapshot remain in the retained v2 store and CSV.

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
