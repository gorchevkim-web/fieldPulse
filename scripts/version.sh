#!/usr/bin/env bash
# VERSIONING (never edited by hand)
#   version name  = MAJOR.MINOR.PATCH from pubspec.yaml (or a v1.2.3 git tag in CI)
#   version code  = minutes since 2024-01-01 UTC
#                   -> always goes up, unique per build, works on hotfix branches too,
#                      fits Android's limit (2,100,000,000) for ~4000 years.
#                   Same number is used as the iOS build number (CFBundleVersion).
#   ./scripts/version.sh name   -> 1.0.0
#   ./scripts/version.sh code   -> 1551234
set -euo pipefail
cd "$(dirname "$0")/.."
case "${1:-code}" in
  name)
    if [[ -n "${GITHUB_REF_NAME:-}" && "${GITHUB_REF_NAME}" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
      echo "${GITHUB_REF_NAME#v}"
    else
      grep -E '^version:' pubspec.yaml | sed -E 's/version: *([0-9.]+).*/\1/'
    fi ;;
  code)
    echo $(( ( $(date -u +%s) - 1704067200 ) / 60 )) ;;
  *) echo "usage: $0 name|code"; exit 1 ;;
esac
