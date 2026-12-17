#!/bin/bash
# Rendert die SVG-Vorlagen mit Chrome headless zu PNG (transparenter Hintergrund).
#   branding/render.sh <svg> <breite> <hoehe> <ausgabe.png>
set -euo pipefail
svg=$(realpath "$1"); w=$2; h=$3; out=$(realpath -m "$4")
chrome=$(command -v google-chrome || command -v chromium)
tmp=$(mktemp -d)
cat > "$tmp/p.html" <<HTML
<html><body style="margin:0;background:transparent"><img src="file://$svg" style="width:${w}px;height:${h}px;display:block"></body></html>
HTML
"$chrome" --headless=new --no-sandbox --disable-gpu --hide-scrollbars --default-background-color=00000000 \
  --window-size=$w,$h --screenshot="$out" "file://$tmp/p.html" >/dev/null 2>&1
rm -rf "$tmp"
