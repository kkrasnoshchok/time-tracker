# Menu bar glyph and ad-hoc signing: findings and verdicts

Ticket: epic-spikes S4 (E01A-REQ-21..26, INV-12). Open questions: OQ-5 (menu bar technology), OQ-9 (signing).
Date: 2026-12-16. Machine: macOS 27.2.1, Xcode 27.2 (27B52), Swift 6.4.2, arm64 Retina display.
Prototype: `spikes/menubar-glyph/` (throwaway, never merged, bundle id `dev.hesoyam.TTSpike`, ad-hoc signed, `LSUIElement`). Synthetic data only: the prototype never reads `~/Library/Application Support/TimeTracker/` and opens no network connection (INV-12). Its output is `/tmp/tt-spike-menubar/` (`log.txt`, plus `probe-*.png` in probe mode).

Author sign-off: PENDING (Vadim). Nothing below is a final `Decision:`; the lines in the epic Notes stay unwritten until the author runs the script and chooses.

## What was built

- `--mode extra|statusitem` picks `MenuBarExtra` or an `NSStatusItem`; `--glyph symbol|palette|symbolimage|bitmap` picks how the colored glyph is drawn. Category color `#E8B84A` (synthetic).
  - `symbol` (extra): SwiftUI `Image(systemName: "circle.fill").foregroundStyle(color)`.
  - `palette` (extra): the same plus `.symbolRenderingMode(.palette)`.
  - `symbolimage` (extra): `Image(nsImage:)` of an SF Symbol baked with `NSImage.SymbolConfiguration(paletteColors:)`, `isTemplate = false`.
  - `bitmap` (extra): `Image(nsImage:)` of a drawn circle, `isTemplate = false`.
  - `statusitem` mode: `NSStatusItem` button image, `isTemplate = false` (`symbol`, `palette` and `symbolimage` use the baked symbol image there).
- Every menu starts with a disabled line `mode / glyph`, so the author can tell variants apart. Then: Request notification permission, Post notification, Register login item, Unregister login item, Quit. Each action appends a line to `/tmp/tt-spike-menubar/log.txt`.
- Flags for unattended runs: `--probe` (in-process render of the status item windows), `--login-probe` (register then unregister, no dialog), `--notif-status` (read the notification authorization without prompting).
- Unit tests (13, Swift Testing) cover the pure helpers: hex to RGB, log line format, argument parsing, pixel averaging.

## Verification run (2026-12-16)

| Command | Result |
|---|---|
| `xcodegen generate` in `spikes/menubar-glyph`, then `xcodebuild -scheme TTSpike -destination 'platform=macOS' -derivedDataPath /tmp/tt-s2-dd-menubar build` | `BUILD SUCCEEDED` |
| same with `test` | `Test run with 13 tests in 4 suites passed`, `TEST SUCCEEDED` (the first run, before the sources existed, failed to compile; the `palette` and `symbolimage` parse test was also seen failing before the code existed) |
| `codesign -dv .../TTSpike.app` | `Identifier=dev.hesoyam.TTSpike`, `Signature=adhoc`, `TeamIdentifier=not set` |

## Evidence and its limits

Screen capture did not work in the agent session: `screencapture -x` and `screencapture -x -R0,0,1440,40` both exit 1 with "could not create image from display/rect" (no screen-recording right for a headless agent). So there are no WindowServer screenshots; those are PENDING author run.

Replacement evidence (weaker): with `--probe` the app renders the content view of its status bar windows in-process, once with the light and once with the dark appearance, and logs the average opaque pixel color. PNGs are in `spikes/menubar-glyph/screenshots/inprocess-*.png` (window 0 only), the raw log in `screenshots/probe-log.txt`.

- Which window counts: window 0 is the only one with `screen=true`, i.e. the actual status item. The other status bar windows (`screen=false`, 8 more per run) are not on screen, and their readings disagree (several give `#FDFFFF` in light mode too, and some give `none`): the appearance override evidently does not reach every window. They are ignored here. Only window 0 is used below.
- It shows what the app draws, not how the system composites the menu bar (wallpaper tint, color profile, translucency are not included).
- The measured `#E0B95D` against the source `#E8B84A` is probably a color-space conversion plus anti-aliased edge pixels in the average; not verified (the channels move unevenly).
- Evidence for REQ-24 and REQ-25 is in `screenshots/login-notif-log.txt` (copy of the run log, because `rm -rf /tmp/tt-spike-menubar` in the author script deletes the original).

## Verdicts

