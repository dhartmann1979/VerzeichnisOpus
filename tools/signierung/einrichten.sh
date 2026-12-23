#!/bin/bash
# Assistent: fuehrt Schritt fuer Schritt durch die komplette Signier-Einrichtung.
#   tools/signierung/einrichten.sh
# Jeder Menuepunkt ruft eines der Einzelskripte auf; alles laesst sich beliebig oft wiederholen.
source "$(dirname "$0")/lib.sh"
H="$HERE"
pause() { read -r -p "  [Enter] weiter " _ <"$TTY"; }
datei_frage() { local f; f=$(frage "$1"); echo "${f/#\~/$HOME}"; }

menue() {
  clear 2>/dev/null || true
  printf '%sVerzeichnisOpus – Signierung einrichten%s\n' "$C_H" "$C_0"
  printf '%sAblage: %s   Repository: %s%s\n\n' "$C_DIM" "$VO_SIGN_DIR" "$VO_REPO" "$C_0"
  cat <<TXT
   1  Werkzeuge pruefen/installieren
   2  GPG-Release-Schluessel erzeugen              (kostenlos, sofort)
   3  Android-Keystore erzeugen                    (kostenlos, sofort)
   4  Windows-Zertifikat einrichten                (Test / PFX / SSL.com eSigner / Azure)
   5  Apple macOS: Schluessel + CSR / Zertifikat / API-Schluessel
   6  Apple iOS:   Schluessel + CSR / Zertifikat / Provisioning-Profil
   7  Alles pruefen
   8  Status (lokal und GitHub)
   9  Secrets zu GitHub hochladen
  10  Verschluesselte Sicherung (lokal + Google Drive/OneDrive)
  11  Pruef-Workflow auf GitHub starten
   0  Ende
TXT
}

while true; do
  menue; wahl=$(frage "Auswahl")
  case "$wahl" in
    1) "$H/werkzeuge.sh" || true ;;
    2) "$H/gpg.sh" || true ;;
    3) "$H/android.sh" || true ;;
    4) echo "   a) Testzertifikat (selbstsigniert)   b) vorhandene .pfx   c) .crt + .key buendeln"
       echo "   d) SSL.com eSigner                    e) Azure Artifact Signing"
       case "$(frage "Weg")" in
         a) "$H/windows.sh" test || true ;;
         b) "$H/windows.sh" pfx "$(datei_frage 'Pfad zur .pfx')" || true ;;
         c) "$H/windows.sh" pem "$(datei_frage 'Zertifikat (.crt/.pem)')" "$(datei_frage 'Schluessel (.key)')" "$(datei_frage 'Zwischenzertifikate (leer = keine)')" || true ;;
         d) "$H/windows.sh" esigner || true ;;
         e) "$H/windows.sh" azure || true ;;
       esac ;;
    5) echo "   a) Schluessel + CSR erzeugen   b) .cer von Apple einlesen   c) API-Schluessel (.p8) fuer Notarisierung"
       case "$(frage "Schritt")" in
         a) "$H/apple.sh" csr macos || true ;;
         b) "$H/apple.sh" zertifikat macos "$(datei_frage 'Pfad zur .cer')" || true ;;
         c) "$H/apple.sh" api "$(datei_frage 'Pfad zur AuthKey_XXXX.p8')" || true ;;
       esac ;;
    6) echo "   a) Schluessel + CSR erzeugen   b) .cer von Apple einlesen   c) Provisioning-Profil einlesen"
       case "$(frage "Schritt")" in
         a) "$H/apple.sh" csr ios || true ;;
         b) "$H/apple.sh" zertifikat ios "$(datei_frage 'Pfad zur .cer')" || true ;;
         c) "$H/apple.sh" profil "$(datei_frage 'Pfad zur .mobileprovision')" || true ;;
       esac ;;
    7) "$H/pruefen.sh" || true ;;
    8) "$H/status.sh" || true ;;
    9) "$H/hochladen.sh" || true ;;
    10) echo "   a) Sicherung jetzt erstellen   b) Google Drive verbinden   c) OneDrive verbinden   d) Liste   e) Wiederherstellen"
        case "$(frage "Schritt")" in
          a) "$H/sicherung.sh" sichern || true ;;
          b) "$H/sicherung.sh" cloud-einrichten gdrive || true ;;
          c) "$H/sicherung.sh" cloud-einrichten onedrive || true ;;
          d) "$H/sicherung.sh" liste || true ;;
          e) "$H/sicherung.sh" wiederherstellen || true ;;
        esac ;;
    11) gh workflow run signierung-pruefen.yml --repo "$VO_REPO" && ok "Gestartet: https://github.com/$VO_REPO/actions/workflows/signierung-pruefen.yml" || true ;;
    0|q|"") exit 0 ;;
  esac
  pause
done
