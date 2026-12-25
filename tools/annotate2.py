#!/usr/bin/env python3
"""Markierte Screenshots für das Handbuch (modernes Layout).

Aufruf: annotate2.py <quellordner> <zielordner>
Jede Markierung: (Nummer, Rahmen x0,y0,x1,y1, Position der Nummer).
Liegt die Nummer außerhalb des Bildes, wird ein Rand angefügt und eine
Hinweislinie zum Rahmen gezogen.
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
ACCENT = (255, 196, 0)
PAD = 56

MARKS = {
    '01-explorer': [
        (1, (4, 4, 232, 44), (118, -28)),
        (2, (243, 6, 342, 42), (293, -28)),
        (3, (358, 4, 1122, 43), (740, -28)),
        (4, (1138, 6, 1172, 42), (1155, -28)),
        (5, (1176, 6, 1240, 42), (1208, -28)),
        (6, (1244, 6, 1278, 42), (1261, -28)),
        (7, (1280, 6, 1314, 42), (1297, -28)),
        (8, (5, 49, 1355, 88), (1388, 68)),
        (9, (4, 94, 232, 420), (-28, 250)),
        (10, (4, 432, 232, 602), (-28, 517)),
        (11, (4, 611, 232, 706), (-28, 658)),
        (12, (4, 716, 232, 776), (-28, 746)),
        (13, (4, 786, 232, 829), (-28, 807)),
        (14, (238, 92, 1356, 128), (1388, 110)),
        (15, (238, 130, 1356, 162), (1388, 146)),
        (16, (238, 270, 1355, 405), (1388, 337)),
        (17, (4, 832, 560, 858), (280, 888)),
        (18, (1205, 832, 1356, 858), (1280, 888)),
    ],
    '03-geteilt': [
        (1, (1244, 6, 1278, 42), (1261, -28)),
        (2, (238, 92, 795, 128), (420, -28)),
        (3, (238, 130, 795, 164), (640, -28)),
        (4, (798, 92, 1356, 164), (1388, 128)),
        (5, (798, 166, 1356, 828), (1388, 500)),
        (6, (238, 166, 795, 828), (516, 888)),
    ],
    '04-netzwerk': [
        (1, (966, 147, 1167, 184), (1066, -28)),
        (2, (1170, 147, 1343, 184), (1256, -28)),
        (3, (252, 197, 1343, 263), (1388, 230)),
        (4, (252, 288, 556, 398), (556, 288)),
        (5, (585, 288, 889, 410), (889, 288)),
        (6, (920, 288, 1224, 398), (1224, 288)),
        (7, (252, 438, 889, 549), (889, 438)),
        (8, (4, 634, 232, 670), (-28, 652)),
    ],
    '06-freigabe-fotos': [
        (1, (358, 4, 1122, 43), (740, -28)),
        (2, (238, 92, 442, 128), (340, -28)),
        (3, (4, 674, 232, 710), (-28, 692)),
        (4, (240, 132, 1356, 460), (1388, 296)),
    ],
    '17-einstellungen': [
        (1, (880, 90, 1350, 124), (1388, 107)),
        (2, (710, 128, 1350, 162), (1388, 145)),
        (3, (1015, 166, 1350, 202), (1388, 184)),
        (4, (10, 208, 1350, 510), (1388, 358)),
        (5, (10, 536, 1350, 652), (1388, 594)),
        (6, (10, 664, 1350, 778), (1388, 721)),
        (7, (10, 804, 1350, 884), (1388, 844)),
        (8, (10, 892, 1350, 1036), (1388, 964)),
    ],
    '27-update-dialog': [
        (1, (450, 340, 910, 520), (680, -28)),
        (2, (683, 460, 822, 500), (1388, 480)),
    ],
    '28-update-einstellungen': [
        (1, (1284, 702, 1345, 742), (1388, 722)),
        (2, (14, 748, 600, 782), (-28, 766)),
        (3, (1134, 748, 1346, 784), (1388, 766)),
    ],
    '22-zuletzt-verwendet': [
        (1, (6, 96, 226, 132), (-28, 114)),
        (2, (240, 166, 1356, 440), (1388, 300)),
    ],
    '23-vorschaubilder': [
        (1, (667, 140, 792, 278), (730, -28)),
        (2, (1092, 140, 1208, 278), (1150, -28)),
    ],
    '24-neues-dokument': [
        (1, (568, 455, 900, 590), (1388, 522)),
    ],
    '25-standard-frage': [
        (1, (450, 333, 910, 527), (680, -28)),
        (2, (683, 466, 822, 508), (1388, 487)),
    ],
    '26-einstellungen-standard': [
        (1, (1136, 571, 1342, 605), (1388, 588)),
        (2, (1136, 609, 1342, 643), (1388, 626)),
    ],
    '20-online-konten': [
        (1, (358, 4, 1122, 43), (740, -28)),
        (2, (240, 166, 1356, 372), (1388, 268)),
        (3, (6, 600, 226, 690), (-28, 645)),
        (4, (6, 756, 226, 796), (-28, 776)),
        (5, (6, 864, 226, 908), (-28, 886)),
        (6, (6, 911, 226, 952), (-28, 932)),
    ],
    '19-mobil': [
        (1, (4, 5, 50, 52), (-28, 28)),
        (2, (52, 8, 332, 52), (190, -28)),
        (3, (334, 8, 374, 52), (354, -28)),
        (4, (376, 8, 418, 52), (440, -28)),
        (5, (0, 56, 420, 96), (448, 76)),
        (6, (0, 98, 420, 800), (448, 450)),
        (7, (0, 802, 420, 860), (210, 888)),
    ],
}


def badge(d, n, cx, cy, font):
    r = 15
    d.ellipse([cx - r - 2, cy - r - 2, cx + r + 2, cy + r + 2], fill=(0, 0, 0))
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=ACCENT, outline=(255, 255, 255), width=2)
    t = str(n)
    w = d.textlength(t, font=font)
    d.text((cx - w / 2, cy - 11), t, fill=(0, 0, 0), font=font)


def nearest(box, x, y):
    return (min(max(x, box[0]), box[2]), min(max(y, box[1]), box[3]))


def annotate(src, dst, marks):
    shot = Image.open(src).convert('RGBA')
    w, h = shot.size
    outside = any(not (0 <= bx < w and 0 <= by < h) for _, _, (bx, by) in marks)
    pad = PAD if outside else 0
    im = Image.new('RGBA', (w + 2 * pad, h + 2 * pad), (236, 238, 242, 255))
    # Schatten unter dem Fenster
    if pad:
        sh = Image.new('RGBA', im.size, (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle([pad - 2, pad + 2, pad + w + 2, pad + h + 6], 10, fill=(0, 0, 0, 60))
        im = Image.alpha_composite(im, sh)
    im.alpha_composite(shot, (pad, pad))
    d = ImageDraw.Draw(im)
    font = ImageFont.truetype(FONT, 18)
    off = lambda b: (b[0] + pad, b[1] + pad, b[2] + pad, b[3] + pad)
    for n, box, (bx, by) in marks:
        b = off(box)
        d.rectangle([b[0] - 1, b[1] - 1, b[2] + 1, b[3] + 1], outline=(0, 0, 0), width=4)
        d.rectangle(b, outline=ACCENT, width=2)
    for n, box, (bx, by) in marks:
        b = off(box)
        cx, cy = bx + pad, by + pad
        if not (b[0] <= cx <= b[2] and b[1] <= cy <= b[3]):
            px, py = nearest(b, cx, cy)
            d.line([cx, cy, px, py], fill=(0, 0, 0), width=4)
            d.line([cx, cy, px, py], fill=ACCENT, width=2)
    for n, box, (bx, by) in marks:
        badge(d, n, bx + pad, by + pad, font)
    im.convert('RGB').save(dst, optimize=True)


def main():
    src, dst = sys.argv[1], sys.argv[2]
    os.makedirs(dst, exist_ok=True)
    for name, marks in MARKS.items():
        if not os.path.exists(os.path.join(src, name + '.png')):
            continue
        annotate(os.path.join(src, name + '.png'), os.path.join(dst, name + '-markiert.png'), marks)
    print('fertig')


if __name__ == '__main__':
    main()
