#!/usr/bin/env python3
"""Erzeugt das komplette Logo-Set aus logo.svg und logo-klein.svg.

Ausgabe:
  branding/out/            Logos, Banner, Social-Preview, Favicons
  app/...                  App-Icons für Windows, macOS, Linux, Android, iOS
  docs/assets/             Logo, Favicon und Banner für die Doku-Website
Benötigt: Chrome/Chromium (headless) und Pillow.
"""
import json, os, re, shutil, subprocess, tempfile
from pathlib import Path
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
APP = ROOT / 'app'
FONTS = APP / 'assets/fonts'
OUT = HERE / 'out'
OUT.mkdir(exist_ok=True)

SLOGAN = 'Der Dateimanager für alle Systeme'
CHIPS = ['Tabs und zwei Fenster', 'Netzwerk und Cloud', 'QuickButtons']
CHROME = next(filter(None, map(shutil.which, ('google-chrome', 'chromium', 'chromium-browser'))))

logo_svg = (HERE / 'logo.svg').read_text()
inner = re.search(r'<svg[^>]*>(.*)</svg>', logo_svg, re.S).group(1)
defs = re.search(r'<defs>.*?</defs>', inner, re.S).group(0)
# Das Motiv (Mond, Ordner, Stern) folgt auf den Neonrand
motif = inner.rsplit('</g>', 1)[1]
glow = ('<ellipse cx="190" cy="180" rx="260" ry="230" fill="url(#schein)"/>'
        '<ellipse cx="400" cy="450" rx="190" ry="140" fill="url(#rosa)"/>')
ground = f'<rect width="512" height="512" fill="url(#tief)"/>{glow}'


def scaled(body, scale):
    off = 256 * (1 - scale)
    return f'<g transform="translate({off:g} {off:g}) scale({scale})">{body}</g>'


def write(name, body):
    (OUT / name).write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">{body}</svg>\n')
    return OUT / name


def shoot(html, w, h, out):
    with tempfile.TemporaryDirectory() as tmp:
        page = Path(tmp) / 'p.html'
        page.write_text(html)
        subprocess.run([CHROME, '--headless=new', '--no-sandbox', '--disable-gpu', '--hide-scrollbars',
                        f'--user-data-dir={tmp}/profil', '--default-background-color=00000000',
                        f'--window-size={w},{h}', f'--screenshot={out}', page.as_uri()],
                       check=True, capture_output=True)
    return Image.open(out)


def render(svg, out):
    html = f'<body style="margin:0"><img src="{Path(svg).as_uri()}" style="width:1024px;height:1024px;display:block">'
    return shoot(html, 1024, 1024, OUT / out).convert('RGBA')


def save(img, path, size, flatten=None):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    im = img.resize((size, size), Image.LANCZOS)
    if flatten:
        bg = Image.new('RGB', im.size, flatten)
        bg.paste(im, mask=im.split()[3])
        im = bg
    im.save(path)


def ico(path, sizes):
    """Bis 24 Pixel das vereinfachte Logo, darüber das volle."""
    imgs = [(small if s <= 24 else logo).resize((s, s), Image.LANCZOS) for s in sorted(sizes, reverse=True)]
    imgs[0].save(path, sizes=[(s, s) for s in sizes], append_images=imgs[1:])


def at(size):
    return small if size <= 24 else logo


shutil.copy(HERE / 'logo.svg', OUT / 'dateinacht.svg')
shutil.copy(HERE / 'logo-klein.svg', OUT / 'dateinacht-klein.svg')
shutil.copy(HERE / 'logo-symbolic.svg', OUT / 'dateinacht-symbolic.svg')
logo = render(HERE / 'logo.svg', 'logo-1024.png')
small = render(HERE / 'logo-klein.svg', 'logo-klein-1024.png')
full = render(write('logo-full.svg', defs + ground + scaled(motif, 1.05)), 'logo-full-1024.png')
mac = render(write('logo-macos.svg', scaled(inner, 0.84)), 'logo-macos-1024.png')
fg = render(write('logo-foreground.svg', defs + scaled(motif, 0.66)), 'android-foreground-1024.png')
mono = render(write('android-monochrom.svg', scaled(
    '<path d="M250 78L150 126 96 222l20 110 60 51V198h42l-4-1-2-47z"/>'
    '<path d="M196 214h96l30 40h106v18H196zM196 296h232v86l-32 32H196z"/>', 0.66)), 'android-monochrom-1024.png')
bg = render(write('android-background.svg', defs + ground), 'android-background-1024.png')
for s in (512, 256, 128, 64):
    save(logo, OUT / f'logo-{s}.png', s)


