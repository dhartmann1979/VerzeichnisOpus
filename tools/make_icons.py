#!/usr/bin/env python3
"""Erzeugt alle Plattform-Icons aus app/assets/icon/icon.png (benötigt Pillow)."""
import glob, json, os
from PIL import Image

root = os.path.join(os.path.dirname(__file__), '..', 'app')
src = Image.open(os.path.join(root, 'assets/icon/icon.png')).convert('RGBA')

def save(path, size, flatten=False):
    im = src.resize((size, size), Image.LANCZOS)
    if flatten:
        bg = Image.new('RGB', im.size, (27, 6, 48)); bg.paste(im, mask=im.split()[3]); im = bg
    im.save(path)

# Android
for d, s in {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}.items():
    save(os.path.join(root, f'android/app/src/main/res/mipmap-{d}/ic_launcher.png'), s)

# iOS und macOS: Größen aus Contents.json lesen
for setdir in [root + '/ios/Runner/Assets.xcassets/AppIcon.appiconset', root + '/macos/Runner/Assets.xcassets/AppIcon.appiconset']:
    meta = json.load(open(os.path.join(setdir, 'Contents.json')))
    for img in meta['images']:
        if 'filename' not in img: continue
        base = float(img['size'].split('x')[0]); scale = int(img['scale'].replace('x', ''))
        save(os.path.join(setdir, img['filename']), int(base * scale), flatten='ios' in setdir)

# Windows
src.save(os.path.join(root, 'windows/runner/resources/app_icon.ico'), sizes=[(16,16),(24,24),(32,32),(48,48),(64,64),(128,128),(256,256)])
# Linux / Doku
save(os.path.join(root, 'assets/icon/icon_256.png'), 256)
print('Icons erzeugt.')
