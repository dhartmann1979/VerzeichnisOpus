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
  pfx=$(mktemp --suffix=.pfx)
  # tolerant dekodieren: Zeilenumbrüche, Anführungszeichen und
  # "-----BEGIN …-----"-Zeilen (z. B. aus certutil -encode) entfernen
  printf '%s' "$WINDOWS_PFX_BASE64" | tr -d '\r"' | grep -v '^-----' | tr -d ' \n\t' | base64 -d > "$pfx" 2>/dev/null || true
fi
if [ -z "$pfx" ]; then echo "::warning::Kein Windows-Zertifikat – Dateien bleiben unsigniert."; exit 0; fi
pass="${WINDOWS_PFX_PASSWORD:-}"
# Prüfen, ob das Zertifikat lesbar ist. Ältere PFX (RC2/3DES) wandelt
# OpenSSL 3 mit -legacy in ein modernes PKCS#12 um. Ein PEM-Paket
# (Schlüssel + Zertifikat) wird ebenfalls in PKCS#12 umgewandelt.
if ! openssl pkcs12 -in "$pfx" -passin "pass:$pass" -noout 2>/dev/null; then
  fixed=$(mktemp --suffix=.pfx)
  if openssl pkcs12 -legacy -in "$pfx" -passin "pass:$pass" -nodes 2>/dev/null \
      | openssl pkcs12 -export -passout "pass:$pass" -out "$fixed" 2>/dev/null; then
    echo "Altes PFX-Format erkannt und umgewandelt."
    pfx="$fixed"
  elif grep -q -- '-----BEGIN' "$pfx" 2>/dev/null \
      && openssl pkcs12 -export -in "$pfx" -inkey "$pfx" -passout "pass:$pass" -out "$fixed" 2>/dev/null; then
    echo "PEM-Zertifikat erkannt und in PKCS#12 umgewandelt."
    pfx="$fixed"
  else
    echo "::warning::WINDOWS_PFX_BASE64 ist kein lesbares PKCS#12-Zertifikat (oder das Passwort stimmt nicht) – Dateien bleiben unsigniert. Siehe docs/SIGNIERUNG.md."
    exit 0
  fi
fi
ts="${TIMESTAMP_URL:-http://timestamp.digicert.com}"
for f in "$@"; do
  args=(sign -pkcs12 "$pfx" -pass "$pass" -n "VerzeichnisOpus"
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
