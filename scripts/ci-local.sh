#!/usr/bin/env bash
# One-command local check sequence (stands in for CI until E07): lint, token guard and its tests, no-Cyrillic guard
# and its tests,
# core tests, coverage, XcodeGen, build, app tests. Fail-fast; prints seconds per step.
# Usage: scripts/ci-local.sh [--dry-run] [--only <step>] [--help]
# Env:   CI_LOCAL_BUILD_DIR  generated artifacts (xcodeproj, DerivedData, SwiftPM scratch, logs); default /tmp/tt-ci-local
# Exit codes: 0 all steps passed, 1 a step failed, 2 usage error.
#
# TS analogy: an `npm run ci` that chains lint, test and build, with `--silent` output for passing steps.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="${CI_LOCAL_BUILD_DIR:-/tmp/tt-ci-local}"
case "$BUILD_DIR" in /*) ;; *) BUILD_DIR="$PWD/$BUILD_DIR" ;; esac  # relative: against the caller's directory, not the repo
export BUILD_DIR

USAGE="usage: ci-local.sh [--dry-run] [--only <step>] [--help]"
XCB='-project "$BUILD_DIR/xcodegen/TimeTracker.xcodeproj" -scheme TimeTracker -destination "platform=macOS" -derivedDataPath "$BUILD_DIR/dd"'

# The app-hosted tests launch the real app, which opens the store under the home directory. TEST_RUNNER_<VAR>
# is passed to the test host as <VAR>; CFFIXED_USER_HOME moves its home into the build dir (INV-12).
# If no store file appears under it, the redirect failed and the step fails loudly.
APP_TESTS='rm -rf "$BUILD_DIR/home" && mkdir -p "$BUILD_DIR/home" && TEST_RUNNER_CFFIXED_USER_HOME="$BUILD_DIR/home" xcodebuild '"$XCB"' test && { [ -n "$(find "$BUILD_DIR/home/Library" -name store.sqlite 2>/dev/null)" ] || { echo "redirect of the test host home had no effect: the hosted app may have opened the live store (INV-12)"; false; }; }'

# name|command, evaluated with bash -c in the repo root.
STEPS=(
  'lint|swiftlint --strict'
  'token-guard|scripts/check-tokens.sh'
  'token-guard-tests|scripts/test-check-tokens.sh'
  'cyrillic-guard|scripts/check-no-cyrillic.sh'
  'cyrillic-guard-tests|scripts/test-check-no-cyrillic.sh'
  'core-tests|swift test --package-path Packages/TimeTrackerCore --scratch-path "$BUILD_DIR/swiftpm"'
  'coverage|bash scripts/coverage.sh'
  'xcodegen|mkdir -p "$BUILD_DIR/xcodegen" && xcodegen generate --spec project.yml --project "$BUILD_DIR/xcodegen"'
  "build|xcodebuild $XCB build"
  "app-tests|$APP_TESTS"
)

DRY=0
ONLY=""
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY=1; shift ;;
    --only)
      if [ $# -lt 2 ]; then echo "ci-local: --only needs a step name" >&2; echo "$USAGE" >&2; exit 2; fi
      ONLY="$2"; shift 2 ;;
    --help|-h) echo "$USAGE"; exit 0 ;;
    *) echo "ci-local: unknown argument: $1" >&2; echo "$USAGE" >&2; exit 2 ;;
  esac
done

if [ -n "$ONLY" ]; then
  found=0
  for entry in "${STEPS[@]}"; do [ "${entry%%|*}" = "$ONLY" ] && found=1; done
  if [ "$found" -eq 0 ]; then echo "ci-local: unknown step: $ONLY" >&2; echo "$USAGE" >&2; exit 2; fi
fi

cd "$ROOT"
LOG_DIR="$BUILD_DIR/logs"
[ "$DRY" -eq 1 ] || mkdir -p "$LOG_DIR"

SUMMARY=""
TOTAL_START="$(date +%s)"
index=0
for entry in "${STEPS[@]}"; do
  name="${entry%%|*}"
  cmd="${entry#*|}"
  index=$((index + 1))
  [ -z "$ONLY" ] || [ "$ONLY" = "$name" ] || continue

  if [ "$DRY" -eq 1 ]; then
    printf '%d. %-18s %s\n' "$index" "$name" "$cmd"
    continue
  fi

  log="$LOG_DIR/$index-$name.log"
  echo "==> $name"
  start="$(date +%s)"
  code=0
  bash -c "$cmd" > "$log" 2>&1 || code=$?
  secs=$(( $(date +%s) - start ))
  if [ "$code" -ne 0 ]; then
    SUMMARY="$SUMMARY$(printf '%-18s %-6s %5ss' "$name" FAIL "$secs")"$'\n'
    tail -n 40 "$log"
    echo "FAILED: step '$name' (exit $code), full log: $log" >&2
    printf '\n%-18s %-6s %6s\n%s' step status time "$SUMMARY"
    exit 1
  fi
  SUMMARY="$SUMMARY$(printf '%-18s %-6s %5ss' "$name" ok "$secs")"$'\n'
done

[ "$DRY" -eq 1 ] && exit 0
total=$(( $(date +%s) - TOTAL_START ))
printf '\n%-18s %-6s %6s\n%s' step status time "$SUMMARY"
printf '%-18s %-6s %5ss\n' total "" "$total"
