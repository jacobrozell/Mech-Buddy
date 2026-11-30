#!/bin/bash
# Runs one LandscapeScreenshotUITests scenario with the host-side screenshot watcher.
# Usage: scripts/landscape-run.sh <testName> [outDir]   e.g. testBattleExtras /tmp/l3
# Env: UDID (default D6E88C26-...), DD (derived data, default /tmp/dd-land3)
set -u
name="$1"; out="${2:-/tmp/l3}"
udid="${UDID:-D6E88C26-060A-4FF9-B5ED-8A25F6379A5B}"; dd="${DD:-/tmp/dd-land3}"
here="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$out"
"$here/scripts/landscape-shots-watch.sh" "$udid" "$out" & watcher=$!
trap 'kill $watcher 2>/dev/null' EXIT
TEST_RUNNER_LANDSCAPE_DIR="$out" xcodebuild -project "$here/MechBuddy.xcodeproj" -scheme "${SCHEME:-MechBuddyUI}" \
  -destination "id=$udid" -derivedDataPath "$dd" test \
  -only-testing:"MechBuddyUITests/LandscapeScreenshotUITests/$name" 2>&1 | grep -E "Test Case|error:|TEST (SUCCEEDED|FAILED)" | tail -15
echo "misses:"; cat "$out/misses.txt" 2>/dev/null
