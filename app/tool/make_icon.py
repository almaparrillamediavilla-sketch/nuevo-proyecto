# Icono de Andamira: un ojo («mira») negro y lila sobre rosa.
#
# Uso, desde app/:  python3 tool/make_icon.py android/app/src/main/res
# (necesita Pillow). Escribe los PNG de mipmap-*; el fondo del icono
# adaptativo es el color ic_launcher_background de values/colors.xml.
import math, sys
from PIL import Image, ImageDraw

ROSA = (0xF6, 0xC6, 0xE7, 255)
TINTA = (0x11, 0x11, 0x11, 255)
LILA = (0xB9, 0xA6, 0xFF, 255)
PAPEL = (0xFF, 0xFF, 0xFF, 255)
SS = 4  # supermuestreo


def eye(draw, cx, cy, w):
    """Ojo en forma de almendra de anchura w, centrado en (cx, cy)."""
    h = w * 0.62
    # Almendra: intersección de dos círculos.
    r = (w * w / 4 + h * h / 4) / h
    pts = []
    for i in range(181):
        t = math.pi * i / 180
        x = cx - w / 2 + w * i / 180
        dx = x - cx
        y = math.sqrt(max(r * r - dx * dx, 0)) - (r - h / 2)
        pts.append((x, cy - y))
    for i in range(181):
        x = cx + w / 2 - w * i / 180
        dx = x - cx
        y = math.sqrt(max(r * r - dx * dx, 0)) - (r - h / 2)
        pts.append((x, cy + y))
    draw.polygon(pts, fill=TINTA)
    ir = h * 0.36
    draw.ellipse([cx - ir, cy - ir, cx + ir, cy + ir], fill=LILA)
    pr = ir * 0.46
    draw.ellipse([cx - pr, cy - pr, cx + pr, cy + pr], fill=TINTA)
    gr = pr * 0.42
    gx, gy = cx + pr * 0.55, cy - pr * 0.55
    draw.ellipse([gx - gr, gy - gr, gx + gr, gy + gr], fill=PAPEL)


def foreground(size):
    big = size * SS
    im = Image.new('RGBA', (big, big), (0, 0, 0, 0))
    eye(ImageDraw.Draw(im), big / 2, big / 2, big * 0.56)
    return im.resize((size, size), Image.LANCZOS)


def legacy(size):
    big = size * SS
    im = Image.new('RGBA', (big, big), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([0, 0, big - 1, big - 1], radius=big * 0.22, fill=ROSA)
    eye(d, big / 2, big / 2, big * 0.74)
    return im.resize((size, size), Image.LANCZOS)


res = sys.argv[1]
for name, fg, lg in [('mdpi', 108, 48), ('hdpi', 162, 72), ('xhdpi', 216, 96), ('xxhdpi', 324, 144), ('xxxhdpi', 432, 192)]:
    foreground(fg).save(f'{res}/mipmap-{name}/ic_launcher_foreground.png')
    legacy(lg).save(f'{res}/mipmap-{name}/ic_launcher.png')
