---
id: SPEC-v2-popover-and-hotkey-bugs
companions: []
sources: []
---

> **Canonical contract.** This SPEC and the files in `companions:` are the complete, preservation-validated contract for what to build, test, and validate. Source documents listed in frontmatter are for traceability — consult them only if you need narrative rationale or prose color this contract intentionally omits.

# v2 bugs: menu bar popover height and hotkey reassignment

## Why

Two independent pains from v2 feedback, both found by the author (sole user) in daily use. (1) The menu bar popover does not follow its content: after a timer is stopped it stays tall and a transparent area shows behind it. (2) Reassigning the palette or Journal hotkey "works badly" (symptoms not recorded), and the glue between Settings, the KeyboardShortcuts library and Core has no tests (deferred from `spec-window-fixes-and-journal-hotkey`). The two bugs share no code; each has its own capabilities, commit subject and acceptance criteria.

## Capabilities

### Bug 1 — popover (commit subject `fix(v2-bug-popover): …`)

- **CAP-1**
  - **intent:** The popover height always equals its content height in every state: idle, timer running, and right after stop.
  - **success:** AC1 the sequence idle → start → stop gives the same popover height as the first idle state. AC2 no transparent area is visible behind the popover in any state (author check, running app). AC3 the layout does not jump when the state changes.
- **CAP-2**
  - **intent:** The size decision lives in a pure helper with no SwiftUI or AppKit views; the view only applies its result.
  - **success:** AC4 the helper has `AppTests` seen failing first and covers idle, running, running-with-title/«долго», and the shrink from running to idle. AC5 the cause found by debugging is recorded in the build notes with the measurement that proves it, and AC1 fails without the fix.

### Bug 2 — hotkeys (commit subject `fix(v2-bug-hotkeys): …`)

- **CAP-3**
  - **intent:** A rejected hotkey assignment, a Reset and a clear never leave either global hotkey dead, and Settings, the library and the Core view-model agree on the stored shortcuts.
  - **success:** AC6 after assigning to A the shortcut held by B (rejected), then rollback, B's hotkey is still registered and fires; the recorder shows A's previous shortcut and the error line names the other action. AC7 Reset to a default held by the other action behaves the same way. AC8 clearing a shortcut and assigning it later works with no restart. AC9 the author reproduces the symptom they saw (see Open Questions) and it is gone.
- **CAP-4**
  - **intent:** The App-side hotkey glue is a testable unit, no longer private code inside `SettingsView`.
  - **success:** AC10 tests, seen failing first, cover `KeyCombo` ↔ `KeyboardShortcuts.Shortcut` round trip for the defaults ⌃⌥T and ⌃⌥J and a shortcut with each modifier. AC11 a test covers the rollback of a rejected shortcut; deleting the rollback line makes it fail. AC12 the deferred-work entry from `spec-window-fixes-and-journal-hotkey` is marked resolved in `deferred-work.md`.

## Constraints

- The popover cause is confirmed with `superpowers:systematic-debugging` before any fix: compare the SwiftUI content's ideal size with the `MenuBarExtra` window frame in each state. No guessing, no patching the symptom.
- Hotkey glue uses only the public `KeyboardShortcuts` calls (get, set, reset, `onKeyDown`). A workaround for the library behavior in Assumptions is tested through a seam over `getShortcut`/`setShortcut`.
- The Core duplicate rule (`HotkeySettingsViewModel`) stays the only place for that rule; its existing tests do not change.
- TDD: a failing test is seen before each fix. Logic goes to `Packages/TimeTrackerCore` when it does not need App types; pure helpers that need `CGSize` or the library live in `App/` with `AppTests`, as `PopoverText` does. "Now" only via `TimeProvider`.
- Swift 6 strict concurrency. Tokens only in UI. Before finishing: `scripts/check-tokens.sh`, `swift test --package-path Packages/TimeTrackerCore`, `xcodebuild test -scheme TimeTracker -destination 'platform=macOS'`.
- Do not touch `docs/v2-backlog.md` or `_bmad-output/planning-artifacts/`. Add both bugs to `docs/feedback.md` under «Баги» in the file's format (what I did → expected → got → how often).
- Build stops after code and its checks. No review in the build session; the session ends with a paste-ready review prompt for a fresh session and a short explanation of the new Swift concepts through TypeScript/React analogies.

## Non-goals

- Restyling the popover or Settings; dark theme.
- New hotkeys, changes to the defaults ⌃⌥T / ⌃⌥J, palette or Journal behavior.
- Anything in `docs/v2-backlog.md` or `planning-artifacts`.

## Success signal

The author starts and stops timers from the menu bar with no jump and no transparent zone, and reassigns both hotkeys (including a duplicate, Reset and clear) with both hotkeys still firing afterwards. All tests and the guard are green.

## Assumptions

- Popover cause is unconfirmed. Candidates: (a) the `MenuBarExtra` `.window` panel keeps the taller size after content shrinks; (b) `MenuBarContent` paints `surfaceCanvas` only around its fixed-size content (`.frame(width: 340).fixedSize(vertical:)`), so any window area beyond it shows through. The spec session could not run the app (no screen or assistive permission), so neither was reproduced.
- Hotkey finding H1, from reading KeyboardShortcuts 1.10.0 (not run): `setShortcut` unregisters the old Carbon hotkey unconditionally. Rollback of a rejected duplicate (A := Y held by B, then A := Z) unregisters Y, so B's hotkey stops firing until restart; Reset to a default the other action holds does the same. Probe for the failing test: while B is live, registering Y again with `RegisterEventHotKey` must fail; after rollback it succeeds. H1 may not be the author's symptom.
- Other suspects to check in build: the library's own alert for system or menu-taken shortcuts; stale `@State` view model if `SettingsView` is rebuilt; popover shortcut rows reading the shortcut only on render.

## Open Questions

- Hotkey: what exactly did the author see (shortcut not saved, old one still fires, error text, recorder shows the wrong value, a hotkey dead after an error)? The build session asks if H1 does not match; it does not guess.
- Popover: does the author want the popover width/height behavior checked in all three states by hand once at the end of the epic, per CLAUDE.md, or is a per-bug check needed? Default: once, reported as «автор сообщил».
