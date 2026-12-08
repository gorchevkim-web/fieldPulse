#!/usr/bin/env bash
# Starts the mock backend on http://localhost:4010 (uses npx: nothing installed globally, no Docker).
# Prism reloads automatically when the YAML file changes, so mock-config.sh works live.
set -euo pipefail
cd "$(dirname "$0")/.."
SPEC="${1:-mock-api/fieldpulse-mock-api.yaml}"
echo "Mock API: http://localhost:4010   spec: $SPEC"
exec npx --yes @stoplight/prism-cli@5 mock -h 0.0.0.0 -p 4010 "$SPEC"
