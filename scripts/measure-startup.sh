#!/usr/bin/env bash
# Measures COLD START on a connected Android phone (target: < 2 s on a mid-range phone).
# Use a release/profile build: debug builds are much slower and not representative.
#   ./scripts/build.sh dev release && adb install -r build/app/outputs/flutter-apk/app-dev-release.apk
#   ./scripts/measure-startup.sh com.fieldpulse.app.dev
set -euo pipefail
PKG="${1:-com.fieldpulse.app.dev}"
RUNS="${2:-10}"
total=0
for i in $(seq 1 "$RUNS"); do
  adb shell am force-stop "$PKG"
  adb shell pm trim-caches 1G >/dev/null 2>&1 || true
  sleep 1
  ms=$(adb shell am start -W -n "$PKG/com.fieldpulse.app.MainActivity" | grep TotalTime | awk '{print $2}')
  echo "run $i: ${ms} ms"
  total=$((total + ms))
done
echo "average cold start: $((total / RUNS)) ms (target < 2000 ms)"
