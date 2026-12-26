#!/usr/bin/env bash
# Tests for scripts/check-no-cyrillic.sh against fixtures. Usage: scripts/test-check-no-cyrillic.sh
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
GUARD="$HERE/check-no-cyrillic.sh"
FIX="scripts/fixtures/no-cyrillic"
FAILED=0

check() {
  local name="$1" expected="$2" needle="$3"; shift 3
  local code=0 out
  out="$("$GUARD" "$@" 2>&1)" || code=$?
  if [ "$code" -eq "$expected" ] && { [ -z "$needle" ] || [[ "$out" == *"$needle"* ]]; }; then
    echo "PASS $name"
  else
    echo "FAIL $name (exit $code, expected $expected)"; echo "$out" | sed 's/^/     | /'; FAILED=1
  fi
}

check "comments and English literals pass" 0 "" "$FIX/clean"
check "a Russian literal fails with file:line" 1 "Dirty.swift:2:" "$FIX/dirty"
check "a missing path is a usage error" 2 "not found" "$FIX/missing"
exit "$FAILED"
