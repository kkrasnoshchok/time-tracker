#!/usr/bin/env bash
# Install or update the personal macOS app. TT_INSTALL_DIR and TT_SUPPORT_DIR override the defaults.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
support_dir="${TT_SUPPORT_DIR:-$HOME/Library/Application Support/TimeTracker}"
install_dir="${TT_INSTALL_DIR:-/Applications}"
if [[ -z "${TT_INSTALL_DIR:-}" && ! -w "$install_dir" ]]; then
  install_dir="$HOME/Applications"
fi

require_closed() {
  if /usr/bin/pgrep -q -x TimeTracker || /usr/bin/pgrep -q -x 'Time Tracker'; then
    echo "Quit Time Tracker and run the installer again." >&2
    exit 1
  fi
}

require_closed
mkdir -p "$install_dir"
exec 9>"$install_dir/.time-tracker-install.lock"
if ! /usr/bin/lockf -t 0 9; then
  echo "Another Time Tracker installation is in progress." >&2
  exit 1
fi

installed="$install_dir/Time Tracker.app"
if [[ -L "$installed" || ( -e "$installed" && ! -d "$installed" ) ]]; then
  echo "Unexpected item at $installed. Move it before installing." >&2
  exit 1
fi
stage="$(mktemp -d "$install_dir/.time-tracker-install.XXXXXX")"
build_dir=""
keep_stage=0
cleanup() {
  if [[ -n "$build_dir" ]]; then rm -rf "$build_dir"; fi
  if [[ "$keep_stage" == 0 ]]; then rm -rf "$stage"; fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
build_dir="$(mktemp -d "${TMPDIR:-/tmp}/tt-install.XXXXXX")"

build="$(date +%s)"
if [[ -d "$installed" ]]; then
  old_build="$(/usr/libexec/PlistBuddy -c 'Print CFBundleVersion' "$installed/Contents/Info.plist")"
  if [[ "$old_build" =~ ^[0-9]{1,14}$ ]] && (( 10#$old_build >= build )); then
    build=$((10#$old_build + 1))
  fi
fi

xcodegen generate --spec "$root/project.yml" --project "$build_dir" >&2
xcodebuild -project "$build_dir/TimeTracker.xcodeproj" -scheme TimeTracker -destination 'platform=macOS' \
  -configuration Release -derivedDataPath "$build_dir/dd" \
  CODE_SIGNING_ALLOWED=NO CURRENT_PROJECT_VERSION="$build" -quiet build >&2
swift build --package-path "$root/Packages/TimeTrackerCore" --scratch-path "$build_dir/swiftpm" \
  -c release --product TimeTrackerInstaller >&2
installer="$build_dir/swiftpm/release/TimeTrackerInstaller"

staged="$stage/Time Tracker.app"
/usr/bin/ditto "$build_dir/dd/Build/Products/Release/TimeTracker.app" "$staged"
identity="$(/usr/bin/security find-identity -v -p codesigning | awk '/"Apple Development:/ && !found {print $2; found=1}')"
if [[ -z "$identity" ]]; then
  echo "Warning: Apple Development identity unavailable. Ad-hoc signing may reset macOS permissions on update." >&2
  identity="-"
fi
/usr/bin/codesign --force --options runtime --sign "$identity" "$staged" >&2
/usr/bin/codesign --verify --deep --strict "$staged"
version="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$staged/Contents/Info.plist")"

require_closed
snapshot="No existing database"
store="$support_dir/store.sqlite"
if [[ -e "$store" ]]; then
  snapshot="$("$installer" snapshot "$store" "$support_dir/Backups" "$version" "$build")"
fi
require_closed

rollback="First install. Keep any earlier app and use its matching database snapshot."
if [[ -d "$installed" ]]; then
  # The exchange leaves the previous app at the staging path, even if the script is interrupted.
  keep_stage=1
  rollback="Quit Time Tracker, then replace the app with $staged. Use a matching snapshot for schema downgrades."
fi
"$installer" replace "$staged" "$installed"

printf '%s\n' \
  "Installed Time Tracker $version (build $build)." \
  "Application: $installed" \
  "Database snapshot: $snapshot" \
  "Rollback: $rollback" \
  "Migration error: use the recovery screen to export entries and keep the snapshot for recovery."
