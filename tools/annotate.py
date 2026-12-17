#!/usr/bin/env python3
"""Versieht Screenshots mit nummerierten Markierungen für das Handbuch.

Aufruf: annotate.py <quellordner> <zielordner>
Die Markierungen stehen unten in MARKS: (Nummer, Rahmen x0,y0,x1,y1, Position der Nummer).
"""
import sys, os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
ACCENT = (255, 214, 0)

MARKS = {
    '01-hauptfenster': [
        (1, (6, 6, 174, 38), (190, 22)),
        (2, (1161, 6, 1354, 38), (1143, 22)),
        (3, (6, 49, 76, 76), (41, 100)),
        (4, (76, 49, 133, 76), (105, 100)),
        (5, (136, 49, 653, 76), (620, 100)),
        (6, (8, 79, 652, 96), (440, 100)),
        (7, (8, 98, 652, 705), (330, 520)),
        (8, (6, 708, 653, 727), (340, 690)),
        (9, (657, 74, 703, 412), (680, 440)),
        (10, (706, 49, 776, 76), (741, 100)),
        (11, (5, 736, 115, 759), (135, 747)),
        (12, (6, 761, 1354, 828), (1320, 747)),
        (13, (3, 833, 1357, 858), (1320, 845)),
    ],
    '03-editor': [
        (1, (1179, 8, 1352, 40), (1160, 24)),
        (2, (433, 49, 927, 86), (410, 68)),
        (3, (10, 121, 1350, 190), (1335, 106)),
        (4, (10, 195, 535, 226), (555, 211)),
        (5, (12, 282, 676, 320), (695, 270)),
        (6, (14, 327, 677, 428), (660, 345)),
        (7, (683, 327, 1346, 428), (1330, 345)),
        (8, (12, 437, 1346, 572), (110, 445)),
        (9, (1140, 246, 1346, 278), (1120, 262)),
        (10, (12, 580, 636, 613), (655, 597)),
    ],
    '05-einstellungen': [
        (1, (18, 110, 1262, 226), (1285, 168)),
        (2, (16, 240, 1340, 274), (380, 257)),
        (3, (16, 286, 1320, 366), (380, 326)),
        (4, (1110, 372, 1342, 406), (1090, 389)),
        (5, (16, 470, 1340, 680), (450, 486)),
        (6, (16, 750, 1340, 860), (450, 765)),
    ],
}


def draw_badge(d, n, cx, cy, font):
    r = 15
    d.ellipse([cx - r - 2, cy - r - 2, cx + r + 2, cy + r + 2], fill=(0, 0, 0))
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=ACCENT, outline=(255, 255, 255), width=2)
    t = str(n)
    w = d.textlength(t, font=font)
    d.text((cx - w / 2, cy - 11), t, fill=(0, 0, 0), font=font)


def annotate(src, dst, marks):
    im = Image.open(src).convert('RGBA')
    # Hintergrund leicht abdunkeln, markierte Bereiche bleiben hell
    shade = Image.new('RGBA', im.size, (0, 0, 0, 70))
    mask = Image.new('L', im.size, 255)
    md = ImageDraw.Draw(mask)
    for _, box, _ in marks:
        md.rectangle(box, fill=0)
    im = Image.composite(Image.alpha_composite(im, shade), im, mask)
    d = ImageDraw.Draw(im)
    font = ImageFont.truetype(FONT, 18)
    for n, box, (bx, by) in marks:
        d.rectangle([box[0] - 1, box[1] - 1, box[2] + 1, box[3] + 1], outline=(0, 0, 0), width=4)
        d.rectangle(box, outline=ACCENT, width=2)
    for n, box, (bx, by) in marks:
        draw_badge(d, n, bx, by, font)
    im.convert('RGB').save(dst, optimize=True)


def main():
    src, dst = sys.argv[1], sys.argv[2]
    os.makedirs(dst, exist_ok=True)
    for name, marks in MARKS.items():
        annotate(os.path.join(src, name + '.png'), os.path.join(dst, name + '-markiert.png'), marks)
    print('fertig')


if __name__ == '__main__':
    main()
