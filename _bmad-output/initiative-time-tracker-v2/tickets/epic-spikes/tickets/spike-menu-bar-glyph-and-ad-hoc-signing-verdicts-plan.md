---
title: 'Menu bar glyph and ad-hoc signing verdicts'
type: chore
ticket: '4'
created: '2026-12-16'
status: built
baseline_revision: '72c575979515e8d48803b7f8efd6247d002789f3'
route: full
route_source: auto
risk: medium
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 0
followup_review_recommended: false
context: [docs/v2/DESIGN.md, _bmad-output/initiative-time-tracker-v2/arch-spine-time-tracker-v2/arch-spine-time-tracker-v2.md, project.yml, CLAUDE.md]
warnings: []
deferred: []
---

<intent-contract>

## Intent

**Traces:** E01A-REQ-21, E01A-REQ-22, E01A-REQ-23, E01A-REQ-24, E01A-REQ-25, E01A-REQ-26, INV-12

**Problem:** E03b needs to know whether `MenuBarExtra` can show a colored category glyph (OQ-5) and whether an ad-hoc signed build can post notifications and register a login item (OQ-9).

**Approach:** A throwaway standalone prototype in `spikes/menubar-glyph/` (own XcodeGen project, ad-hoc signed, bundle id `dev.hesoyam.TTSpike`, not part of the main app) draws a colored glyph via `MenuBarExtra` and via `NSStatusItem`; screenshots in light/dark where the machine allows; the permission-dialog parts become a <=6-step, 15-minute script for the author with a results table. Unverified items stay `PENDING author run`.

## Boundaries & Constraints

**Always:** INV-12: synthetic data only, nothing read from `~/Library/Application Support/TimeTracker/`, no network. Prototype is never merged. Distinct bundle id so the real app's permissions and login items are untouched. Build with `-derivedDataPath /tmp/tt-s2-dd-menubar` (other threads build in parallel). Never guess a verdict that needs a system dialog or logout.

**Never:** Touch `App/`, `Packages/`, `TimeTracker.xcodeproj`, `project.yml`, the real app's login item or notification settings, root `tickets.toml`. No commit, push, branch switch. Do not write `Decision:` lines as final: mark `Author sign-off: PENDING (Vadim)`.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| E01A-REQ-21 | MenuBarExtra glyph | category color e.g. `#E8B84A` | observed: colored or template-tinted glyph, screenshot light and dark | record what the system does |
| E01A-REQ-22 | NSStatusItem fallback | same color | `NSImage` with `isTemplate=false` shows color | record result |
| E01A-REQ-24 | Notifications | ad-hoc build, `UNUserNotificationCenter` | result written to a log file the app prints | PENDING author run if dialog needed |
| E01A-REQ-25 | Login item | `SMAppService.mainApp.register()` | status + error written to log | PENDING author run until logout/login |

## Tasks & Acceptance

**Execution:**
- [x] `spikes/menubar-glyph/project.yml`, `spikes/menubar-glyph/Sources/*.swift` -- prototype app with a mode switch (`--mode extra|statusitem`), colored glyph from a category color, a menu with "Request notification permission", "Post notification", "Register login item", "Unregister login item"; each action appends a line to `~/Desktop/tt-spike-log.txt`-style log under `/tmp/tt-spike-menubar/log.txt`; pure helpers (hex -> color, log line format) get unit tests first (TDD)
- [x] `spikes/menubar-glyph/screenshots/` -- light and dark screenshots of both modes if `screencapture` works non-interactively; else record why not
- [x] `docs/v2/menubar-signing-verdict.md` -- English note: findings, evidence, a verdict per requirement (`PENDING author run` where unverifiable), OQ-9 options each with observed consequences, and the author's script (max 6 steps, 15 min, exact commands/clicks, results table)

**Acceptance Criteria:**
- E01A-REQ-21: The prototype shall show a colored glyph through `MenuBarExtra`, with light and dark screenshots or a recorded reason none could be taken.
- E01A-REQ-22: The prototype shall show the glyph through `NSStatusItem` regardless of the `MenuBarExtra` outcome, to give E03b a fallback reference.
- E01A-REQ-24/25: The note shall mark each result that needs a dialog or logout `PENDING author run`.
- INV-12: The prototype shall not read the live store path.

