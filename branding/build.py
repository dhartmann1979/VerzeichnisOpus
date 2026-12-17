#!/usr/bin/env python3
"""Erzeugt das komplette Logo-Set aus logo.svg / banner.svg.

Ausgabe:
  branding/out/            Logos, Banner, Social-Preview, Favicons
  app/...                  App-Icons für Windows, macOS, Linux, Android, iOS
  docs/assets/             Logo und Favicon für die Doku-Website
Benötigt: Chrome/Chromium (headless) und Pillow.
"""
import json, os, re, shutil, subprocess, tempfile
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
APP = os.path.join(ROOT, 'app')
OUT = os.path.join(HERE, 'out')
os.makedirs(OUT, exist_ok=True)

logo_svg = open(os.path.join(HERE, 'logo.svg')).read()
inner = re.search(r'<svg[^>]*>(.*)</svg>', logo_svg, re.S).group(1)


def variant(name, body_transform=None, full_bleed=False, scale=1.0, no_bg=False):
    body = inner
    if full_bleed:
        body = body.replace('<rect x="16" y="16" width="480" height="480" rx="112" fill="url(#bg)"/>',
                            '<rect width="512" height="512" fill="url(#bg)"/>')
        body = body.replace('<rect x="16" y="16" width="480" height="480" rx="112" fill="url(#shine)"/>',
                            '<rect width="512" height="512" fill="url(#shine)"/>')
    if no_bg:
        body = re.sub(r'<rect x="16" y="16" width="480" height="480" rx="112" fill="url\(#(bg|shine)\)"/>', '', body)
    if scale != 1.0:
        off = 256 * (1 - scale)
        body = re.sub(r'(</defs>)(.*)', lambda m: m.group(1) + f'<g transform="translate({off} {off}) scale({scale})">' + m.group(2) + '</g>', body, flags=re.S)
    path = os.path.join(OUT, name)
    open(path, 'w').write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">{body}</svg>')
    return path


def render(svg, w, h, out):
    subprocess.run([os.path.join(HERE, 'render.sh'), svg, str(w), str(h), out], check=True)
    return Image.open(out).convert('RGBA')


def save(img, path, size, flatten=None):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im = img.resize((size, size), Image.LANCZOS)
    if flatten:
        bg = Image.new('RGB', im.size, flatten); bg.paste(im, mask=im.split()[3]); im = bg
    im.save(path)


shutil.copy(os.path.join(HERE, 'logo.svg'), os.path.join(OUT, 'verzeichnisopus.svg'))
shutil.copy(os.path.join(HERE, 'logo-symbolic.svg'), os.path.join(OUT, 'verzeichnisopus-symbolic.svg'))
logo = render(os.path.join(HERE, 'logo.svg'), 1024, 1024, os.path.join(OUT, 'logo-1024.png'))
full = render(variant('logo-full.svg', full_bleed=True), 1024, 1024, os.path.join(OUT, 'logo-full-1024.png'))
mac = render(variant('logo-macos.svg', scale=0.82), 1024, 1024, os.path.join(OUT, 'logo-macos-1024.png'))
fg = render(variant('logo-foreground.svg', no_bg=True, scale=0.62), 1024, 1024, os.path.join(OUT, 'android-foreground-1024.png'))
bgsvg = os.path.join(OUT, 'android-background.svg')
open(bgsvg, 'w').write('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">' +
                       re.search(r'<defs>.*?</defs>', inner, re.S).group(0) +
                       '<rect width="512" height="512" fill="url(#bg)"/><rect width="512" height="512" fill="url(#shine)"/></svg>')
bg = render(bgsvg, 1024, 1024, os.path.join(OUT, 'android-background-1024.png'))
for s in (512, 256, 128, 64):
    save(logo, os.path.join(OUT, f'logo-{s}.png'), s)

# Banner mit eingebettetem Logo
banner = open(os.path.join(HERE, 'banner.svg')).read()
banner = banner.replace('<image href="logo.svg" x="110" y="160" width="320" height="320"/>',
                        f'<svg x="110" y="160" width="320" height="320" viewBox="0 0 512 512">{inner}</svg>')
