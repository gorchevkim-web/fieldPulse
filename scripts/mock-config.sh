#!/usr/bin/env bash
# DEMO of "Recovery": change what GET /app-config returns while the app is running.
#   ./scripts/mock-config.sh force-update   -> minSupportedVersion 99.0.0  => app shows "Update required"
#   ./scripts/mock-config.sh kill-switch    -> incentives flag false       => Incentives tab disappears
#   ./scripts/mock-config.sh normal         -> back to normal
# Then bring the app to the foreground (or reopen it): it re-reads the config on resume.
set -euo pipefail
cd "$(dirname "$0")/.."
SPEC=mock-api/fieldpulse-mock-api.yaml

# Writes into the SAME file (no sed -i): sed -i swaps in a new file, and Prism keeps
# watching the old one, so only the first switch would reach the running mock.
set_config() {
  local new
  new=$(sed -E -e "s/(minSupportedVersion: )'[^']*'/\1'$1'/" \
               -e "s/(                  incentives: )(true|false)/\1$2/" "$SPEC")
  printf '%s\n' "$new" > "$SPEC"
}

case "${1:-}" in
  force-update) set_config "99.0.0" true ;;
  kill-switch)  set_config "1.0.0"  false ;;
  normal)       set_config "1.0.0"  true ;;
  *) echo "usage: $0 normal|force-update|kill-switch"; exit 1 ;;
esac
echo "app-config is now:"
sleep 3
curl -s -m 5 http://localhost:4010/app-config || echo "(mock API not running: start ./scripts/mock-api.sh)"
echo
