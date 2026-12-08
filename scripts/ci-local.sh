#!/usr/bin/env bash
# Runs exactly what the GitHub Actions CI runs on every pull request, on this laptop.
#   ./scripts/ci-local.sh
set -euo pipefail
cd "$(dirname "$0")/.."
echo "==> 1/5 dependencies";  flutter pub get
echo "==> 2/5 translations";  flutter gen-l10n
echo "==> 3/5 lint";          dart format --output=none --set-exit-if-changed lib test integration_test && flutter analyze
echo "==> 4/5 unit + UI tests"; flutter test --coverage
echo "==> 5/5 build";         flutter build apk --debug --flavor dev --dart-define-from-file=config/dev.json
echo "CI checks passed."