| Req | Question | Observed | Verdict |
|---|---|---|---|
| E01A-REQ-21 | Colored glyph via `MenuBarExtra`? | In-process render, window 0. `symbol` (SwiftUI `foregroundStyle` only): black in light, `#FDFFFF` in dark, i.e. system-tinted monochrome, the category color is ignored. `palette` (`.symbolRenderingMode(.palette)` + `foregroundStyle`): `#E0B95D` in light and dark, colored. `symbolimage` and `bitmap` (non-template `NSImage`): `#E0B95D` in both, colored. | A colored glyph works through `MenuBarExtra` in three of four variants; plain `foregroundStyle` alone does not. The simplest working variant is `palette` (SwiftUI only). Real light/dark screenshots: PENDING author run. |
| E01A-REQ-22 | `NSStatusItem` fallback | In-process render, window 0. `isTemplate=false` image shows `#E0B95D` in light and dark, for the baked symbol and the drawn bitmap. | Works; fallback reference exists. Real screenshots: PENDING author run. |
| E01A-REQ-23 | Menu bar verdict (OQ-5) | See the two rows above. Preliminary reading only: if the author's screenshots confirm the in-process result, `MenuBarExtra` with `.symbolRenderingMode(.palette)` (or a baked non-template image) is enough and the `NSStatusItem` fallback is not needed. Not tested: glyph plus live time text in one label, menu bar translucency over a colored wallpaper, a switch between outline clock (idle) and colored glyph (running). | Choice: PENDING author run, then Author sign-off: PENDING (Vadim). |
| E01A-REQ-24 | Ad-hoc build can request permission and post a notification? | Build is `Signature=adhoc`, `TeamIdentifier=not set`. Authorization read without prompting: `authorizationStatus=0` (not determined), so the prompt would appear on request. The request and the post were not run: they need a system dialog. | PENDING author run. |
| E01A-REQ-25 | Ad-hoc build can register a login item that starts the app? | `SMAppService.mainApp.register()` returned without error and the status became `enabled`; `unregister()` returned without error and the status became `notRegistered`. No dialog appeared. Not observed: whether the app starts after logout and login. Side effect: a disabled `TTSpike` entry remains in the login-item database (path under `/private/tmp/tt-s2-dd-menubar/`); it is not the entry the author script creates (that one points to `~/Applications/TTSpike.app`). | Registration: works ad-hoc (observed, from a DerivedData path). Starts at login: PENDING author run. |
| E01A-REQ-26 | OQ-9 options with consequences | See below. | Choice: Author sign-off: PENDING (Vadim). |

Log evidence for REQ-25 and REQ-24 (`screenshots/login-notif-log.txt`):

```
launch mode=extra glyph=symbol pid=14392 loginStatus=notFound
login.register ok status=enabled
login.unregister ok status=notRegistered
notif.settings authorizationStatus=0 alert=0 sound=0
```

## OQ-9 options

The PRD names two options: stay ad-hoc, or get a development identity.

1. Stay ad-hoc (`CODE_SIGN_IDENTITY: "-"`), as in the arch spine.
   - Observed: login-item registration succeeds and reports `enabled` without a dialog; notification status is readable and starts as not determined; `TeamIdentifier` is not set.
   - Not observed (PENDING author run): whether the permission prompt appears and a banner is delivered; whether the app launches at login; whether the permission and the login item survive a rebuild (an ad-hoc signature has no stable team identity, so the code hash changes with the binary) and the move to `~/Applications`.
   - If a check fails, this option means R11 reminders and the login item are dropped, as the PRD states.
