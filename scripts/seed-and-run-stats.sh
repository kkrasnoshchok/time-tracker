#!/usr/bin/env bash
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
app="${TT_APP_BINARY:-/tmp/tt-resume-20261220/dd/Build/Products/Debug/TimeTracker.app/Contents/MacOS/TimeTracker}"
if pgrep -x TimeTracker > /dev/null; then
    printf '%s\n' 'Quit Time Tracker before opening the isolated demo.'
    exit 1
fi
if [[ ! -x "$app" ]]; then
    printf '%s\n' 'Build the current app first; set TT_APP_BINARY to its executable.'
    exit 1
fi
workspace="$(mktemp -d "${TMPDIR:-/tmp}/tt-stats-demo.XXXXXX")"
mkdir "$workspace/home" "$workspace/store"
printf 'Demo data: %s\n' "$workspace/store"
TT_SEED_OUT="$workspace/store" swift test --package-path "$repo/Packages/TimeTrackerCore" --filter RealisticStoreExport
export CFFIXED_USER_HOME="$workspace/home"
exec "$app" -TTStorePath "$workspace/store/store.sqlite"
