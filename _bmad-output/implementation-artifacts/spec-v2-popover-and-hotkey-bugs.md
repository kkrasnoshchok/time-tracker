---
title: 'v2 bugs: popover height and hotkey reassignment'
type: 'bugfix'
created: '2026-12-03'
status: 'in-review'
baseline_commit: 'e57d65db5fe6ad9dd9044190159b76ae8111cc56'
route: 'dispatch'
review_loop_iteration: 0
context:
  - '{project-root}/_bmad-output/specs/spec-v2-popover-and-hotkey-bugs/SPEC.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** (1) The menu bar popover keeps its taller size after a timer stops, so a transparent area shows behind the content. (2) Reassigning a hotkey breaks it: a rejected duplicate or a Reset to a default the other action holds leaves the other global hotkey dead until restart (H1), and the App-side glue in `SettingsView` has no tests.

**Approach:** Bug 1: measure the content's ideal size against the `MenuBarExtra` window frame in idle, running and after-stop states, confirm the cause, then fix it with the size decision in a pure `App/` helper tested in `AppTests`. Bug 2: confirm H1 with a failing test against the real library, move the glue out of `SettingsView` into a testable unit behind a seam over `getShortcut`/`setShortcut`, and re-register the other action's shortcut after a rollback. Two commits: `fix(v2-bug-popover): …` and `fix(v2-bug-hotkeys): …`.

## Boundaries & Constraints

**Always:** TDD, failing test seen first. Popover cause confirmed by measurement before any fix (`superpowers:systematic-debugging`). Hotkey glue calls only public `KeyboardShortcuts` API (get, set, reset, `onKeyDown`). `HotkeySettingsViewModel` stays the only home of the duplicate rule and its tests do not change. Swift 6 strict concurrency; tokens only in UI. Temporary diagnostics are removed before commit. Tests never touch the real `togglePalette`/`openJournal` defaults: they use test-only names and unusual key combos, and remove their UserDefaults keys.

**Never:** Restyling popover or Settings, dark theme, new hotkeys or default changes, palette/Journal behavior changes. No edits to `docs/v2-backlog.md` or `_bmad-output/planning-artifacts/`. No review in the build session.

**Decisions (from user):** If the H1 test does not match the author's symptom, ask the author before going further. The manual pass on the running app (AC2, AC3, AC9) is done once by the author at the end and recorded as «автор сообщил»; it does not block the build.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Popover idle → running → idle | content height changes | window height = content height in each state; after stop it equals the first idle height | N/A |
| Popover running with title / «долго» | taller content | window grows to the content | N/A |
| Duplicate assignment | A := Y while B holds Y | A rolls back to its previous value; B's Y still registered and fires; A shows «уже занято: <B>» | rollback + re-register B |
| Reset to a taken default | Reset A while B holds A's default | same as duplicate | same |
| Clear then assign | A := nil, later A := X | X registered, no restart | N/A |
| Round trip | ⌃⌥T, ⌃⌥J, each of ⌘ ⌥ ⌃ ⇧ | `Shortcut(combo).keyCombo == combo` and back | N/A |

</frozen-after-approval>

## Code Map

