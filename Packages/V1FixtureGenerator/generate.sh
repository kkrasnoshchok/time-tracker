#!/usr/bin/env bash
# Regenerates Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/Fixtures/v1 with v1 0.1.1 code (E01A-REQ-01).
# Usage: Packages/V1FixtureGenerator/generate.sh   (TT_V1_WORKTREE overrides the worktree path)
set -euo pipefail

repo=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
tag=v1-0.1.1
worktree=${TT_V1_WORKTREE:-/tmp/tt-v1-wt}
out="$repo/Packages/TimeTrackerCore/Tests/TimeTrackerCoreTests/Fixtures/v1"

created=0
if [ ! -d "$worktree" ]; then
  git -C "$repo" worktree add --detach "$worktree" "$tag"
  created=1
fi
commit=$(git -C "$worktree" rev-parse HEAD)
if [ "$commit" != "$(git -C "$repo" rev-parse "$tag^{commit}")" ]; then
  echo "error: $worktree is at $commit, not at $tag" >&2
  exit 2
fi
if [ -n "$(git -C "$worktree" status --porcelain)" ]; then
  echo "error: $worktree has local changes; the fixture must come from unmodified $tag code" >&2
  exit 2
fi

generator="$worktree/Packages/V1FixtureGenerator"
rm -rf "$generator"
mkdir -p "$generator"
cp -R "$repo/Packages/V1FixtureGenerator/Package.swift" "$repo/Packages/V1FixtureGenerator/Sources" "$generator/"
scratch=$(mktemp -d)
cleanup() {
  rm -rf "$scratch" "$generator"
  if [ "$created" = 1 ]; then git -C "$repo" worktree remove --force "$worktree"; fi
}
trap cleanup EXIT

swift run --package-path "$generator" V1FixtureGenerator "$scratch" "$tag" "$commit"

mkdir -p "$out"
for name in store.sqlite store.sqlite-wal store.sqlite-shm expected.json; do
  cp "$scratch/$name" "$out/$name"
done
echo "fixture written to $out from $tag ($commit)"
