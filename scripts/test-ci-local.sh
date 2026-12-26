#!/usr/bin/env bash
# Tests for scripts/ci-local.sh. External tools (swiftlint, swift, xcodegen, xcodebuild) are PATH stubs,
# so nothing is built; the token guard scripts run for real against the repo.
# Usage: scripts/test-ci-local.sh
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
SCRIPT="$HERE/ci-local.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

FAILED=0
OUT=""
CODE=0

# expect <name> <expected-code> [expected-substring...]
expect() {
  local name="$1" code="$2" ok=1
  shift 2
  if [ "$CODE" -ne "$code" ]; then ok=0; fi
  local needle
  for needle in "$@"; do
    case "$OUT" in *"$needle"*) ;; *) ok=0 ;; esac
  done
  if [ "$ok" -eq 1 ]; then
    echo "PASS $name"
  else
    echo "FAIL $name (exit $CODE, expected $code)"
    echo "$OUT" | sed 's/^/     | /'
    FAILED=1
  fi
}

# expect_absent <name> <substring>: OUT must not contain the substring.
expect_absent() {
  case "$OUT" in
    *"$2"*) echo "FAIL $1 (found '$2')"; echo "$OUT" | sed 's/^/     | /'; FAILED=1 ;;
    *) echo "PASS $1" ;;
  esac
}

if [ ! -x "$SCRIPT" ]; then
  echo "FAIL ci-local.sh is missing or not executable: $SCRIPT"
  exit 1
fi

# Stubs: each logs its name to calls.log; swiftlint exits with $STUB_LINT_EXIT.
mkdir -p "$TMP/bin"
CALLS="$TMP/calls.log"
cat > "$TMP/codecov.json" <<'JSON'
{"data":[{"files":[{"filename":"/x/Sources/TimeTrackerCore/Domain/A.swift","summary":{"lines":{"count":10,"covered":10}}}]}]}
JSON
for tool in swiftlint xcodegen; do
  printf '#!/bin/sh\necho "%s $*" >> "%s"\nexit "${STUB_%s_EXIT:-0}"\n' \
    "$tool" "$CALLS" "$(echo "$tool" | tr '[:lower:]' '[:upper:]')" > "$TMP/bin/$tool"
done
# xcodebuild records the isolated home and store, and simulates creation of the test store.
cat > "$TMP/bin/xcodebuild" <<EOF3
#!/bin/sh
echo "xcodebuild \$* HOME_OVERRIDE=\${TEST_RUNNER_CFFIXED_USER_HOME:-unset} STORE_OVERRIDE=\${TEST_RUNNER_TT_TEST_STORE_PATH:-unset}" >> "$CALLS"
case "\$*" in *" test"*)
  if [ -n "\${TEST_RUNNER_TT_TEST_STORE_PATH:-}" ] && [ -z "\${STUB_NO_STORE_WRITE:-}" ]; then
    : > "\$TEST_RUNNER_TT_TEST_STORE_PATH"
  fi ;; esac
exit "\${STUB_XCODEBUILD_EXIT:-0}"
EOF3
cat > "$TMP/bin/swift" <<EOF2
#!/bin/sh
echo "swift \$*" >> "$CALLS"
case "\$*" in *--show-codecov-path*) echo "$TMP/codecov.json" ;; esac
exit 0
EOF2
chmod +x "$TMP/bin/"*

# run <args...>: fills OUT (stdout+stderr) and CODE; resets the call log.
run() {
  : > "$CALLS"
  CODE=0
  OUT="$(PATH="$TMP/bin:$PATH" CI_LOCAL_BUILD_DIR="$TMP/build" "$SCRIPT" "$@" 2>&1)" || CODE=$?
}

# Happy path: all steps in order, summary with seconds, exit 0.
run
expect "happy path" 0 "lint" "token-guard" "token-guard-tests" "cyrillic-guard" "cyrillic-guard-tests" "core-tests" "coverage" "xcodegen" "build" "app-tests" "total"
ORDER="$(printf '%s\n' "$OUT" | sed -n 's/^==> //p' | tr '\n' ' ')"
if [ "$ORDER" = "lint token-guard token-guard-tests cyrillic-guard cyrillic-guard-tests core-tests coverage xcodegen build app-tests " ]; then echo "PASS step order"; else echo "FAIL step order: $ORDER"; FAILED=1; fi
if printf '%s\n' "$OUT" | grep -Eq '^lint +ok +[0-9]+s$' && printf '%s\n' "$OUT" | grep -Eq '^total +[0-9]+s$'; then
  echo "PASS per-step seconds"
else
  echo "FAIL per-step seconds"; FAILED=1
fi
CALL_LOG="$(cat "$CALLS")"
case "$CALL_LOG" in *"-derivedDataPath $TMP/build/dd"*) echo "PASS derived data in build dir" ;; *) echo "FAIL derived data in build dir"; FAILED=1 ;; esac
case "$CALL_LOG" in *"-project $TMP/build/xcodegen/TimeTracker.xcodeproj"*) echo "PASS xcodeproj in build dir" ;; *) echo "FAIL xcodeproj in build dir"; FAILED=1 ;; esac
case "$CALL_LOG" in *"xcodegen generate --spec project.yml --project $TMP/build/xcodegen"*) echo "PASS xcodegen writes outside repo" ;; *) echo "FAIL xcodegen writes outside repo"; FAILED=1 ;; esac