- `App/TimeTrackerApp.swift` -- `MenuBarExtra { MenuBarContent } .menuBarExtraStyle(.window)`.
- `App/MenuBar/MenuBarContent.swift` -- `.padding(Space.x4).frame(width: 340).fixedSize(horizontal: false, vertical: true).background(Color.surfaceCanvas)`; idle vs `RunningTimerView` branch.
- `App/MenuBar/RunningTimerView.swift` -- running state: category, elapsed (+«долго»), optional title (2 lines), 70pt notes editor, stop button.
- `App/MenuBar/PopoverText.swift` + `AppTests/PopoverTextTests.swift` -- pattern for a pure App helper with tests; new size helper goes next to it.
- `App/Settings/SettingsView.swift:12-15,63-89` -- `@State hotkeys` view model, `recorder(...)`, Reset button, private `apply(_:to:name:)` with the rollback line. Move this glue out.
- `App/Hotkey/HotkeyService.swift` -- `Name.togglePalette/openJournal` (defaults ⌃⌥T/⌃⌥J), `Shortcut.keyCombo` and `Shortcut.init(_ combo:)` (round trip to test), `onKeyDown` wiring.
- `Packages/TimeTrackerCore/Sources/TimeTrackerCore/Hotkey/HotkeySettingsViewModel.swift` -- `KeyCombo`, `HotkeyAction`, `assign` returns false on duplicate. Do not change.
- KeyboardShortcuts 1.10.0 `KeyboardShortcuts.swift:397-429` -- `userDefaultsSet` unregisters the old shortcut unconditionally; `register` is a no-op when the shortcut is already in `registeredShortcuts`. Hence rollback A := Z after A := Y unregisters Y that B still holds. Re-`setShortcut(B's Y, for: B)` registers it again (public API workaround).
- Test host: `TimeTrackerTests` runs inside the app process (app `UserDefaults.standard`, app hotkeys live).
- `_bmad-output/implementation-artifacts/deferred-work.md:1-3` -- entry to mark resolved.
- `docs/feedback.md` «Баги» -- one-line format with date.

## Tasks & Acceptance

**Execution:**
- [x] `App/MenuBar/MenuBarContent.swift` (temporary) -- log content ideal size and popover window frame in idle, running, after-stop; run the built binary with an in-memory store -- confirm the cause (AC5)
- [x] `AppTests/PopoverSizingTests.swift` -- failing tests: idle, running, running with title/«долго», shrink running → idle
- [x] `App/MenuBar/PopoverSizing.swift` + `MenuBarContent.swift` -- pure helper decides the window size/frame from the measured content; the view only applies it
- [x] `AppTests/HotkeyGlueTests.swift` -- failing integration test for H1 with the real library and a Carbon probe; round-trip tests; rollback and re-register tests through a fake seam
- [x] `App/Hotkey/HotkeyAssignment.swift` (new), `App/Settings/SettingsView.swift` -- glue moved out of the view; rollback + re-register the other action
- [x] `_bmad-output/implementation-artifacts/deferred-work.md` -- mark the KeyCombo/rollback entry resolved
- [x] `docs/feedback.md` -- add both bugs under «Баги»

**Acceptance Criteria:**
- Given the popover, when idle → start → stop, then its window height equals the first idle height and equals the content height in each state (AC1; fails without the fix).
- Given the size helper, then its tests were seen failing first and cover the four states (AC4).
- Given B holds Y, when A := Y is rejected and rolled back, then B's Y is still registered (probe fails to register it) and A shows its previous shortcut with the error naming B (AC6, AC7 for Reset).
- Given the rollback line is deleted, then a test fails (AC11).
- Given A is cleared, when A := X later, then X is registered without restart (AC8).

### Review Findings

Code review 2026-12-08 (Blind Hunter, Edge Case Hunter, Verification Gap, Acceptance Auditor). Checks: `check-tokens.sh` exit 0; Core 208 tests pass; `TimeTracker` scheme 143 tests pass; `TimeTrackerUITests` 2 of 2 pass.