# Banner: Porträt von Tafkardarso, Logo und Schriftzug
def banner(name, w, h, face, word):
    fonts = ''.join(f'@font-face{{font-family:{f};font-weight:{g};src:url({(FONTS / p).as_uri()})}}' for f, g, p in (
        ('Exo', 800, 'Exo2-800-italic.ttf'), ('Exo', 700, 'Exo2-700-italic.ttf'), ('Plex', 600, 'IBMPlexSans-600.ttf')))
    chips = ''.join(f'<span class="chip"><b>{c}</b></span>' for c in CHIPS)
    html = f'''<!doctype html><meta charset="utf-8"><style>{fonts}
*{{box-sizing:border-box;margin:0}}
body{{width:{w}px;height:{h}px;display:flex;overflow:hidden;color:#c9d6f5;
 background:radial-gradient(55% 90% at 100% 110%,#7a249c 0,transparent 70%),radial-gradient(60% 110% at 20% 0,#123a8c 0,transparent 70%),#04051a}}
.face{{width:{face}px;height:{h}px;object-fit:cover;object-position:50% 0;-webkit-mask:linear-gradient(90deg,#000 80%,transparent)}}
main{{align-self:center;padding-left:{w // 50}px}}
.logo{{width:{word * 1.45:.0f}px;display:block;margin-bottom:{word * .2:.0f}px}}
.word{{font:800 {word}px/1 Exo;letter-spacing:-1px;white-space:nowrap}}
.word i{{font-style:normal;padding-right:.08em;margin-right:-.08em;color:transparent;-webkit-background-clip:text;background-image:linear-gradient(#fff,#f1f8ff 50%,#8fcdfb)}}
.word i+i{{background-image:linear-gradient(90deg,#46d4ff,#5b7bff 55%,#d64bff)}}
p{{font:600 {word * .27:.0f}px Plex;margin:{word * .14:.0f}px 0 {word * .26:.0f}px}}
.chip{{display:inline-block;margin-right:{word * .1:.0f}px;padding:1.5px;background:linear-gradient(90deg,#46d4ff,#d64bff);clip-path:polygon(12px 0,calc(100% - 12px) 0,100% 50%,calc(100% - 12px) 100%,12px 100%,0 50%)}}
.chip b{{display:block;padding:.4em 1.3em;font:700 {word * .19:.0f}px Exo;color:#fff;background:#0a1030;clip-path:inherit}}
</style><img class="face" src="{(HERE / 'tafkardarso.webp').as_uri()}">
<main><img class="logo" src="{(HERE / 'logo.svg').as_uri()}"><div class="word"><i>DATEI</i><i>NACHT</i></div><p>{SLOGAN}</p>{chips}</main>'''
    shoot(html, w, h, OUT / name).convert('RGB').save(OUT / name)


banner('banner.png', 1600, 500, 500, 104)
banner('social-preview-1280x640.png', 1280, 640, 560, 96)

# Favicons
ico(OUT / 'favicon.ico', [16, 32, 48, 64])
for s in (16, 32, 192, 512):
    save(at(s), OUT / f'favicon-{s}.png', s)
save(full, OUT / 'favicon-180.png', 180)

# Windows
win = APP / 'windows/runner/resources/app_icon.ico'
ico(win, [16, 20, 24, 32, 40, 48, 64, 96, 128, 256])
shutil.copy(win, OUT / 'dateinacht.ico')

# macOS (.icns und AppIcon-Set)
mac.save(OUT / 'dateinacht.icns')
setdir = APP / 'macos/Runner/Assets.xcassets/AppIcon.appiconset'
for img in json.loads((setdir / 'Contents.json').read_text())['images']:
    if 'filename' in img:
        save(mac, setdir / img['filename'], int(float(img['size'].split('x')[0]) * int(img['scale'][0])))

# iOS: randlos, ohne Alpha (iOS rundet selbst ab)
setdir = APP / 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
for img in json.loads((setdir / 'Contents.json').read_text())['images']:
    if 'filename' in img:
        size = int(float(img['size'].split('x')[0]) * float(img['scale'].replace('x', '')))
        save(full, setdir / img['filename'], size, flatten=(7, 10, 36))

# Android: klassisch + adaptiv (Vordergrund, Hintergrund, Monochrom)
res = APP / 'android/app/src/main/res'
for d, s in {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}.items():
    a = s * 108 // 48
    save(logo, res / f'mipmap-{d}/ic_launcher.png', s)
    save(fg, res / f'mipmap-{d}/ic_launcher_foreground.png', a)
    save(bg, res / f'mipmap-{d}/ic_launcher_background.png', a)
    white = Image.new('RGBA', mono.size, (255, 255, 255, 0))
    white.putalpha(mono.split()[3])
    save(white, res / f'mipmap-{d}/ic_launcher_monochrome.png', a)

# Linux (hicolor) und App-Assets
for base, name, sym in ((ROOT / 'packaging/linux/icons/hicolor', '{s}x{s}/apps/dateinacht.png', True),
                        (APP / 'assets/icon/hicolor', '{s}.png', False)):
    for s in (16, 22, 24, 32, 48, 64, 128, 256, 512) if sym else (48, 128, 256, 512):
        save(at(s), base / name.format(s=s), s)
    svg, symbolic = ('scalable/apps/dateinacht.svg', 'symbolic/apps/dateinacht-symbolic.svg') if sym else ('scalable.svg', 'symbolic.svg')
    for src, dst in ((HERE / 'logo.svg', svg), (HERE / 'logo-symbolic.svg', symbolic)):
        (base / dst).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy(src, base / dst)
save(logo, APP / 'assets/icon/icon.png', 1024)
save(logo, APP / 'assets/icon/icon_256.png', 256)

# Doku-Website
docs = ROOT / 'docs/assets'
for f in ('favicon.ico', 'favicon-32.png', 'favicon-180.png', 'banner.png', 'logo-256.png'):
    shutil.copy(OUT / f, docs)
shutil.copy(HERE / 'logo.svg', docs / 'logo.svg')
print('Logo-Set erzeugt in', OUT)
