#!/usr/bin/env bash
# No-Cyrillic guard (E03B-REQ-19, INV-15): fails if a Swift string literal in the interface code
# contains a Cyrillic letter. Comments are ignored; user data never lives in source.
# Usage: scripts/check-no-cyrillic.sh [<dir>...]   (default: App Packages/TimeTrackerCore/Sources)
# Exit codes: 0 clean, 1 violations found (prints file:line), 2 missing path.
#
# TS analogy: an ESLint rule that bans non-English string literals in the UI layer.
set -euo pipefail
export LC_ALL=en_US.UTF-8

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
[ $# -gt 0 ] || set -- App Packages/TimeTrackerCore/Sources
for dir in "$@"; do
  [ -e "$dir" ] || { echo "check-no-cyrillic: path not found: $dir" >&2; exit 2; }
done

# A literal is "..." on one line; a line that starts with // (incl. ///) is a comment.
hits="$(grep -rnE --include='*.swift' '"[^"]*[А-Яа-яЁё][^"]*"' "$@" | grep -vE '^[^:]+:[0-9]+:[[:space:]]*//' || true)"
if [ -n "$hits" ]; then
  echo "$hits"
  echo "check-no-cyrillic: interface strings must be English (INV-15)" >&2
  exit 1
fi
