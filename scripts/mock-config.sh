#!/usr/bin/env bash
# DEMO of "Recovery": change what GET /app-config returns while the app is running.
#   ./scripts/mock-config.sh force-update   -> minSupportedVersion 99.0.0  => app shows "Update required"
#   ./scripts/mock-config.sh kill-switch    -> incentives flag false       => Incentives tab disappears
#   ./scripts/mock-config.sh normal         -> back to normal
# Then bring the app to the foreground (or reopen it): it re-reads the config on resume.
set -euo pipefail
cd "$(dirname "$0")/.."
SPEC=mock-api/fieldpulse-mock-api.yaml

set_min()  { sed -i.bak -E "s/(minSupportedVersion: )'[^']*'/\1'$1'/" "$SPEC"; }
set_flag() { sed -i.bak -E "s/(                  incentives: )(true|false)/\1$1/" "$SPEC"; }

case "${1:-}" in
  force-update) set_min "99.0.0"; set_flag true ;;
  kill-switch)  set_min "1.0.0";  set_flag false ;;
  normal)       set_min "1.0.0";  set_flag true ;;
  *) echo "usage: $0 normal|force-update|kill-switch"; exit 1 ;;
esac
rm -f "$SPEC.bak"
echo "app-config is now:"
sleep 2
curl -s http://localhost:4010/app-config || echo "(mock API not running: start ./scripts/mock-api.sh)"
echo
