#!/usr/bin/env bash
# The UI test seam must not be in release code.
#
#   scripts/scan_release.sh <debug products> <release products>
#
# Looks in the compiled code, not in the source. The debug build must show both
# marks: a scan that finds nothing there would find nothing anywhere.
set -euo pipefail
debug=$1 release=$2
for mark in ENERGENT_UITEST_FIXTURES FixtureURLProtocol; do
  if ! grep -rqa --include='*.o' "$mark" "$debug"; then
    echo "::error::$mark is not in the debug build: the scan is looking in the wrong place"; exit 1
  fi
  if grep -rqa --include='*.o' --include='*.swiftmodule' "$mark" "$release"; then
    echo "::error::$mark is in the release build"; exit 1
  fi
done
find "$release" -name '*.o' | grep -q . || { echo "::error::no release code at $release"; exit 1; }
echo "The test seam is in the debug build and not in the release build."
