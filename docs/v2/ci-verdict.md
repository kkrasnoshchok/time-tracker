# CI runner verdict and local check sequence

Status: local sequence done and run; runner verdict written from public sources (ticket 5, 2026-12-16). Author sign-off: PENDING (Vadim).

## How to run

```bash
scripts/ci-local.sh                  # all steps, fail-fast, summary table with seconds
scripts/ci-local.sh --dry-run        # print the step list, run nothing
scripts/ci-local.sh --only coverage  # run one step
scripts/ci-local.sh --help
bash scripts/test-ci-local.sh        # tests of the script itself (PATH stubs, builds nothing)
```

Exit codes: 0 all steps passed, 1 a step failed (the failing step is named and its log tail is printed), 2 usage error.

Generated artifacts go to `CI_LOCAL_BUILD_DIR` (default `/tmp/tt-ci-local`): the XcodeGen project (`xcodegen/`), DerivedData (`dd/`), SwiftPM scratch for the core tests (`swiftpm/`) and one log per step (`logs/`). The script never writes the repo's `TimeTracker.xcodeproj`. Passing steps print nothing but their name; their output stays in the log. The coverage step calls `scripts/coverage.sh` unchanged, so it uses the package's own gitignored `.build`. The script does not touch the live store (INV-12).

The same commands, written for a human, are in [docs/testing.md](../testing.md).

## Steps

| # | Step | Command |
|---|------|---------|
| 1 | `lint` | `swiftlint --strict` |
| 2 | `token-guard` | `scripts/check-tokens.sh` |
| 3 | `token-guard-tests` | `scripts/test-check-tokens.sh` |
| 4 | `core-tests` | `swift test --package-path Packages/TimeTrackerCore --scratch-path "$BUILD_DIR/swiftpm"` |
| 5 | `coverage` | `bash scripts/coverage.sh` (threshold 90) |
| 6 | `xcodegen` | `xcodegen generate --spec project.yml --project "$BUILD_DIR/xcodegen"` |
| 7 | `build` | `xcodebuild -project "$BUILD_DIR/xcodegen/TimeTracker.xcodeproj" -scheme TimeTracker -destination 'platform=macOS' -derivedDataPath "$BUILD_DIR/dd" build` |
| 8 | `app-tests` | the same `xcodebuild ... test`, with `TEST_RUNNER_CFFIXED_USER_HOME=$BUILD_DIR/home` (see "Live store guard") |

The drill step joins in E02; there is no workflow file until E07.

## Live store guard (INV-12, E01A-REQ-29)

`TimeTrackerTests` is app-hosted: `xcodebuild test` launches the real app, and `App/AppEnvironment.swift` opens `store.sqlite` under the user's Application Support folder. Found on 2026-12-16: the first two runs of this sequence on the author's Mac (before the guard existed) opened the live store; its `-shm` file was touched during a run and the `.sqlite`/`-wal` files carry an 18:23 modification time that matches the first run. The script deletes and resets nothing, but the app itself may checkpoint the WAL, migrate or seed on open; file times cannot show whether content changed. See "Open points".

Fix inside the script, no `App/` change: the `app-tests` step sets `TEST_RUNNER_CFFIXED_USER_HOME` (xcodebuild passes `TEST_RUNNER_<VAR>` to the test host as `<VAR>`), and `CFFIXED_USER_HOME` moves the home directory of the hosted app into `$BUILD_DIR/home`. Plain `HOME=...` does not work: Foundation ignores it. After the run the step checks that a `store.sqlite` exists under `$BUILD_DIR/home/Library`; if not, the redirect did not take effect and the step fails. A relative `CI_LOCAL_BUILD_DIR` is resolved against the caller's directory. Observed on the final run: the hosted app created its store under `/tmp/tt-s2-dd/home/Library/Application Support/`, and the live store files kept their modification times.

A runner with only code, the v1 fixture and synthetic stores (REQ-29) is then true for the local script. A future workflow file must keep the same variable, or run on a machine that has no live store (a hosted runner has none).

## Measured duration

