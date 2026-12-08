#!/usr/bin/env bash
# Run the app in one environment on a connected phone or emulator.
#   ./scripts/run.sh dev        (or staging / prod)
# Extra flutter args can follow, e.g.  ./scripts/run.sh dev --release
set -euo pipefail
cd "$(dirname "$0")/.."
FLAVOR="${1:-dev}"; shift || true
[[ -f "config/$FLAVOR.json" ]] || { echo "unknown flavor: $FLAVOR (dev|staging|prod)"; exit 1; }

# Make http://localhost:4010 on the phone reach the mock API on this laptop (USB or emulator).
adb reverse tcp:4010 tcp:4010 >/dev/null 2>&1 || echo "note: adb reverse failed (is a device connected?)"

exec flutter run --flavor "$FLAVOR" --dart-define-from-file="config/$FLAVOR.json" "$@"
