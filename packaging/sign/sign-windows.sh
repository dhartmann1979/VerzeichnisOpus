#!/bin/bash
# Authenticode-Signatur unter Linux mit osslsigncode.
#   sign-windows.sh <datei.exe|.dll> [...]
# Umgebung:
#   WINDOWS_PFX_BASE64   PKCS#12-Zertifikat (Base64)  – oder WINDOWS_PFX_FILE
#   WINDOWS_PFX_PASSWORD Passwort
#   TIMESTAMP_URL        optional, Standard http://timestamp.digicert.com
# Alternativ Cloud-Signierung mit jsign (Schluessel im HSM des Anbieters, keine .pfx noetig):
#   SSL.com eSigner:        ESIGNER_USERNAME, ESIGNER_PASSWORD, ESIGNER_CREDENTIAL_ID, ESIGNER_TOTP_SECRET
#   Azure Artifact Signing: AZURE_TENANT_ID, AZURE_CLIENT_ID, AZURE_CLIENT_SECRET,
#                           AZURE_SIGNING_ENDPOINT, AZURE_SIGNING_ACCOUNT, AZURE_SIGNING_PROFILE
# Ohne Zertifikat wird nichts signiert (Exit 0, Hinweis).
set -euo pipefail
JSIGN_VERSION="${JSIGN_VERSION:-7.7}"

jsign_signieren() {
  local jar="${JSIGN_JAR:-$HOME/.local/share/jsign/jsign.jar}"
  if [ ! -f "$jar" ]; then
    mkdir -p "$(dirname "$jar")"
    curl -fsSL -o "$jar" "https://github.com/ebourg/jsign/releases/download/${JSIGN_VERSION}/jsign-${JSIGN_VERSION}.jar"
  fi
  java -jar "$jar" "$@"
}

if [ -n "${ESIGNER_USERNAME:-}" ]; then
  for f in "$@"; do
    jsign_signieren --storetype ESIGNER --storepass "$ESIGNER_USERNAME|$ESIGNER_PASSWORD" \
      --alias "$ESIGNER_CREDENTIAL_ID" --keypass "$ESIGNER_TOTP_SECRET" \
      --tsaurl http://ts.ssl.com --tsmode RFC3161 --alg SHA-256 \
      --name VerzeichnisOpus --url https://github.com/dhartmann1979/VerzeichnisOpus "$f"
    echo "signiert (SSL.com eSigner): $f"
  done
  exit 0
fi
if [ -n "${AZURE_CLIENT_ID:-}" ] && [ -n "${AZURE_SIGNING_ACCOUNT:-}" ]; then
  for f in "$@"; do
    jsign_signieren --storetype TRUSTEDSIGNING --keystore "${AZURE_SIGNING_ENDPOINT:-weu.codesigning.azure.net}" \
      --storepass "$AZURE_TENANT_ID|$AZURE_CLIENT_ID|$AZURE_CLIENT_SECRET" \
      --alias "$AZURE_SIGNING_ACCOUNT/$AZURE_SIGNING_PROFILE" --alg SHA-256 \
      --name VerzeichnisOpus --url https://github.com/dhartmann1979/VerzeichnisOpus "$f"
    echo "signiert (Azure Artifact Signing): $f"
  done
  exit 0
fi
pfx="${WINDOWS_PFX_FILE:-}"
if [ -z "$pfx" ] && [ -n "${WINDOWS_PFX_BASE64:-}" ]; then
  pfx=$(mktemp --suffix=.pfx); echo "$WINDOWS_PFX_BASE64" | base64 -d > "$pfx"
fi
if [ -z "$pfx" ]; then echo "::warning::Kein Windows-Zertifikat – Dateien bleiben unsigniert."; exit 0; fi
ts="${TIMESTAMP_URL:-http://timestamp.digicert.com}"
for f in "$@"; do
  args=(sign -pkcs12 "$pfx" -pass "${WINDOWS_PFX_PASSWORD:-}" -n "VerzeichnisOpus"
        -i "https://github.com/dhartmann1979/VerzeichnisOpus" -h sha256 -in "$f" -out "$f.signed")
  rm -f "$f.signed"
  if ! osslsigncode "${args[@]}" -ts "$ts"; then
    echo "::warning::Zeitstempel-Server nicht erreichbar – signiere ohne Zeitstempel."
    rm -f "$f.signed"
    osslsigncode "${args[@]}"
  fi
  mv "$f.signed" "$f"
  osslsigncode verify -in "$f" >/dev/null 2>&1 && echo "signiert: $f" || echo "::warning::Pruefung fehlgeschlagen fuer $f (z. B. selbstsigniertes Zertifikat)"
done
