#!/usr/bin/env bash
# Everything CI checks, from a clean clone. The package tests need a Mac with
# Xcode; without it only the source checks run, and the script says so.
set -euo pipefail
cd "$(dirname "$0")/.."

python3 -m unittest discover -s scripts/tests
python3 scripts/guards.py
python3 scripts/provenance.py render --check

if ! command -v xcodebuild > /dev/null; then
  echo "NOT RUN: the package tests. They need xcodebuild." >&2
  exit 3
fi

build=${BUILD_DIR:-$PWD/Packages/.build/xcode}
log=$build/test.log
device=${SIMULATOR:-$(.github/scripts/pick-simulator.py)}
mkdir -p "$build"

# Built first, then the simulator started and waited for, then one package after
# another. All at once, a test runner sometimes hung before its first test.
run() {
  (cd Packages && xcodebuild "$@" -scheme EnergentKits-Package -destination "id=$device" \
    -derivedDataPath "$build") >> "$log" 2>&1 \
    || { grep -E 'error:|failed|encountered an error' "$log" | head -40; tail -40 "$log"; exit 1; }
}
: > "$log"
run build-for-testing
xcrun simctl bootstatus "$device" -b > "$build/boot.log" 2>&1 || { tail -20 "$build/boot.log"; exit 1; }
run test-without-building -parallel-testing-enabled NO -resultBundlePath "$build/tests-$(date +%s).xcresult"

# Every test that is written must have run: a package that collects nothing is green too.
written=$(grep -rhE '^ *(@MainActor )?func test' Packages/Tests | wc -l | tr -d ' ')
count=$(grep -cE "^Test Case .* passed" "$log" || true)
echo "Tests run: $count of $written"
[ "$written" -gt 0 ] && [ "$count" -eq "$written" ] || { echo "::error::not every test ran"; exit 1; }

warnings=$(grep -oE '[A-Za-z0-9_+/.-]+\.swift:[0-9]+:[0-9]+: warning: .*' "$log" | sort -u || true)
[ -z "$warnings" ] || { echo "::error::warnings are not allowed:"; echo "$warnings"; exit 1; }

(cd Packages && xcodebuild build -scheme EnergentKits-Package -configuration Release \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath "$build") > "$build/release.log" 2>&1 \
  || { tail -40 "$build/release.log"; exit 1; }
scripts/scan_release.sh "$build/Build/Products/Debug-iphonesimulator" "$build/Build/Products/Release-iphonesimulator"