Final run of `scripts/ci-local.sh` (with the live store guard) on a clean export (`git archive HEAD` of baseline `72c5759`, plus the two scripts), on the author's Mac, exit 0, empty build dir. Earlier runs took 60 s, 66 s and 80 s.

| Step | Seconds |
|------|--------:|
| lint | 0 |
| token-guard | 0 |
| token-guard-tests | 1 |
| core-tests | 15 |
| coverage | 11 |
| xcodegen | 0 |
| build | 19 |
| app-tests | 9 |
| **total** | **55** |

The Swift toolchain, Xcode and the SwiftPM package cache (KeyboardShortcuts) were already warm on this Mac. Treat 55 to 80 s as a lower bound for a fresh hosted runner.

## Runner verdict (E01A-REQ-27)

Read on 2026-12-16 from GitHub's own pages (third-party blogs were not used for figures).

| Question | Answer | Source |
|---|---|---|
| Is there a hosted macOS runner with Xcode 27? | Yes. Image labels `xcode-27` and `xcode-27-xlarge`, Apple Silicon (arm64) only, runs on macOS 27. GA announced 2026-10-15. "Each image supports one major Xcode version." | [GitHub changelog, 2026-10-15](https://github.blog/changelog/2026-10-15-xcode-27-runner-image-generally-available/) |
| Which Xcode 27.x are on it? | Image `20261123.0387.2` (macOS 27.0.1): Xcode 27.2 (build 27B52, `/Applications/Xcode_27.2.app`), 27.1 (default, `/Applications/Xcode.app`), 27.0. The author's Mac builds with 27.2 (27B52): the same build is on the image. | [xcode-27-arm64-Readme.md](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md) |
| Can the minor version be pinned? | Yes, by path: `sudo xcode-select -s /Applications/Xcode_27.2.app` (or `DEVELOPER_DIR`), because the default is 27.1. The image may drop old minors over time: not stated by GitHub, so re-read the readme before E07. | same readme |
| Are SwiftLint and XcodeGen preinstalled? | Not listed in the readme (xcbeautify 3.2.1 is). Plan on `brew install swiftlint xcodegen` each run: adds time, not measured. | same readme |
| Price, standard macOS runner (3-4 core) | $0.062 per minute, rounded up per started minute. Larger macOS runners ($0.077 x64, $0.102 arm64 M2 Pro) are only for Team/Enterprise organizations, so a personal account is limited to the standard size. | [Actions runner pricing](https://docs.github.com/en/billing/reference/actions-runner-pricing) |
| Free allowance, personal Free plan, private repo | $12 of included compute per month, expressed in money, not minutes: about 193 standard macOS minutes at $0.062 (my arithmetic). Standard runners are free in public repositories. Without a payment method, usage is blocked once the allowance is used. | [About billing for GitHub Actions](https://docs.github.com/en/billing/managing-billing-for-your-products/about-billing-for-github-actions) |

Not confirmed by the sources: whether the `xcode-27` label is billed as the standard $0.062 macOS runner (the pricing page does not list it by label), and whether the repo is private. The first real run shows the rate in the billing page.

Cost estimate for this project (assumption, not a source): a cold hosted run is about 3 to 6 minutes (local run 55 to 80 s, plus image start, package resolve, `brew install`), about 20 runs a month, so 60 to 120 macOS minutes, $3.7 to $7.4 a month. That fits inside the $12 allowance and needs no payment method.

Verdict (proposed): the Xcode 27.x runner exists and is cheap enough, so a hosted runner is possible at E07 within the free allowance. Until then the local sequence is the check: `scripts/ci-local.sh`, 55 s, no cost, no data leaves the Mac. Author sign-off: PENDING (Vadim) on "local sequence now, GitHub Actions `xcode-27` decision at E07".

## Open points

- Author question (from the spike ticket): may a metered macOS runner run on the personal account? Needed only at E07. With the estimate above it stays inside the free allowance.
- Live store: the first two runs of this script on the author's Mac opened the live store (see "Live store guard"). The author may want to open the app once and check the entries, or compare with a recent export.
- `coverage.sh` is unchanged and writes its gitignored `.build` inside the package, not into the build dir.