- [ ] [Review][Decision] Test host can open the real store; UITestMode guard is a denylist — `UITestMode.isActive` is true for any bundle id except `dev.hesoyam.TimeTracker` when `-uiTesting` is passed, so a future `.debug`/beta copy launched with the flag wipes its own UserDefaults. And `TimeTrackerUITestHost` launched without the flag (from DerivedData or the scheme's Run) opens `~/Library/Application Support/TimeTracker/store.sqlite`, the real user data (the path has no bundle id), and registers ⌃⌥T/⌃⌥J next to the real app. The real app's own UserDefaults are safe today. Options: (a) gate on the test host id itself (`bundleID == dev.hesoyam.TimeTracker.uitest`): in-memory store and wiped defaults whenever it runs, the flag only opens Settings; (b) allowlist `.uitest` plus keep the flag, and the host without the flag refuses to start (`fatalError`); (c) allowlist only, keep flag-gating.
- [ ] [Review][Patch] Recorder stretches in Settings: measured 238 pt and 242.5 pt wide (rows misaligned) instead of the library's 130 pt; `Container` keeps the default low hugging while `RecorderCocoa` sets `.defaultHigh` [App/Hotkey/HotkeyRecorderField.swift:31]
- [ ] [Review][Patch] `ClickCatcher` hides the search field from pointer-based accessibility hit testing (VoiceOver following the mouse, Accessibility Inspector): forward `accessibilityHitTest` to the recorder [App/Hotkey/HotkeyRecorderField.swift:76]
- [ ] [Review][Patch] `CarbonProbe.isFree` reports "taken" for every non-`noErr` status, so the "still registered" expectations also pass on an unrelated Carbon error; treat only `eventHotKeyExistsErr` as taken and record an issue otherwise [AppTests/HotkeyGlueTests.swift:215]
- [ ] [Review][Patch] UI test finds the recorder by position (`searchFields.element(boundBy: 0)`) although the diff adds `hotkeyRecorder.togglePalette`; query by identifier [UITests/HotkeyRecorderUITests.swift:69]
- [ ] [Review][Patch] No test for a rejected duplicate when the action had no shortcut (after ⊗): rollback writes nil and the other action is re-registered [AppTests/HotkeyGlueTests.swift:87]
- [ ] [Review][Patch] `deferred-work.md` says dropping the rollback line fails 4 tests; 5 depend on it now (both fake-seam rollback tests, the Reset rollback, and both Carbon-probe tests) [_bmad-output/implementation-artifacts/deferred-work.md:4]
- [x] [Review][Defer] Recorder click routing (`Container.handleClick`, catcher z-order, `hasShortcut`/`isRecording` wiring) is checked only by the separate `TimeTrackerUITests` scheme [App/Hotkey/HotkeyRecorderField.swift:56] — deferred: process decision (UI tests move the mouse, own scheme); run that scheme before merging changes under `App/Hotkey/`

Rejected:
- false: `reset` changes semantics vs `KeyboardShortcuts.reset` — the library's `reset` is `setShortcut(name.defaultShortcut, for: name)`, identical.
- false: `PopoverSizing` treats the window frame as content size — measured window height == content height in every state; the panel has no chrome.
- false: first `fit` dropped before the probe attaches the window — the system sizes the panel to the content on first show (it only fails to shrink); every later change refits.
- false: `updateNSView` keeps stale `onChange`/`name` — closures capture the stable `HotkeyAssignment` and a fixed action; each row has a fixed name.
- false: glue uses non-public library API — `RecorderCocoa`, `Name.defaultShortcut` are public; the constraint holds.
- low: popover can grow past the bottom of a small screen — same as the system's own growth before the fix; would need clamping logic.
- low: ⊗ zone wrong in right-to-left layout — the app has no RTL localization.
- low: `RouterCapture` re-appears when the label switches Text/Image and reopens Settings — only in UI-test mode with a timer running; no test does that.
- low: test-only code ships in the real app (`#if UI_TESTING`) — runtime guard is enough once the decision above is applied; build-config change.
- low: no end-to-end test for popover resizing — thin SwiftUI glue, checked by hand per CLAUDE.md.
- low: `ClickCatcher` swallows right-click/hover of the field — the shortcut field's context menu is not used.
- low: 28 pt clear zone is a guess — covered by the UI test; reading `cancelButtonRect` adds complexity.
- low: `TimeTrackerUITestHost` settings drift from the app target (hardened runtime, version) — no effect on what the tests check.
- low: test copy holds the default hotkeys during the ~30 s UI run — only matters if the author presses them during the run.
- rejected (fix edits the spec): recorder and UI-test work goes beyond the frozen "two commits" Approach.

## Implementation Notes

**Bug 1, popover. Cause: candidate (a), confirmed by measurement.** The `MenuBarExtra` `.window` panel (`MenuBarExtraWindow`) grows with its content but never shrinks back. Measured on the built binary with an in-memory store (`TT_DIAG=1`, temporary diagnostics, removed), heights in pt, popover opened by the author:

| State | ideal content (fresh `NSHostingView`) | content (`onGeometryChange`) | window frame height |
|---|---|---|---|
| idle | 216 | 216 | 216 |
| running | 388 | 388 | 388 |
| running + two-line title | 444 | 444 | 444 |
| after stop (before fix) | 216 | 216 | **444** (stays, also 1.5 s later) |
| after stop (with fix) | 216 | 216 | 216 |

Candidate (b) is only a consequence: `surfaceCanvas` is painted behind the content, so the 228 pt of window below it show through. The first diagnostic run was unusable (it measured an unrelated `AppKitWindow` and the popover had not rendered); the window is now taken from a view inside the content. Fix: `PopoverSizing.frame(forContent:currentFrame:)` (pure, `AppTests/PopoverSizingTests.swift`, seen failing against a stub first) keeps the left and top edges and sets the content size; `PopoverWindowFitter` applies it on every `onGeometryChange`. The window x drifts a little (2093 → 2020 → 2018) while it is open; this also happened before the fix and is the system clamping the panel, left alone.

**Bug 2, hotkeys. H1 confirmed, and the author confirmed it matches the symptom.** Integration test on the real KeyboardShortcuts 1.10.0 with a Carbon `RegisterEventHotKey` probe: after A := Y (held by B) and the rollback A := X, the probe could register Y, so B's global hotkey was dead. Reset to a default held by the other action behaves the same. Fix: `HotkeyAssignment` (seam `ShortcutStorage` over `getShortcut`/`setShortcut`) sets the other action's shortcut again after a rollback. Removing the rollback line fails 4 tests. The `KeyCombo` round-trip tests characterize existing code; they were seen failing by mutating the modifier mapping. Both manual checks (AC2, AC3, AC9) are left to the author's pass at the end of the epic, reported as «автор сообщил».

**Found during the author's check: two recorder bugs on macOS 26, both in the library's `RecorderCocoa` (an `NSSearchField`), not in our glue.** Confirmed with KeyboardShortcuts logs and stack traces in an experiment copy of the app (own bundle id, in-memory store; diagnostics removed):
- ⊗ only focused the field. While recording, the library's local monitor swallows every mouse-up inside the field, and the search field's cancel button fires on mouse-up.
- Recording silently failed on a field that already shows a shortcut (4 of 19 real clicks; every time under XCUITest). The click focuses the field and starts the key monitor, then the same click reaches the field's gesture recognizer: `-[NSTextField gestureRecognizerTrackingAction:…]` → `-[NSWindow endEditingFor:]` → `controlTextDidEndEditing`, where the library drops the monitor. The field stays focused and types keys as text.

Fix without touching the library: `HotkeyRecorderField` puts a transparent view over the recorder that takes every mouse-down. `HotkeyRecorderLayout.click` (pure, tested first) decides: ⊗ zone with a shortcut set → `HotkeyAssignment.clear`; otherwise start recording with `makeFirstResponder` (no gesture involved); a click while recording does nothing.

New XCUITest target `TimeTrackerUITests` (scheme of its own, it moves the real mouse) launches `TimeTrackerUITestHost`, the same app under bundle id `dev.hesoyam.TimeTracker.uitest`, with `-uiTesting` (`UITestMode`: in-memory store, wiped own UserDefaults, Settings open on launch; ignored in the real app). Against the library's own recorder both tests failed in 3 of 3 runs with the stack above; with the fix they passed 3 of 3. Test keys are F13 and F16–F19 with ⌃⌥⇧: XCUITest maps letters through the current layout and sends nothing on a Cyrillic one, and F14/F15 are taken by the system (brightness), which the recorder rejects.

## Spec Change Log

## Review Triage Log

## Verification

**Commands:**
- `scripts/check-tokens.sh` -- exit 0
- `swift test --package-path Packages/TimeTrackerCore` -- all pass
- `xcodegen generate && xcodebuild test -scheme TimeTracker -destination 'platform=macOS'` -- all pass
- `xcodebuild test -scheme TimeTrackerUITests -destination 'platform=macOS'` -- all pass (moves the mouse for about 30 s)

**Manual checks (author, once at the end):**
- Popover: start/stop from the menu bar, no jump, no transparent zone. Settings: duplicate, Reset, clear; both hotkeys still fire.
