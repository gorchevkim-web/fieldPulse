#!/usr/bin/env bash
# ============================================================================
# ONE COMMAND production release build (Android).
#   ./scripts/build-release.sh
# Produces in dist/<version>-<code>/:
#   app-prod-release.aab   signed (upload key) + minified (R8) App Bundle
#   mapping.txt            R8 mapping (readable Java/Kotlin stack traces)
#   debug-symbols.zip      Dart symbols (readable Dart stack traces, --obfuscate)
#   release-notes.txt      generated from git commits since the last tag
#   SHA256SUMS
# Uploads symbols + mapping to Sentry when SENTRY_AUTH_TOKEN is set.
# Store upload is a separate, deliberate step:  cd android && fastlane deploy
# ============================================================================
set -euo pipefail
cd "$(dirname "$0")/.."

FLAVOR=prod
NAME="$(./scripts/version.sh name)"
CODE="$(./scripts/version.sh code)"
OUT="dist/$NAME-$CODE"
SYMBOLS="build/symbols/$CODE"
echo "==> FieldPulse $NAME ($CODE) $FLAVOR"

# 1. Signing secrets must exist (env vars or android/key.properties). Never in git.
if [[ -z "${FP_UPLOAD_KEYSTORE_PATH:-}" && ! -f android/key.properties ]]; then
  echo "ERROR: no upload key. Run ./scripts/create-keystore.sh or set FP_UPLOAD_* env vars."; exit 1
fi

# 2. Same quality gate as CI: never release something that fails lint or tests.
flutter pub get
flutter gen-l10n
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test

# 3. Tag the build for Sentry so the R8 mapping file can be matched to crashes.
PROGUARD_UUID="$(python3 -c 'import uuid; print(uuid.uuid4())')"
mkdir -p android/app/src/prod/assets
echo "io.sentry.ProguardUuids=$PROGUARD_UUID" > android/app/src/prod/assets/sentry-debug-meta.properties

# 4. Build: signed, R8-minified, Dart code obfuscated, symbols kept outside the app.
flutter build appbundle --release --flavor "$FLAVOR" \
  --dart-define-from-file="config/$FLAVOR.json" \
  --build-name="$NAME" --build-number="$CODE" \
  --obfuscate --split-debug-info="$SYMBOLS" \
  --extra-gen-snapshot-options=--save-obfuscation-map=build/app/obfuscation.map.json

# 5. Release notes from commits since the last tag (also used by fastlane for Play "What's new").
LAST_TAG="$(git describe --tags --abbrev=0 2>/dev/null || true)"
mkdir -p "$OUT" android/fastlane/metadata/android/en-US/changelogs
{
  echo "FieldPulse $NAME ($CODE)"
  echo
  git log --no-merges --pretty='- %s' ${LAST_TAG:+$LAST_TAG..HEAD} | head -40
} > "$OUT/release-notes.txt"
# Play limits "What's new" to 500 chars.
head -c 500 "$OUT/release-notes.txt" > "android/fastlane/metadata/android/en-US/changelogs/$CODE.txt"

# 6. Collect artifacts.
cp build/app/outputs/bundle/prodRelease/app-prod-release.aab "$OUT/"
cp build/app/outputs/mapping/prodRelease/mapping.txt "$OUT/" 2>/dev/null || echo "warn: no mapping.txt"
(cd "$SYMBOLS" && zip -qr "$OLDPWD/$OUT/debug-symbols.zip" .)
(cd "$OUT" && sha256sum * > SHA256SUMS)

# 7. Crash-report symbols to Sentry (free tier). Skipped when no token (local demo).
if [[ -n "${SENTRY_AUTH_TOKEN:-}" ]]; then
  SENTRY_RELEASE="fieldpulse@$NAME+$CODE" SENTRY_DIST="$CODE" dart run sentry_dart_plugin
  npx --yes @sentry/cli upload-proguard --uuid "$PROGUARD_UUID" "$OUT/mapping.txt"
else
  echo "note: SENTRY_AUTH_TOKEN not set -> symbols/mapping kept in $OUT but not uploaded"
fi
rm -f android/app/src/prod/assets/sentry-debug-meta.properties

# 8. Show proof it is signed with the upload key (not the debug key).
jarsigner -verify -verbose:summary "$OUT/app-prod-release.aab" 2>/dev/null | grep -E "jar verified|CN=" | head -3 || true

echo
echo "==> Done: $OUT"
ls -lh "$OUT"
echo "Next (needs Play account): cd android && fastlane deploy rollout:0.1"
