#!/usr/bin/env bash
# The newest released Xcode on the image; App Store Connect refuses betas.
set -euo pipefail
for app in $(ls -d /Applications/Xcode_*.app | sort -Vr); do
  case "$(realpath "$app")" in *[Bb]eta*|*_[Rr][Cc]*) continue ;; esac
  echo "DEVELOPER_DIR=$app/Contents/Developer" >> "$GITHUB_ENV"
  echo "Selected $(realpath "$app")"
  exit 0
done
echo "::error::no released Xcode on this image"
exit 1
