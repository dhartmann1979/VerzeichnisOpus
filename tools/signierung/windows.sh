#!/bin/bash
# Windows-Authenticode vorbereiten. Drei Wege, je nach Zertifikat:
#   windows.sh test                      selbstsigniertes Testzertifikat (nur zum Ausprobieren der Pipeline)
#   windows.sh pfx <datei.pfx>           vorhandenes PKCS#12-Zertifikat uebernehmen
#   windows.sh pem <zert.crt> <schluessel.key> [kette.crt]   Zertifikat + Schluessel zu einer .pfx buendeln
#   windows.sh esigner                   SSL.com eSigner (Cloud-HSM, auch fuer Einzelpersonen in DE)
#   windows.sh azure                     Azure Artifact Signing (frueher Trusted Signing)
# Echte oeffentliche Zertifikate liegen seit 2023 auf Hardware/HSM – eine .pfx gibt es dann nicht mehr,
# deshalb die Cloud-Varianten (signiert unter Linux mit jsign).
source "$(dirname "$0")/lib.sh"
braucht openssl base64
ablage_anlegen

pfx_zeigen() { # datei passwort
  local info; info=$(openssl pkcs12 -in "$1" -passin "pass:$2" -nokeys -clcerts 2>/dev/null) || stirb "PFX laesst sich mit diesem Passwort nicht oeffnen."
  printf '%s\n' "$info" | openssl x509 -noout -subject -issuer -enddate | sed 's/^/    /'
  if printf '%s\n' "$info" | openssl x509 -noout -ext extendedKeyUsage 2>/dev/null | grep -q "Code Signing"; then ok "Zertifikat ist fuer Code Signing freigegeben"
  else warn "Zertifikat hat keine Code-Signing-Freigabe (EKU) – Windows wird die Signatur nicht anerkennen."; fi
  printf '%s\n' "$info" | openssl x509 -noout -checkend $((30*86400)) >/dev/null || warn "Zertifikat laeuft in weniger als 30 Tagen ab!"
}
pfx_uebernehmen() { # datei passwort
  pfx_zeigen "$1" "$2"
  [ "$1" = "$QUELLEN/windows-codesign.pfx" ] || cp "$1" "$QUELLEN/windows-codesign.pfx"
  secret_base64_aus_datei WINDOWS_PFX_BASE64 "$QUELLEN/windows-codesign.pfx"
  secret_setzen WINDOWS_PFX_PASSWORD "$2"
}

titel "Windows-Signierung"
case "${1:-}" in
  test)
    warn "Selbstsigniert: Windows zeigt trotzdem 'Unbekannter Herausgeber'. Nur um die Pipeline zu testen."
    pw=$(neues_passwort 32); t=$(mktemp -d)
    openssl req -x509 -newkey rsa:3072 -nodes -keyout "$t/k.pem" -out "$t/c.pem" -days 365 \
      -subj "/CN=VerzeichnisOpus Test/O=VerzeichnisOpus" \
      -addext "extendedKeyUsage=codeSigning" -addext "keyUsage=critical,digitalSignature" 2>/dev/null
    openssl pkcs12 -export -inkey "$t/k.pem" -in "$t/c.pem" -name "VerzeichnisOpus Test" \
      -out "$QUELLEN/windows-codesign.pfx" -passout "pass:$pw"
    rm -rf "$t"; pfx_uebernehmen "$QUELLEN/windows-codesign.pfx" "$pw" ;;
  pfx)
    f=$(datei_pfad "${2:?PFX-Datei angeben}"); pw=$(frage_geheim "Passwort der PFX")
    pfx_uebernehmen "$f" "$pw" ;;
  pem)
    c=$(datei_pfad "${2:?Zertifikat angeben}"); k=$(datei_pfad "${3:?Schluessel angeben}")
    kette=(); [ -n "${4:-}" ] && kette=(-certfile "$(datei_pfad "$4")")
    [ "$(openssl x509 -in "$c" -noout -pubkey | sha256sum)" = "$(openssl pkey -in "$k" -pubout | sha256sum)" ] || stirb "Zertifikat und Schluessel gehoeren nicht zusammen."
    pw=$(neues_passwort 32)
    openssl pkcs12 -export -inkey "$k" -in "$c" "${kette[@]}" -name "VerzeichnisOpus" -out "$QUELLEN/windows-codesign.pfx" -passout "pass:$pw"
    pfx_uebernehmen "$QUELLEN/windows-codesign.pfx" "$pw" ;;
  esigner)
    info "Daten aus dem SSL.com-Konto (eSigner): Benutzername, Passwort, Credential-ID der Bestellung"
    info "und das TOTP-Geheimnis (beim Einrichten von eSigner als Text/QR angezeigt, Base64-Zeichenkette)."
    secret_setzen ESIGNER_USERNAME "$(frage 'SSL.com-Benutzername')"
    secret_setzen ESIGNER_PASSWORD "$(frage_geheim 'SSL.com-Passwort')"
    secret_setzen ESIGNER_CREDENTIAL_ID "$(frage 'eSigner Credential-ID (UUID)')"
    secret_setzen ESIGNER_TOTP_SECRET "$(frage_geheim 'eSigner TOTP-Geheimnis')" ;;
  azure)
    info "Daten aus dem Azure-Portal: App-Registrierung (Tenant, Client-ID, Client-Secret) mit der Rolle"
    info "'Artifact Signing Certificate Profile Signer', dazu Endpunkt, Konto- und Profilname."
    secret_setzen AZURE_TENANT_ID "$(frage 'Tenant-ID')"
    secret_setzen AZURE_CLIENT_ID "$(frage 'Client-ID (App-Registrierung)')"
    secret_setzen AZURE_CLIENT_SECRET "$(frage_geheim 'Client-Secret')"
    secret_setzen AZURE_SIGNING_ENDPOINT "$(frage 'Endpunkt' 'weu.codesigning.azure.net')"
    secret_setzen AZURE_SIGNING_ACCOUNT "$(frage 'Name des Signing-Kontos')"
    secret_setzen AZURE_SIGNING_PROFILE "$(frage 'Name des Zertifikatprofils')" ;;
  *) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
