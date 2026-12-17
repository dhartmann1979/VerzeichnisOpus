#!/bin/bash
# Signiert APKs (apksigner) und AABs (jarsigner) unter Linux.
#   sign-android.sh <datei.apk|.aab> [...]
# Umgebung: ANDROID_KEYSTORE_BASE64, ANDROID_KEYSTORE_PASSWORD, ANDROID_KEY_ALIAS, ANDROID_KEY_PASSWORD
set -euo pipefail
if [ -z "${ANDROID_KEYSTORE_BASE64:-}" ]; then
  echo "::warning::Kein Android-Keystore – Pakete behalten die Debug-Signatur."; exit 0
fi
ks=$(mktemp --suffix=.jks); echo "$ANDROID_KEYSTORE_BASE64" | base64 -d > "$ks"
bt=$(ls -d "${ANDROID_HOME:-$ANDROID_SDK_ROOT}"/build-tools/* | sort -V | tail -1)
for f in "$@"; do
  case "$f" in
    *.apk)
      "$bt/zipalign" -f -p 4 "$f" "$f.aligned" && mv "$f.aligned" "$f"
      "$bt/apksigner" sign --ks "$ks" --ks-pass "pass:$ANDROID_KEYSTORE_PASSWORD" \
        --ks-key-alias "$ANDROID_KEY_ALIAS" --key-pass "pass:${ANDROID_KEY_PASSWORD:-$ANDROID_KEYSTORE_PASSWORD}" "$f"
      "$bt/apksigner" verify --print-certs "$f" | head -3 ;;
    *.aab)
      zip -q -d "$f" 'META-INF/*' || true
      jarsigner -keystore "$ks" -storepass "$ANDROID_KEYSTORE_PASSWORD" \
        -keypass "${ANDROID_KEY_PASSWORD:-$ANDROID_KEYSTORE_PASSWORD}" -sigalg SHA256withRSA -digestalg SHA-256 "$f" "$ANDROID_KEY_ALIAS" ;;
  esac
done
rm -f "$ks"
