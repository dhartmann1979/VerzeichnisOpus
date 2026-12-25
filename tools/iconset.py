#!/usr/bin/env python3
"""Macht aus dem Icon-Set der App SVG-Dateien und eine Übersicht.

Die Zeichnungen stehen in app/lib/ui/icon_set.dart, hier wird nur gelesen.
Ausgabe: branding/iconset/*.svg und branding/iconset/iconset.png
"""
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'branding/iconset'
FONT = ROOT / 'app/assets/fonts/Exo2-700-italic.ttf'
NEON = ('<defs><linearGradient id="n" gradientUnits="userSpaceOnUse" x1="2" y1="3" x2="22" y2="21"><stop stop-color="#4fd6ff"/>'
        '<stop offset=".55" stop-color="#5b7cff"/><stop offset="1" stop-color="#d04bff"/></linearGradient></defs>')
COLS = 8


def drawing(lines, area, defs='', color='currentColor'):
    fill = f'<path d="{area}" fill="{color}" fill-opacity=".3"/>' if area else ''
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24" fill="none">{defs}{fill}'
            f'<path d="{lines}" stroke="{color}" stroke-width="1.8" stroke-miterlimit="10"/></svg>')


def main():
    text = (ROOT / 'app/lib/ui/icon_set.dart').read_text()
    icons = re.findall(r"'([\w-]+)': \(\s*'([^']*)',\s*'([^']*)',\s*'([^']*)',?\s*\)", text)
    OUT.mkdir(parents=True, exist_ok=True)
    for old in OUT.glob('*.svg'):
        old.unlink()
    for name, lines, area, _ in icons:
        (OUT / f'{name}.svg').write_text(drawing(lines, area) + '\n')
    tiles = ''.join(f"<div>{drawing(l, a, NEON, 'url(#n)')}<span>{label}</span></div>" for _, l, a, label in icons)
    rows = -(-len(icons) // COLS)
    height = 72 + rows * 122 + (rows - 1) * 14
    page = f'''<!doctype html><meta charset="utf-8"><style>
@font-face{{font-family:Exo;src:url("{FONT.as_uri()}")}}
body{{margin:0;width:1280px;height:{height}px;font:14px Exo;color:#c9d6f5;background:radial-gradient(700px 500px at 90% 110%,#7a249c 0,transparent 70%),radial-gradient(700px 500px at 0 0,#123a8c 0,transparent 70%),#04051a}}
main{{display:grid;grid-template-columns:repeat({COLS},1fr);gap:14px;padding:36px}}
div{{box-sizing:border-box;height:122px;display:grid;justify-items:center;align-content:center;gap:12px;background:#0a1030cc;border:1px solid #38c6ff40;clip-path:polygon(14px 0,100% 0,100% calc(100% - 14px),calc(100% - 14px) 100%,0 100%,0 14px)}}
svg{{width:50px;height:50px}}
</style><main>{tiles}</main>'''
    chrome = next(filter(None, map(shutil.which, ('google-chrome', 'chromium', 'chromium-browser'))))
    with tempfile.TemporaryDirectory() as tmp:
        src = Path(tmp) / 'seite.html'
        src.write_text(page)
        subprocess.run([chrome, '--headless=new', '--no-sandbox', '--hide-scrollbars', f'--user-data-dir={tmp}/profil',
                        '--force-device-scale-factor=2', f'--window-size=1280,{height}', f'--screenshot={OUT}/iconset.png', src.as_uri()],
                       check=True, capture_output=True)
    print(f'{len(icons)} Symbole in {OUT.relative_to(ROOT)}')


if __name__ == '__main__':
    main()
