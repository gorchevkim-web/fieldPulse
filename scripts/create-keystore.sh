#!/usr/bin/env bash
# Creates the Android UPLOAD keystore on this laptop (one time) and android/key.properties.
# Both are outside git (.gitignore). BACK UP the .jks and passwords in a password manager.
# With Play App Signing, Google keeps the real app-signing key; this key only proves uploads
# come from us. If it is lost: Play Console > App integrity > "Request upload key reset".
set -euo pipefail
cd "$(dirname "$0")/.."
KEY_DIR="${FP_KEY_DIR:-$HOME/.fieldpulse-keys}"
KEYSTORE="$KEY_DIR/upload-keystore.jks"
ALIAS="upload"
mkdir -p "$KEY_DIR"; chmod 700 "$KEY_DIR"

if [[ -f "$KEYSTORE" ]]; then
  echo "Keystore already exists: $KEYSTORE (not overwritten)"
else
  read -r -s -p "Choose a keystore password (min 6 chars): " PASS; echo
  keytool -genkeypair -v -keystore "$KEYSTORE" -storetype PKCS12 \
    -alias "$ALIAS" -keyalg RSA -keysize 4096 -validity 10000 \
    -storepass "$PASS" -keypass "$PASS" \
    -dname "CN=FieldPulse Upload, OU=Mobile, O=FieldPulse, C=AE"
  cat > android/key.properties <<PROPS
storeFile=$KEYSTORE
storePassword=$PASS
keyAlias=$ALIAS
keyPassword=$PASS
PROPS
  chmod 600 android/key.properties
  echo "Created $KEYSTORE and android/key.properties (git-ignored)."
fi
keytool -list -keystore "$KEYSTORE" -alias "$ALIAS" -storepass "$(grep storePassword android/key.properties | cut -d= -f2)" | grep -i "fingerprint" || true
