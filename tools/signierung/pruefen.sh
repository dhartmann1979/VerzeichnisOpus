#!/bin/bash
# Prueft alle vorbereiteten Signier-Secrets, ohne etwas zu veraendern.
#   pruefen.sh            prueft die Dateien in ~/VerzeichnisOpus-Signierung/secrets
#   pruefen.sh --umgebung prueft Umgebungsvariablen (so laeuft es im GitHub-Workflow "Signierung pruefen")
# Rueckgabe 0 = alles Eingerichtete ist in Ordnung, 1 = mindestens ein Fehler.
[ "${1:-}" = --umgebung ] && export VO_AUS_UMGEBUNG=1
source "$(dirname "$0")/lib.sh"
set +e
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
FEHLER=0; ZUSAMMENFASSUNG=()
merke() { ZUSAMMENFASSUNG+=("$1|$2"); }
schlecht() { fehler "$*"; FEHLER=1; GRUPPE_OK=0; }

# gruppe "Titel" "SECRET1 SECRET2 ..." "optionale Secrets"  -> 0 = vollstaendig, 1 = leer (ueberspringen), 2 = unvollstaendig
gruppe() {
  local titel=$1 pflicht=$2 n=0 fehlt=()
  titel "$titel"
  for s in $pflicht; do if hat_secret "$s"; then n=$((n+1)); else fehlt+=("$s"); fi; done
  if [ $n -eq 0 ]; then info "${C_DIM}nicht eingerichtet${C_0}"; merke "$titel" "– nicht eingerichtet"; return 1; fi
  if [ ${#fehlt[@]} -gt 0 ]; then schlecht "Unvollstaendig, es fehlen: ${fehlt[*]}"; merke "$titel" "✘ unvollstaendig"; return 2; fi
  GRUPPE_OK=1; return 0
}
abschluss() { if [ "$GRUPPE_OK" = 1 ]; then merke "$1" "✔ in Ordnung"; else merke "$1" "✘ Fehler"; fi; }

p12_oeffnen() { # base64-secret passwort-secret ausgabe.pem
  secret "$1" | base64 -d > "$T/x.p12" 2>/dev/null || { schlecht "$1 ist kein gueltiges Base64"; return 1; }
  export P12PW; P12PW=$(secret "$2")
  openssl pkcs12 -in "$T/x.p12" -passin env:P12PW -nokeys -clcerts -out "$3" 2>/dev/null \
    || openssl pkcs12 -legacy -in "$T/x.p12" -passin env:P12PW -nokeys -clcerts -out "$3" 2>/dev/null \
    || { schlecht "$1 laesst sich mit $2 nicht oeffnen (falsches Passwort?)"; return 1; }
  openssl pkcs12 -in "$T/x.p12" -passin env:P12PW -nocerts -nodes 2>/dev/null | grep -q "PRIVATE KEY" \
    || openssl pkcs12 -legacy -in "$T/x.p12" -passin env:P12PW -nocerts -nodes 2>/dev/null | grep -q "PRIVATE KEY" \
    || { schlecht "$1 enthaelt keinen privaten Schluessel"; return 1; }
  ok "PKCS#12 oeffnet, privater Schluessel enthalten"
}
zert_zeigen() { # pem
  openssl x509 -in "$1" -noout -subject -enddate -nameopt oneline 2>/dev/null | sed 's/^/    /'
  openssl x509 -in "$1" -noout -checkend 0 >/dev/null 2>&1 || { schlecht "Zertifikat ist abgelaufen"; return; }
  openssl x509 -in "$1" -noout -checkend $((30*86400)) >/dev/null 2>&1 || warn "Zertifikat laeuft in weniger als 30 Tagen ab"
}

# ---------------------------------------------------------------- GPG
if gruppe "GPG (Pruefsummen, Linux, Amiga)" "GPG_PRIVATE_KEY"; then
  export GNUPGHOME="$T/gnupg"; mkdir -m 700 "$GNUPGHOME"
  if secret GPG_PRIVATE_KEY | gpg --batch --import 2>/dev/null; then
    gpg --batch --list-secret-keys --with-colons | awk -F: '/^uid/ {print "    " $10} /^sec/ && $7 {print "    gueltig bis: " strftime("%Y-%m-%d", $7)}'
    echo probe > "$T/p"
    if gpg --batch --yes --pinentry-mode loopback --passphrase "$(secret GPG_PASSPHRASE)" --armor --detach-sign "$T/p" 2>/dev/null; then ok "Probesignatur mit Passphrase erfolgreich"
    else schlecht "Signieren schlaegt fehl (GPG_PASSPHRASE falsch?)"; fi
  else schlecht "GPG_PRIVATE_KEY laesst sich nicht importieren"; fi
  unset GNUPGHOME; abschluss "GPG"
fi

# ---------------------------------------------------------------- Android
if gruppe "Android" "ANDROID_KEYSTORE_BASE64 ANDROID_KEYSTORE_PASSWORD ANDROID_KEY_ALIAS"; then
  if ! command -v keytool >/dev/null; then warn "keytool fehlt – Android uebersprungen"; merke Android "? keytool fehlt"; else
    secret ANDROID_KEYSTORE_BASE64 | base64 -d > "$T/a.jks" 2>/dev/null || schlecht "ANDROID_KEYSTORE_BASE64 ist kein gueltiges Base64"
    sp=$(secret ANDROID_KEYSTORE_PASSWORD); al=$(secret ANDROID_KEY_ALIAS); kp=$(secret ANDROID_KEY_PASSWORD); kp=${kp:-$sp}
    if keytool -list -keystore "$T/a.jks" -storepass "$sp" -alias "$al" >/dev/null 2>&1; then
      ok "Keystore oeffnet, Alias '$al' vorhanden"
      keytool -list -v -keystore "$T/a.jks" -storepass "$sp" -alias "$al" 2>/dev/null | grep -E 'SHA256:|(Gültig|Valid).*(bis|until)' | head -2 | sed 's/^\s*/    /'
      if keytool -list -keystore "$T/a.jks" -storepass "$sp" 2>/dev/null | grep -qi 'type: PKCS12'; then
        # PKCS12 kennt nur ein Passwort; apksigner verlangt dann Schluessel-Passwort = Keystore-Passwort
        [ "$kp" = "$sp" ] && ok "Schluessel-Passwort stimmt (PKCS12)" || schlecht "PKCS12-Keystore: ANDROID_KEY_PASSWORD muss gleich ANDROID_KEYSTORE_PASSWORD sein (oder leer)"
      else
        keytool -certreq -keystore "$T/a.jks" -storepass "$sp" -alias "$al" -keypass "$kp" -file "$T/a.csr" >/dev/null 2>&1 \
          && ok "Schluessel-Passwort stimmt" || schlecht "ANDROID_KEY_PASSWORD stimmt nicht"
      fi
    else schlecht "Keystore oeffnet nicht oder Alias '$al' fehlt (Passwort/Alias pruefen)"; fi
    abschluss "Android"
  fi
fi

# ---------------------------------------------------------------- Windows
WIN=0
if gruppe "Windows – PFX-Zertifikat" "WINDOWS_PFX_BASE64 WINDOWS_PFX_PASSWORD"; then
  WIN=1
  if p12_oeffnen WINDOWS_PFX_BASE64 WINDOWS_PFX_PASSWORD "$T/w.pem"; then
    zert_zeigen "$T/w.pem"
    openssl x509 -in "$T/w.pem" -noout -ext extendedKeyUsage 2>/dev/null | grep -q "Code Signing" && ok "Code-Signing-Freigabe vorhanden" || schlecht "Zertifikat ohne Code-Signing-Freigabe (EKU)"
    [ "$(openssl x509 -in "$T/w.pem" -noout -subject_hash)" = "$(openssl x509 -in "$T/w.pem" -noout -issuer_hash)" ] && warn "Selbstsigniert – nur fuer Tests geeignet"
  fi
  abschluss "Windows (PFX)"
fi
if gruppe "Windows – SSL.com eSigner" "$GRUPPE_WINDOWS_ESIGNER"; then
  WIN=1
  secret ESIGNER_TOTP_SECRET | base64 -d >/dev/null 2>&1 && ok "TOTP-Geheimnis ist gueltiges Base64" || schlecht "ESIGNER_TOTP_SECRET ist kein Base64"
  [[ "$(secret ESIGNER_CREDENTIAL_ID)" =~ ^[0-9a-fA-F-]{36}$ ]] && ok "Credential-ID hat UUID-Format" || warn "Credential-ID sieht nicht wie eine UUID aus"
  info "Anmeldung selbst wird erst beim Signieren geprueft."
  abschluss "Windows (eSigner)"
fi
if gruppe "Windows – Azure Artifact Signing" "$GRUPPE_WINDOWS_AZURE"; then
  WIN=1
  if command -v curl >/dev/null; then
    tok=$(curl -s -X POST "https://login.microsoftonline.com/$(secret AZURE_TENANT_ID)/oauth2/v2.0/token" \
      --data-urlencode "client_id=$(secret AZURE_CLIENT_ID)" --data-urlencode "client_secret=$(secret AZURE_CLIENT_SECRET)" \
      --data-urlencode "scope=https://codesigning.azure.net/.default" --data-urlencode "grant_type=client_credentials")
    case "$tok" in *access_token*) ok "Azure-Anmeldung erfolgreich (Token erhalten)" ;; *) schlecht "Azure-Anmeldung fehlgeschlagen: $(printf '%s' "$tok" | grep -o '"error_description":"[^"]*' | cut -c22-120)" ;; esac
  fi
  abschluss "Windows (Azure)"
fi
[ $WIN = 0 ] && info "${C_DIM}Hinweis: Fuer Windows genuegt EINER der drei Wege.${C_0}"

# ---------------------------------------------------------------- macOS
if gruppe "macOS – Developer ID" "APPLE_CERT_P12_BASE64 APPLE_CERT_PASSWORD"; then
  if p12_oeffnen APPLE_CERT_P12_BASE64 APPLE_CERT_PASSWORD "$T/m.pem"; then
    zert_zeigen "$T/m.pem"
    openssl x509 -in "$T/m.pem" -noout -subject | grep -q "Developer ID Application" && ok "Typ: Developer ID Application" || schlecht "Kein 'Developer ID Application'-Zertifikat (fuer Verteilung ausserhalb des App Store noetig)"
  fi
  abschluss "macOS (Zertifikat)"
fi
if gruppe "macOS – Notarisierung (API-Schluessel)" "APPLE_API_ISSUER APPLE_API_KEY_ID APPLE_API_PRIVATE_KEY"; then
  secret APPLE_API_PRIVATE_KEY > "$T/k.p8"
  openssl pkey -in "$T/k.p8" -noout 2>/dev/null && ok "API-Schluessel (.p8) ist gueltig" || schlecht "APPLE_API_PRIVATE_KEY ist kein gueltiger Schluessel"
  [[ "$(secret APPLE_API_ISSUER)" =~ ^[0-9a-f-]{36}$ ]] && ok "Issuer-ID hat UUID-Format" || schlecht "APPLE_API_ISSUER ist keine UUID"
  [[ "$(secret APPLE_API_KEY_ID)" =~ ^[A-Z0-9]{10}$ ]] && ok "Key-ID hat das richtige Format" || warn "APPLE_API_KEY_ID hat nicht das uebliche 10-Zeichen-Format"
  abschluss "macOS (Notarisierung)"
fi

# ---------------------------------------------------------------- iOS
if gruppe "iOS – Distribution" "$GRUPPE_IOS"; then
  if p12_oeffnen IOS_CERT_P12_BASE64 IOS_CERT_PASSWORD "$T/i.pem"; then
    zert_zeigen "$T/i.pem"
    secret IOS_PROVISION_PROFILE_BASE64 | base64 -d > "$T/p.mobileprovision" 2>/dev/null
    if openssl smime -inform der -verify -noverify -in "$T/p.mobileprovision" -out "$T/p.plist" 2>/dev/null; then
      python3 -I - "$T/p.plist" "$VO_APPLE_BUNDLE_ID" "$T/i.pem" <<'PY' || schlecht "Provisioning-Profil passt nicht"
import plistlib, sys, datetime, subprocess
p = plistlib.load(open(sys.argv[1], 'rb')); appid = p.get('Entitlements', {}).get('application-identifier', '')
exp = p['ExpirationDate']; print(f"    Profil: {p.get('Name')}, App-ID {appid}, gueltig bis {exp:%Y-%m-%d}")
der = subprocess.run(['openssl', 'x509', '-in', sys.argv[3], '-outform', 'der'], capture_output=True).stdout
bad = []
if appid.split('.', 1)[-1] not in (sys.argv[2], '*'): bad.append('App-ID passt nicht zur Bundle-ID ' + sys.argv[2])
if exp < datetime.datetime.now(exp.tzinfo): bad.append('Profil abgelaufen')
if der not in p.get('DeveloperCertificates', []): bad.append('Zertifikat ist nicht im Profil enthalten')
for b in bad: print('  ✘ ' + b, file=sys.stderr)
sys.exit(1 if bad else 0)
PY
      [ "$GRUPPE_OK" = 1 ] && ok "Profil passt zu Zertifikat und Bundle-ID"
    else schlecht "IOS_PROVISION_PROFILE_BASE64 ist kein lesbares Provisioning-Profil"; fi
  fi
  abschluss "iOS"
fi

titel "Zusammenfassung"
for z in "${ZUSAMMENFASSUNG[@]}"; do printf '  %-40s %s\n' "${z%%|*}" "${z#*|}"; done
if [ "${VO_AUS_UMGEBUNG:-0}" = 1 ] && [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  { echo "### Signier-Secrets"; echo; echo '| Bereich | Status |'; echo '|---|---|'
    for z in "${ZUSAMMENFASSUNG[@]}"; do echo "| ${z%%|*} | ${z#*|} |"; done; } >> "$GITHUB_STEP_SUMMARY"
fi
exit $FEHLER
