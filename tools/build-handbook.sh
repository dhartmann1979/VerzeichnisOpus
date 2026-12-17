#!/bin/bash
# Baut docs/Handbuch.pdf aus docs/Handbuch.md (pandoc + Chrome/Chromium headless).
set -euo pipefail
cd "$(dirname "$0")/../docs"
chrome=$(command -v google-chrome || command -v chromium || command -v chromium-browser)
tmp=$(mktemp -d)
pandoc Handbuch.md -s --metadata title="VerzeichnisOpus – Handbuch" \
  --css=handbuch.css --embed-resources --resource-path=. -o "$tmp/handbuch.html"
"$chrome" --headless=new --no-sandbox --disable-gpu --no-pdf-header-footer \
  --print-to-pdf="$PWD/Handbuch.pdf" "file://$tmp/handbuch.html" 2>/dev/null
rm -rf "$tmp"
ls -l Handbuch.pdf
