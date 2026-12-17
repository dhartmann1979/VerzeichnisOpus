#!/bin/bash
# Uebersicht: welche Secrets sind lokal vorbereitet, welche schon auf GitHub gesetzt?
source "$(dirname "$0")/lib.sh"
auf_github=""
if command -v gh >/dev/null && gh auth status >/dev/null 2>&1; then
  auf_github=$(gh secret list --repo "$VO_REPO" --json name,updatedAt -q '.[] | "\(.name) \(.updatedAt[:10])"' 2>/dev/null || true)
else warn "gh nicht angemeldet – GitHub-Spalte bleibt leer"; fi
zeile() { printf '  %-30s %-12s %s\n' "$1" "$2" "$3"; }
gruppe() {
  titel "$1"; zeile Secret lokal GitHub
  for s in $2; do
    l="–"; [ -s "$SECRETS/$s" ] && l="✔"
    g=$(awk -v n="$s" '$1==n {print "✔ " $2}' <<<"$auf_github"); g=${g:-–}
    zeile "$s" "$l" "$g"
  done
}
info "Ablage: $VO_SIGN_DIR   Repository: $VO_REPO"
gruppe "GPG" "$GRUPPE_GPG"
gruppe "Android" "$GRUPPE_ANDROID"
gruppe "Windows (einer der drei Wege genuegt)" "$GRUPPE_WINDOWS_PFX $GRUPPE_WINDOWS_ESIGNER $GRUPPE_WINDOWS_AZURE"
gruppe "macOS" "$GRUPPE_MACOS"
gruppe "iOS" "$GRUPPE_IOS"
