#!/usr/bin/env python3
"""Render the opaque 1024x1024 RGB icon for Compile Errors: The Tide Chain."""
import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "icon.png")
FONT_BLACK = os.path.join(ROOT, "assets", "fonts", "Lato-Black.ttf")

BG_TOP = (8, 21, 24)
BG_MID = (24, 49, 54)
BG_BOT = (7, 18, 21)
PANEL = (23, 47, 52)
PANEL_HI = (30, 62, 66)
LINE = (78, 111, 107)
BRASS = (210, 162, 76)
BRASS_HI = (243, 211, 140)
BRASS_DK = (107, 79, 33)
CREAM = (232, 223, 201)
CREAM_HI = (250, 243, 226)
INK = (29, 43, 43)
SAGE = (127, 165, 150)
SAGE_HI = (168, 201, 184)
CORAL = (226, 129, 105)


def gradient(size, top, mid, bottom):
    w, h = size
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / max(1, h - 1)
        if t < 0.5:
            k = t / 0.5
            c = tuple(int(top[i] + (mid[i] - top[i]) * k) for i in range(3))
        else:
            k = (t - 0.5) / 0.5
            c = tuple(int(mid[i] + (bottom[i] - mid[i]) * k) for i in range(3))
        d.line([(0, y), (w, y)], fill=c)
    return img


def bridge(d, p0, p1, mult):
    x0, y0 = p0
    x1, y1 = p1
    dx, dy = x1 - x0, y1 - y0
    length = (dx * dx + dy * dy) ** 0.5
    nx, ny = -dy / length, dx / length
    if mult == 1:
        d.line((x0 + 8, y0 + 12, x1 + 8, y1 + 12), fill=(7, 16, 18, 255), width=48)
        d.line((x0, y0, x1, y1), fill=BRASS_DK + (255,), width=42)
        d.line((x0, y0, x1, y1), fill=BRASS + (255,), width=28)
        d.line((x0, y0, x1, y1), fill=BRASS_HI + (180,), width=8)
    else:
        for sign in (-1, 1):
            ox, oy = nx * 26 * sign, ny * 26 * sign
            d.line((x0 + ox + 8, y0 + oy + 12, x1 + ox + 8, y1 + oy + 12), fill=(7, 16, 18, 255), width=28)
            d.line((x0 + ox, y0 + oy, x1 + ox, y1 + oy), fill=BRASS_DK + (255,), width=26)
            d.line((x0 + ox, y0 + oy, x1 + ox, y1 + oy), fill=BRASS + (255,), width=16)
            d.line((x0 + ox, y0 + oy, x1 + ox, y1 + oy), fill=BRASS_HI + (160,), width=5)


def node(d, cx, cy, r, clue, fnt):
    d.ellipse((cx - r + 9, cy - r + 14, cx + r + 9, cy + r + 14), fill=(5, 13, 15, 230))
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=BRASS_DK + (255,))
    d.ellipse((cx - r + 5, cy - r + 5, cx + r - 5, cy + r - 5), fill=BRASS + (255,))
    d.ellipse((cx - r + 18, cy - r + 18, cx + r - 18, cy + r - 18), fill=CREAM + (255,))
    d.ellipse((cx - r + 27, cy - r + 27, cx + r - 27, cy + r - 27), fill=CREAM_HI + (255,))
    txt = str(clue)
    box = d.textbbox((0, 0), txt, font=fnt)
    tw, th = box[2] - box[0], box[3] - box[1]
    d.text((cx - tw / 2 - box[0], cy - th / 2 - box[1] - 2), txt, font=fnt, fill=INK + (255,))


def main():
    s = 2048
    base = gradient((s, s), BG_TOP, BG_MID, BG_BOT).convert("RGBA")

    # Soft tide glow behind the chart plaque.
    glow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((160, 190, 1880, 1900), fill=SAGE + (28,))
    gd.ellipse((360, 390, 1700, 1720), fill=BRASS + (28,))
    glow = glow.filter(ImageFilter.GaussianBlur(160))
    base.alpha_composite(glow)

    # Chart plaque with brass rim and sage inlay.
    d = ImageDraw.Draw(base)
    d.rounded_rectangle((140, 140, s - 140, s - 140), radius=330, fill=PANEL + (255,), outline=BRASS + (255,), width=40)
    d.rounded_rectangle((206, 206, s - 206, s - 206), radius=280, outline=BRASS_DK + (255,), width=14)
    d.rounded_rectangle((242, 242, s - 242, s - 242), radius=250, outline=SAGE + (130,), width=10)

    # Faint tide rings and sea-chart lattice dots.
    rings = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    rd = ImageDraw.Draw(rings)
    for rr, w in ((760, 8), (650, 5), (540, 4)):
        rd.ellipse((s // 2 - rr, s // 2 - rr, s // 2 + rr, s // 2 + rr), outline=SAGE_HI + (46,), width=w)
    for gx in range(360, 1700, 292):
        for gy in range(360, 1700, 292):
            if (gx, gy) in ((360, 360), (944, 360), (1528, 360), (360, 944), (944, 944), (1528, 944), (944, 1528), (1528, 1528)):
                continue
            rd.ellipse((gx - 7, gy - 7, gx + 7, gy + 7), fill=BRASS + (125,))
    base.alpha_composite(rings)
    d = ImageDraw.Draw(base)

    # 3 x 3 chart coordinates.
    xs = [476, 1024, 1572]
    ys = [512, 1024, 1536]
    A = (xs[0], ys[0])
    B = (xs[1], ys[0])
    C = (xs[2], ys[0])
    D = (xs[0], ys[1])
    E = (xs[1], ys[1])
    G = (xs[1], ys[2])
    H = (xs[2], ys[2])

    # Valid Hashiwokakero network: 7 markers, single and double brass bridges.
    bridge(d, C, H, 1)
    bridge(d, A, B, 1)
    bridge(d, B, C, 1)
    bridge(d, A, D, 2)
    bridge(d, D, E, 1)
    bridge(d, B, E, 1)
    bridge(d, E, G, 1)
    bridge(d, G, H, 1)

    fnt = ImageFont.truetype(FONT_BLACK, 190)
    nodes = [(A, 3), (B, 3), (C, 2), (D, 3), (E, 3), (G, 2), (H, 2)]
    for pt, clue in nodes:
        node(d, pt[0], pt[1], 156, clue, fnt)

    # Brass tide gauge ticks along the bottom of the plaque.
    for k in range(13):
        tx = 620 + k * 68
        h = 54 if k % 3 == 0 else (36 if k % 3 == 1 else 22)
        d.line((tx, 1802 - h, tx, 1802), fill=BRASS + (210,), width=10)
    d.line((600, 1802, 1450, 1802), fill=BRASS_DK + (255,), width=12)
    d.rounded_rectangle((868, 1850, 1180, 1874), radius=12, fill=SAGE_HI + (200,))

    img = base.convert("RGB").resize((1024, 1024), Image.LANCZOS)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    img.save(OUT, "PNG", optimize=True)
    print("WROTE", OUT, os.path.getsize(OUT), img.size, img.mode)


if __name__ == "__main__":
    main()
