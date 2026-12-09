#!/usr/bin/env bash
# Builds the demo kit for running FieldPulse on an Android emulator WITHOUT the source code:
#   dist/FieldPulse-Demo-Kit/  (+ .zip)
#     FieldPulse-staging-<version>.apk   talks to the laptop's mock at http://10.0.2.2:4010
#     fieldpulse-mock-api.yaml           the mock API spec
#     fieldpulse-demo.js                 start the mock + kill-switch / force-update / normal
#     FieldPulse-Code-Guide.pdf          (copied if present in dist/)
set -euo pipefail
cd "$(dirname "$0")/.."
NAME="$(./scripts/version.sh name)"
CODE="$(./scripts/version.sh code)"
KIT=dist/FieldPulse-Demo-Kit
flutter build apk --release --flavor staging \
  --dart-define-from-file=config/demo-emulator.json \
  --build-name="$NAME" --build-number="$CODE"
rm -rf "$KIT" && mkdir -p "$KIT"
cp build/app/outputs/flutter-apk/app-staging-release.apk "$KIT/FieldPulse-staging-$NAME.apk"
cp mock-api/fieldpulse-mock-api.yaml demo-kit/fieldpulse-demo.js "$KIT/"
[[ -f dist/FieldPulse-Code-Guide.pdf ]] && cp dist/FieldPulse-Code-Guide.pdf "$KIT/"
(cd dist && rm -f FieldPulse-Demo-Kit.zip && zip -qr FieldPulse-Demo-Kit.zip FieldPulse-Demo-Kit)
echo "Demo kit: $KIT  and  dist/FieldPulse-Demo-Kit.zip"
