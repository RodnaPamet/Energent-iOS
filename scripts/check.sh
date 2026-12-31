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

(cd Packages && xcodebuild test -scheme EnergentKits-Package -destination "id=$device" \
  -derivedDataPath "$build" -resultBundlePath "$build/tests-$(date +%s).xcresult") > "$log" 2>&1 \
  || { grep -E 'error:|failed' "$log" | head -40; tail -40 "$log"; exit 1; }

# A suite that collects nothing is green too, so the count is part of the result.
count=$(grep -oE 'Executed [0-9]+ tests?' "$log" | grep -oE '[0-9]+' | sort -n | tail -1)
[ "${count:-0}" -gt 0 ] || { echo "::error::no test ran"; exit 1; }
echo "Tests run: $count"

warnings=$(grep -oE '[A-Za-z0-9_+/.-]+\.swift:[0-9]+:[0-9]+: warning: .*' "$log" | sort -u || true)
[ -z "$warnings" ] || { echo "::error::warnings are not allowed:"; echo "$warnings"; exit 1; }

(cd Packages && xcodebuild build -scheme EnergentKits-Package -configuration Release \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath "$build") > "$build/release.log" 2>&1 \
  || { tail -40 "$build/release.log"; exit 1; }
scripts/scan_release.sh "$build/Build/Products/Debug-iphonesimulator" "$build/Build/Products/Release-iphonesimulator"
