#!/usr/bin/env bash
# The newest released Xcode on the image, or the newest of one major version:
#   select-xcode.sh [26]
# Betas and release candidates are left out.
set -euo pipefail
for app in $(ls -d /Applications/Xcode_${1:-}*.app | sort -Vr); do
  case "$(realpath "$app")" in *[Bb]eta*|*_[Rr][Cc]*|*[Cc]andidate*) continue ;; esac
  echo "DEVELOPER_DIR=$app/Contents/Developer" >> "$GITHUB_ENV"
  echo "Selected $(realpath "$app")"
  exit 0
done
echo "::error::no released Xcode on this image"
exit 1