2. Development identity (Apple Development).
   - Observed on this Mac: the keychain holds four Apple Development certificates; three are past their end date (the first two are reported as `CSSMERR_TP_CERT_EXPIRED` by `security find-identity -p codesigning`), the fourth is valid until 2027-12-11. So a development certificate lasts about one year and has to be renewed yearly; an expired one cannot be used to sign.
   - Observed: `codesign -f -s <valid identity> --options runtime` on a copy of the prototype succeeded without a prompt, and the signature then shows an Apple Development authority and a `TeamIdentifier`. `spctl -a` rejects the dev-signed copy, exactly as it rejects an ad-hoc one (neither is notarized; a locally built app does not go through Gatekeeper's download check).
   - Observed failure, with a caveat: `xcodebuild ... CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="Apple Development" DEVELOPMENT_TEAM=<team>` failed with "No Mac Development signing certificate ... matching team ID ... with a private key". The team ID I passed came from the first certificate found, which is an expired one, so this does not show that xcodebuild cannot sign with the valid identity. Not retried with the right team.
   - Not observed (PENDING author run, step 5): whether notifications and the login item behave differently with the development signature.
   - Cost in the repo (not measured): `project.yml` would need `DEVELOPMENT_TEAM` and non-ad-hoc signing settings; the main app is not touched by this spike.

## Author script (6 steps, about 15 minutes)

Run from `/Users/krasnoshchok/projects/time-tracker`. The prototype uses its own bundle id, so the real app's permissions and login items are untouched.

1. Build and install (2 min).
   ```
   cd spikes/menubar-glyph && xcodegen generate && xcodebuild -scheme TTSpike -destination 'platform=macOS' -derivedDataPath /tmp/tt-s2-dd-menubar build
   mkdir -p ~/Applications && rm -rf ~/Applications/TTSpike.app && cp -R /tmp/tt-s2-dd-menubar/Build/Products/Debug/TTSpike.app ~/Applications/
   rm -rf /tmp/tt-spike-menubar
   ```
2. Glyph screenshots (4 min). Launch the four variants one after another; the newest item usually appears leftmost; click one to check its first menu line (`mode / glyph`), Escape closes it:
   ```
   open -n ~/Applications/TTSpike.app --args --mode extra --glyph symbol; sleep 3
   open -n ~/Applications/TTSpike.app --args --mode extra --glyph palette; sleep 3
   open -n ~/Applications/TTSpike.app --args --mode extra --glyph bitmap; sleep 3
   open -n ~/Applications/TTSpike.app --args --mode statusitem --glyph bitmap
   ```
   With Light appearance take one region screenshot of the four items (Shift-Command-4); in System Settings > Appearance switch to Dark and take another; switch back to Light; `pkill TTSpike`. Save as `spikes/menubar-glyph/screenshots/real-light.png` and `real-dark.png`. Note colored or gray per variant in the table.
3. Notifications (3 min). `open -n ~/Applications/TTSpike.app`, click the glyph, "Request notification permission", answer Allow in the system prompt; click "Post notification". Note whether a banner appeared. Then `cat /tmp/tt-spike-menubar/log.txt`.
4. Login item (3 min plus a logout). Click the glyph, "Register login item". In System Settings > General > Login Items & Extensions find "TT Spike" (there may be an older disabled "TT Spike" entry pointing into `/private/tmp/`; ignore it) and note any approval prompt. Log out, log in, wait 30 seconds, then run `pgrep -x TTSpike; tail -3 /tmp/tt-spike-menubar/log.txt` (a fresh `launch` line with a new pid means it started).
5. Rebuild and development-signature check (2 min). `pkill TTSpike`; rebuild with a different build number: `cd spikes/menubar-glyph && xcodebuild -scheme TTSpike -destination 'platform=macOS' -derivedDataPath /tmp/tt-s2-dd-menubar CURRENT_PROJECT_VERSION=2 build`; `rm -rf ~/Applications/TTSpike.app && cp -R /tmp/tt-s2-dd-menubar/Build/Products/Debug/TTSpike.app ~/Applications/`; launch it, "Post notification": does a banner appear without a new prompt? Then sign the copy with your development identity and repeat: `IDENT=$(security find-identity -v -p codesigning | awk '/Apple Development/{print $2; exit}'); codesign -f -s "$IDENT" --options runtime ~/Applications/TTSpike.app`, launch it, "Post notification", "Register login item": note any new prompt, banner yes/no, `login.register` line in the log.
6. Clean up and fill the table (1 min). Click "Unregister login item", Quit, `rm -rf ~/Applications/TTSpike.app /tmp/tt-spike-menubar`; remove "TT Spike" entries in System Settings > Login Items and Notifications.

Results table (author fills in):

| Step | Check | Result (yes/no, note) |
|---|---|---|
| 2 | `extra`/`symbol` colored in light | |
| 2 | `extra`/`symbol` colored in dark | |
| 2 | `extra`/`palette` colored in light | |
| 2 | `extra`/`palette` colored in dark | |
| 2 | `extra`/`bitmap` colored in light | |
| 2 | `extra`/`bitmap` colored in dark | |
| 2 | `statusitem`/`bitmap` colored in light | |
| 2 | `statusitem`/`bitmap` colored in dark | |
| 3 | Permission prompt appeared; answer | |
| 3 | Banner appeared; log `notif.post error=` value | |
| 4 | `login.register` status and error in log | |
| 4 | Entry listed in Login Items; approval needed? | |
| 4 | App running after logout/login (new `launch` line) | |
| 5 | Ad-hoc rebuild: notification still delivered without a new prompt | |
| 5 | Dev-signed: prompt, banner, `login.register` result | |

Then the author writes the dated `Decision:` lines for OQ-5 and OQ-9 in the epic Notes.