open(os.path.join(OUT, 'banner.svg'), 'w').write(banner)
render(os.path.join(OUT, 'banner.svg'), 1280, 640, os.path.join(OUT, 'banner-1280x640.png'))
b = Image.open(os.path.join(OUT, 'banner-1280x640.png')).convert('RGB')
b.save(os.path.join(OUT, 'social-preview-1280x640.png'))
b.resize((640, 320), Image.LANCZOS).save(os.path.join(OUT, 'banner-640x320.png'))

# Favicons
logo.save(os.path.join(OUT, 'favicon.ico'), sizes=[(16, 16), (32, 32), (48, 48), (64, 64)])
for s in (16, 32, 180, 192, 512):
    save(logo, os.path.join(OUT, f'favicon-{s}.png'), s)

# Windows
logo.save(os.path.join(APP, 'windows/runner/resources/app_icon.ico'),
          sizes=[(16, 16), (20, 20), (24, 24), (32, 32), (40, 40), (48, 48), (64, 64), (96, 96), (128, 128), (256, 256)])
shutil.copy(os.path.join(APP, 'windows/runner/resources/app_icon.ico'), os.path.join(OUT, 'verzeichnisopus.ico'))

# macOS (.icns und AppIcon-Set)
mac.save(os.path.join(OUT, 'verzeichnisopus.icns'))
setdir = os.path.join(APP, 'macos/Runner/Assets.xcassets/AppIcon.appiconset')
for img in json.load(open(os.path.join(setdir, 'Contents.json')))['images']:
    if 'filename' in img:
        sz = int(float(img['size'].split('x')[0]) * int(img['scale'][0]))
        save(mac, os.path.join(setdir, img['filename']), sz)

# iOS: randlos, ohne Alpha (iOS rundet selbst ab)
setdir = os.path.join(APP, 'ios/Runner/Assets.xcassets/AppIcon.appiconset')
for img in json.load(open(os.path.join(setdir, 'Contents.json')))['images']:
    if 'filename' in img:
        sz = int(float(img['size'].split('x')[0]) * float(img['scale'].replace('x', '')))
        save(full, os.path.join(setdir, img['filename']), sz, flatten=(109, 74, 255))

# Android: klassisch + adaptiv (Vordergrund, Hintergrund, Monochrom)
res = os.path.join(APP, 'android/app/src/main/res')
for d, s in {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}.items():
    save(logo, f'{res}/mipmap-{d}/ic_launcher.png', s)
    a = s * 108 // 48
    save(fg, f'{res}/mipmap-{d}/ic_launcher_foreground.png', a)
    save(bg, f'{res}/mipmap-{d}/ic_launcher_background.png', a)
    mono = fg.copy(); px = mono.split()[3]; mono = Image.new('RGBA', mono.size, (255, 255, 255, 0)); mono.putalpha(px)
    save(mono, f'{res}/mipmap-{d}/ic_launcher_monochrome.png', a)
os.makedirs(f'{res}/mipmap-anydpi-v26', exist_ok=True)
open(f'{res}/mipmap-anydpi-v26/ic_launcher.xml', 'w').write('''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>
</adaptive-icon>
''')

# Linux (hicolor) und App-Assets
hic = os.path.join(ROOT, 'packaging/linux/icons/hicolor')
for s in (16, 22, 24, 32, 48, 64, 128, 256, 512):
    save(logo, f'{hic}/{s}x{s}/apps/verzeichnisopus.png', s)
os.makedirs(f'{hic}/scalable/apps', exist_ok=True)
shutil.copy(os.path.join(HERE, 'logo.svg'), f'{hic}/scalable/apps/verzeichnisopus.svg')
os.makedirs(f'{hic}/symbolic/apps', exist_ok=True)
shutil.copy(os.path.join(HERE, 'logo-symbolic.svg'), f'{hic}/symbolic/apps/verzeichnisopus-symbolic.svg')
save(logo, os.path.join(APP, 'assets/icon/icon.png'), 1024)
save(logo, os.path.join(APP, 'assets/icon/icon_256.png'), 256)

# Doku-Website
docs = os.path.join(ROOT, 'docs/assets')
os.makedirs(docs, exist_ok=True)
for f in ('favicon.ico', 'favicon-32.png', 'favicon-180.png', 'banner-1280x640.png', 'logo-256.png'):
    shutil.copy(os.path.join(OUT, f), docs)
shutil.copy(os.path.join(HERE, 'logo.svg'), os.path.join(docs, 'logo.svg'))
print('Logo-Set erzeugt in', OUT)
