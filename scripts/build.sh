#!/usr/bin/env bash
# Build an installable APK for one environment (for testers / the demo).
#   ./scripts/build.sh dev            -> debug APK
#   ./scripts/build.sh staging release
# All three can be installed side by side (different application ids).
set -euo pipefail
cd "$(dirname "$0")/.."
FLAVOR="${1:-dev}"
MODE="${2:-debug}"
BUILD_NUMBER="$(./scripts/version.sh code)"
flutter build apk --flavor "$FLAVOR" "--$MODE" \
  --dart-define-from-file="config/$FLAVOR.json" \
  --build-number="$BUILD_NUMBER"
echo "APK: build/app/outputs/flutter-apk/app-$FLAVOR-$MODE.apk"
