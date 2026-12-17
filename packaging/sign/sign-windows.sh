#!/bin/bash
# Authenticode-Signatur unter Linux mit osslsigncode.
#   sign-windows.sh <datei.exe|.dll> [...]
# Umgebung:
#   WINDOWS_PFX_BASE64   PKCS#12-Zertifikat (Base64)  – oder WINDOWS_PFX_FILE
#   WINDOWS_PFX_PASSWORD Passwort
#   TIMESTAMP_URL        optional, Standard http://timestamp.digicert.com
# Ohne Zertifikat wird nichts signiert (Exit 0, Hinweis).
set -euo pipefail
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