# INV-12 / E01A-REQ-29: the app-hosted test run must not open the live store. The step redirects the
# hosted app's home directory into the build dir (TEST_RUNNER_ prefix = env for the test host).
case "$CALL_LOG" in *" test HOME_OVERRIDE=$TMP/build/hosted-tests."*"/home STORE_OVERRIDE=$TMP/build/hosted-tests."*"/store/store.sqlite"*) echo "PASS app-tests redirect the test host home" ;; *) echo "FAIL app-tests redirect the test host home"; FAILED=1 ;; esac
case "$CALL_LOG" in *" build HOME_OVERRIDE=unset"*|*"-derivedDataPath $TMP/build/dd build"*"HOME_OVERRIDE=unset"*) echo "PASS build step has no home override" ;; *) echo "FAIL build step has no home override"; FAILED=1 ;; esac
# If the redirect had no effect (the hosted app wrote nothing under the override), the step fails loudly.
CODE=0; : > "$CALLS"
OUT="$(STUB_NO_STORE_WRITE=1 PATH="$TMP/bin:$PATH" CI_LOCAL_BUILD_DIR="$TMP/build" "$SCRIPT" 2>&1)" || CODE=$?
expect "missing isolated store fails" 1 "FAILED" "app-tests" "isolated store"

# A relative CI_LOCAL_BUILD_DIR is resolved against the caller's directory, never inside the repo.
mkdir -p "$TMP/cwd"; : > "$CALLS"; CODE=0
OUT="$(cd "$TMP/cwd" && PATH="$TMP/bin:$PATH" CI_LOCAL_BUILD_DIR="rel" "$SCRIPT" --only build 2>&1)" || CODE=$?
expect "relative build dir runs" 0 "build"
case "$(cat "$CALLS")" in *"-derivedDataPath $TMP/cwd/rel/dd"*) echo "PASS relative build dir is made absolute" ;; *) echo "FAIL relative build dir is made absolute"; FAILED=1 ;; esac

# Failing step: later steps do not run, exit 1, failing step named.
: > "$CALLS"; CODE=0
OUT="$(STUB_SWIFTLINT_EXIT=1 PATH="$TMP/bin:$PATH" CI_LOCAL_BUILD_DIR="$TMP/build" "$SCRIPT" 2>&1)" || CODE=$?
expect "failing step stops" 1 "FAILED" "lint"
if [ -s "$CALLS" ] && grep -qE '^(swift|xcodegen|xcodebuild) ' "$CALLS"; then
  echo "FAIL later tools were invoked"; FAILED=1
else
  echo "PASS later tools were not invoked"
fi

# Failing step in the middle names that step.
CODE=0; : > "$CALLS"
OUT="$(STUB_XCODEGEN_EXIT=3 PATH="$TMP/bin:$PATH" CI_LOCAL_BUILD_DIR="$TMP/build" "$SCRIPT" 2>&1)" || CODE=$?
expect "mid-sequence failure" 1 "FAILED" "xcodegen"
if grep -q '^xcodebuild ' "$CALLS"; then echo "FAIL xcodebuild ran after xcodegen failed"; FAILED=1; else echo "PASS xcodebuild skipped after failure"; fi

# Bad flag: usage on stderr, exit 2.
CODE=0
OUT="$(PATH="$TMP/bin:$PATH" "$SCRIPT" --bogus 2>&1 >/dev/null)" || CODE=$?
expect "bad flag" 2 "usage"

# Unknown --only step and missing --only value are usage errors.
run --only nope;  expect "unknown step" 2 "unknown step"
run --only;       expect "--only without value" 2 "usage"

# Dry run: prints the step list, runs nothing.
run --dry-run
expect "dry run" 0 "lint" "token-guard-tests" "app-tests"
if [ -s "$CALLS" ]; then echo "FAIL dry run invoked tools"; FAILED=1; else echo "PASS dry run runs nothing"; fi

# --only runs exactly one step.
run --only lint
expect "only lint" 0 "lint"
if grep -qE '^(swift|xcodegen|xcodebuild) ' "$CALLS"; then echo "FAIL --only lint ran other tools"; FAILED=1; else echo "PASS --only runs one step"; fi

# --help prints usage, exit 0.
run --help
expect "help" 0 "usage"

# INV-12: the script never mentions the live store path.
if grep -q 'Application Support/TimeTracker' "$SCRIPT"; then
  echo "FAIL INV-12: script mentions the live store path"; FAILED=1
else
  echo "PASS INV-12: no live store path"
fi

if [ "$FAILED" -ne 0 ]; then
  echo "SOME TESTS FAILED"
  exit 1
fi
echo "ALL TESTS PASSED"