## Implementation Notes

- Route full: implementer subagent built `spikes/menubar-glyph/` (standalone XcodeGen project, 12 unit tests) and the note; screencapture is blocked in an agent session, so evidence is in-process renders. After review the orchestrator added two glyph variants (`palette`, `symbolimage`; parse test written first, seen red), a variant header line in the menu, probe evidence for them, the recorded verification table, a dev-identity `codesign` observation on a throwaway copy (signed locally, deleted), and a reworked author script.
- Surprise: plain SwiftUI `foregroundStyle` is monochrome in `MenuBarExtra`, but `.symbolRenderingMode(.palette)` is colored, so `NSStatusItem` is likely not needed (PENDING author screenshots).
- Leftover: a disabled `TTSpike` login-item entry pointing into `/private/tmp/` from `--login-probe`; harmless, removable in System Settings.
- Deviation from the BMAD finalize step: no commit (the delegating instruction forbids committing).
## Plan Change Log

## Review Triage Log

### 2026-12-16 — Review pass
- verdicts: 10 findings — high 0, medium 5, low 5, false 0, maybe-false 0
- findings:
  - `[medium]` `[patch]` REQ-24/25 log evidence missing from the repo — log copied to `screenshots/login-notif-log.txt`.
  - `[medium]` `[patch]` REQ-26 options lacked observed consequences, option 3 duplicated option 1 — dev identity `codesign` on a copy, certificate expiry and the xcodebuild failure recorded; option 3 removed.
  - `[medium]` `[patch]` REQ-21 verdict said "only" after one SwiftUI variant — `palette` and `symbolimage` variants added and probed; `palette` is colored; verdict rewritten.
  - `[low]` `[patch]` probe windows ambiguous — note states window 0 (`screen=true`) is the one used and why others are ignored.
  - `[low]` `[patch]` color-space explanation asserted — softened to "probably, not verified".
  - `[medium]` `[patch]` author step 5 might not rebuild — now `CURRENT_PROJECT_VERSION=2`, `pkill`, `rm -rf` before copy; dev-signed repeat added.
  - `[low]` `[defer]` move to `~/Applications` not exercised and a stale BTM entry — stale entry now explained in step 4; the move check stays listed as not observed.
  - `[low]` `[patch]` log claim "only output" and test host noise — header corrected; step 1 clears `/tmp/tt-spike-menubar`.
  - `[low]` `[reject]` silent log write failures — a missing line is visible to the author; fix would add error handling to throwaway code.
  - `[medium]` `[patch]` plan verification results not recorded — "Verification run" table added (build, 13 tests, codesign adhoc).

## Verification

**Commands:**
- `cd spikes/menubar-glyph && xcodegen generate && xcodebuild -scheme TTSpike -destination 'platform=macOS' -derivedDataPath /tmp/tt-s2-dd-menubar build` -- expected: BUILD SUCCEEDED
- same with `test` -- expected: unit tests pass
- `codesign -dv <app>` -- expected: `Signature=adhoc`

## Auto Run Result

Status: built

- Summary: throwaway prototype of a colored category glyph via `MenuBarExtra` (four variants) and `NSStatusItem`, probes for notifications and login item, a verdict note and a 6-step, 15-minute author script with a results table.
- Files: `spikes/menubar-glyph/` (project.yml, 7 Swift sources/tests, screenshots dir with in-process renders and logs), `docs/v2/menubar-signing-verdict.md` (all new, uncommitted, prototype never merged).
- Review: 10 findings, 8 patched, 1 deferred (low), 1 rejected; nothing blocking.
- Follow-up review recommended: false.
- Verification: `xcodebuild build` BUILD SUCCEEDED, `xcodebuild test` 13 tests passed, `codesign -dv` adhoc; in-process probes for all variants.
- Residual risks: real screenshots, notification prompt/banner, login after logout and rebuild survival are `PENDING author run`; verdicts are preliminary until then; Author sign-off: PENDING (Vadim).
