#!/usr/bin/env python3
"""Compose harbor-ink App Store frames for Compile Errors: The Tide Chain.

Outputs into store/:
    iphone-01..08.png   1320x2868  (iPhone 6.9")
    ipad-01..06.png     2064x2752  (iPad 13")
Raw captures: shots_tall/ (360x780) and shots_wide/ (480x640).
Frame 1 on iPhone is real gameplay with the live mark, link and tap HUD.
"""
import os
import random
import math
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT_DIR = os.path.join(ROOT, "assets", "fonts")
F_BLACK = os.path.join(FONT_DIR, "Lato-Black.ttf")
F_BOLD = os.path.join(FONT_DIR, "Lato-Bold.ttf")
F_MONO = os.path.join(FONT_DIR, "ShareTechMono-Regular.ttf")

BG_TOP = (8, 22, 25)
BG_MID = (24, 50, 54)
BG_BOT = (7, 17, 20)
TEXT = (242, 234, 216)
PAPER = (232, 223, 201)
PAPER_HI = (250, 243, 226)
BRASS = (210, 162, 76)
BRASS_HI = (243, 211, 140)
BRASS_DK = (107, 79, 33)
SAGE = (127, 165, 150)
SAGE_HI = (168, 201, 184)
CORAL = (226, 129, 105)
MUTED = (195, 208, 196)
DIM = (159, 179, 173)

SHOTS_IPHONE = [
    ("04_crossing_02_mid.png", "90 CROSSINGS  /  SIX CHAPTERS", "LAY EVERY\nBRIDGE. ONE\nTIDE CHAIN.", SAGE_HI, "LIVE BOARD  /  SIX TAPS PLACED  /  OVERFULL CUE"),
    ("03_crossing_01_fresh.png", "CROSSING 1  /  FIVE BY FIVE", "COUNT THE\nMARKS.\nLINK THE ISLANDS.", BRASS, "CROSSING 1  /  NINE ISLANDS  /  PAR 10  /  BUDGET 20"),
    ("05_crossing_02_solved.png", "NO GUESSING  /  ONE ANSWER", "CHAIN\nCOMPLETE.\nTRUE CHAIN.", SAGE_HI, "CLEAN SOLVE AT PAR 7  /  EVERY CROSSING HAS ONE ANSWER"),
    ("07_crossing_46_7x7.png", "CHAPTER IV  /  EBB CHANNEL", "SEVEN BY SEVEN.\nA WIDER\nESTUARY.", BRASS, "CROSSING 46  /  FIRST 7 x 7 CHART  /  PAR 17"),
    ("08_crossing_90_final.png", "CHAPTER VI  /  LAST LANDING", "SEVEN BY SEVEN.\nONE LAST\nCROSSING.", SAGE_HI, "CROSSING 90  /  BEFORE THE DAWN FERRY"),
    ("09_crossing_index.png", "SIX CHAPTERS  /  90 CROSSINGS", "OPEN ANY\nCROSSING. KEEP\nEVERY RATING.", BRASS, "TRUE CHAIN  /  STEADY CHAIN  /  STRAINED CHAIN"),
    ("10_notes_p1.png", "EIGHT PRESS NOTES", "READ THE SHIFT.\nFILE THE NOTE.", SAGE_HI, "EIGHT ORIGINAL NOTES TO UNLOCK"),
    ("13_daily.png", "A FRESH DAILY CHAIN", "ONE NEW CHART\nEVERY DAY.", BRASS, "OFFLINE DAILY PUZZLE  /  NO STREAK PRESSURE"),
]
SHOTS_IPAD = [
    ("06_crossing_16_6x6.png", "CHAPTER II  /  FIRST FERRY", "SIX BY SIX.\nREAD THE\nMARKS.", SAGE_HI),
    ("01_title.png", "COMPILE ERRORS  /  VOLUME II", "THE TIDE\nCHAIN.", BRASS),
    ("02_coach.png", "FIRST VISIT  /  SALTWAKE FERRY OFFICE", "LEARN IT IN\nONE CHART.", SAGE_HI),
    ("12_manual.png", "FIVE RULES  /  ONE PAGE", "READ THE RULES\nIN A MINUTE.", BRASS),
    ("10_notes_p1.png", "EIGHT PRESS NOTES", "READ THE SHIFT.\nFILE THE NOTE.", SAGE_HI),
    ("14_settings.png", "QUIET BY DESIGN", "OFFLINE.\nNO ADS.\nNO ACCOUNTS.", BRASS),
]
FOOTER = "OFFLINE  /  NO ADS  /  NO ACCOUNTS  /  NO IAP"


def font(path, size):
    return ImageFont.truetype(path, size)


def fit_font(path, start, max_width, lines, floor=44):
    size = start
    while size > floor:
        f = font(path, size)
        if max(f.getlength(ln) for ln in lines) <= max_width:
            return f
        size -= 2
    return font(path, floor)


def vertical_gradient(w, h, top, mid, bottom):
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / max(1, h - 1)
        if t < 0.52:
            k = t / 0.52
            c = tuple(int(top[i] + (mid[i] - top[i]) * k) for i in range(3))
        else:
            k = (t - 0.52) / 0.48
            c = tuple(int(mid[i] + (bottom[i] - mid[i]) * k) for i in range(3))
        d.line([(0, y), (w, y)], fill=c)
    return img


def add_glow(img, cx, cy, rx, ry, color, strength):
    w, h = img.size
    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=color + (int(255 * strength),))
    ov = ov.filter(ImageFilter.GaussianBlur(max(rx, ry) * 0.42))
    return Image.alpha_composite(img.convert("RGBA"), ov).convert("RGB")


def chart_lattice(img, step, offset_y, color):
    w, h = img.size
    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    y = offset_y
    while y < h:
        d.line([(0, y), (w, y)], fill=color, width=2)
        y += step
    x = step // 2
    while x < w:
        d.line([(x, 0), (x, h)], fill=(78, 111, 107, 26), width=2)
        x += step
    d.line([(int(w * 0.06), 0), (int(w * 0.06), h)], fill=(210, 162, 76, 52), width=4)
    d.line([(int(w * 0.94), 0), (int(w * 0.94), h)], fill=(210, 162, 76, 52), width=4)
    return Image.alpha_composite(img.convert("RGBA"), ov).convert("RGB")


def add_chart_specks(img, seed, count):
    w, h = img.size
    rng = random.Random(seed)
    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    for _ in range(count):
        x = rng.uniform(0, w)
        y = rng.uniform(0, h)
        r = rng.choice([1.2, 1.7, 2.2, 2.8])
        a = rng.randint(22, 84)
        d.ellipse((x - r, y - r, x + r, y + r), fill=(242, 234, 216, a))
    for fx, fy in ((0.08, 0.095), (0.92, 0.09), (0.09, 0.885), (0.91, 0.90)):
        x, y = w * fx, h * fy
        d.line((x - 14, y, x + 14, y), fill=(210, 162, 76, 86), width=2)
        d.line((x, y - 14, x, y + 14), fill=(210, 162, 76, 86), width=2)
    return Image.alpha_composite(img.convert("RGBA"), ov).convert("RGB")


def add_tide_rings(img, cx, cy, base, color):
    w, h = img.size
    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    for frac, width in ((1.0, 5), (0.76, 3), (0.53, 2)):
        rr = int(base * frac)
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], outline=color + (58,), width=width)
    for k in range(12):
        ang = k * math.pi / 6.0
        r1 = base * 0.94
        r2 = base * 1.04
        x1, y1 = cx + math.cos(ang) * r1, cy + math.sin(ang) * r1
        x2, y2 = cx + math.cos(ang) * r2, cy + math.sin(ang) * r2
        d.line((x1, y1, x2, y2), fill=color + (95,), width=3)
    d.ellipse([cx - base * 0.11, cy - base * 0.11, cx + base * 0.11, cy + base * 0.11],
              outline=color + (135,), width=max(4, int(base * 0.035)))
    d.ellipse([cx - base * 0.035, cy - base * 0.035, cx + base * 0.035, cy + base * 0.035],
              fill=BRASS_HI + (180,))
    ov = ov.filter(ImageFilter.GaussianBlur(1))
    return Image.alpha_composite(img.convert("RGBA"), ov).convert("RGB")


def add_tide_gauge(img, x, y0, y1, color):
    ov = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    d.line([(x, y0), (x, y1)], fill=color[:3] + (86,), width=4)
    count = 18
    for i in range(count + 1):
        y = y0 + (y1 - y0) * i / count
        ln = 36 if i % 3 == 0 else 18
        d.line([(x, y), (x + ln, y)], fill=color[:3] + (74,), width=3 if i % 3 == 0 else 2)
    return Image.alpha_composite(img.convert("RGBA"), ov).convert("RGB")


def draw_spaced(draw, text, x, y, fnt, fill, spacing):
    for ch in text:
        draw.text((x, y), ch, font=fnt, fill=fill)
        x += draw.textlength(ch, font=fnt) + spacing
    return x


def draw_block_centered(draw, text, cx, y, fnt, fill, line_gap):
    for line in text.split("\n"):
        tw = draw.textlength(line, font=fnt)
        draw.text((cx - tw / 2.0, y), line, font=fnt, fill=fill)
        y += fnt.size + line_gap
    return y


def rounded_mask(size, radius):
    m = Image.new("L", size, (0,))
    ImageDraw.Draw(m).rounded_rectangle([0, 0, size[0] - 1, size[1] - 1], radius=radius, fill=255)
    return m


def compose(raw_path, kicker, head, accent, out_size, layout, detail=""):
    W, H = out_size
    base = vertical_gradient(W, H, BG_TOP, BG_MID, BG_BOT)
    base = chart_lattice(base, layout["rule_step"], layout["rule_y"], (242, 234, 216, 12))
    base = add_chart_specks(base, 43 + layout["seed"], layout["specks"])
    base = add_glow(base, W * 0.12, H * 0.07, W * 0.46, W * 0.46, SAGE, 0.17)
    base = add_glow(base, W * 0.92, H * 0.72, W * 0.43, W * 0.42, BRASS, 0.12)
    mark_cx = int(W * 0.81)
    mark_cy = int(layout["shot_min_y"] + layout["shot_w"] * 0.19)
    base = add_tide_rings(base, mark_cx, mark_cy, int(W * 0.19), (127, 165, 150))
    base = add_tide_gauge(base, int(W * 0.055), int(H * 0.16), int(H * 0.80), (210, 162, 76))
    draw = ImageDraw.Draw(base)
    x0 = layout["margin"]
    span = W - 2 * x0
    fk = fit_font(F_MONO, layout["kicker"], span - 40, [kicker], floor=22)
    kw = sum(draw.textlength(ch, font=fk) + layout["kicker_sp"] for ch in kicker)
    kx = (W - kw) / 2.0
    draw.rectangle([x0, layout["kicker_y"] - 2, x0 + 112, layout["kicker_y"] + fk.size + 7], fill=accent)
    draw_spaced(draw, kicker, kx, layout["kicker_y"], fk, accent, layout["kicker_sp"])
    fh = fit_font(F_BLACK, layout["head"], span, head.split("\n"))
    end_y = draw_block_centered(draw, head, W / 2.0, layout["head_y"], fh, TEXT, layout["line_gap"])
    ry = end_y + 10
    draw.line([(W / 2.0 - layout["rule"] / 2.0, ry), (W / 2.0 + layout["rule"] / 2.0, ry)], fill=accent, width=layout["rule_h"])
    if detail:
        fd = fit_font(F_MONO, layout["detail"], span - 60, [detail], floor=16)
        dw = sum(draw.textlength(ch, font=fd) + layout["detail_sp"] for ch in detail)
        draw_spaced(draw, detail, (W - dw) / 2.0, ry + 26, fd, MUTED, layout["detail_sp"])

    shot = Image.open(raw_path).convert("RGB")
    sw = layout["shot_w"]
    sh = int(round(sw * shot.size[1] / shot.size[0]))
    shot = shot.resize((sw, sh), Image.LANCZOS)
    sx = (W - sw) // 2
    sy = max(int(ry + layout["rule_h"] + layout["shot_gap"]), layout["shot_min_y"])
    fr = layout["frame"]
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle([sx - fr + 12, sy - fr + 38, sx + sw + fr + 12, sy + sh + fr + 38], radius=layout["radius"] + 22, fill=(0, 0, 0, 235))
    shadow = shadow.filter(ImageFilter.GaussianBlur(44))
    base = Image.alpha_composite(base.convert("RGBA"), shadow).convert("RGB")
    frame = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fd = ImageDraw.Draw(frame)
    fd.rounded_rectangle([sx - fr, sy - fr, sx + sw + fr, sy + sh + fr], radius=layout["radius"] + 20,
                         fill=(16, 36, 40, 250), outline=BRASS + (255,), width=7)
    fd.rounded_rectangle([sx - fr + 11, sy - fr + 11, sx + sw + fr - 11, sy + sh + fr - 11], radius=layout["radius"] + 10,
                         outline=BRASS_DK + (235,), width=3)
    base = Image.alpha_composite(base.convert("RGBA"), frame).convert("RGB")
    mask = rounded_mask((sw, sh), layout["radius"])
    base.paste(shot, (sx, sy), mask)
    draw = ImageDraw.Draw(base)
    draw.rounded_rectangle([sx - 2, sy - 2, sx + sw + 2, sy + sh + 2], radius=layout["radius"] + 2,
                           outline=PAPER, width=layout["border"])
    draw.rounded_rectangle([sx - 8, sy - 8, sx + sw + 8, sy + sh + 8], radius=layout["radius"] + 8,
                           outline=accent, width=layout["border"])
    for cx, cy, dx, dy in [(sx - fr + 20, sy - fr + 20, 1, 1), (sx + sw + fr - 20, sy - fr + 20, -1, 1),
                           (sx - fr + 20, sy + sh + fr - 20, 1, -1), (sx + sw + fr - 20, sy + sh + fr - 20, -1, -1)]:
        draw.line([(cx, cy), (cx + dx * 34, cy)], fill=BRASS, width=5)
        draw.line([(cx, cy), (cx, cy + dy * 34)], fill=BRASS, width=5)
    fy = H - layout["footer_y"]
    draw.line([(x0, fy - 26), (W - x0, fy - 26)], fill=BRASS_DK, width=3)
    ff = fit_font(F_MONO, layout["footer"], span - 40, [FOOTER], floor=18)
    fw = sum(draw.textlength(ch, font=ff) + layout["footer_sp"] for ch in FOOTER)
    draw_spaced(draw, FOOTER, (W - fw) / 2.0, fy, ff, MUTED, layout["footer_sp"])
    return base


LAYOUT_IPHONE = dict(
    seed=3, specks=120, margin=66, rule_step=112, rule_y=54, kicker=35, kicker_y=92, kicker_sp=5,
    head=112, head_y=160, line_gap=0, rule=210, rule_h=11,
    detail=22, detail_sp=3,
    shot_w=850, shot_gap=74, shot_min_y=734, radius=56, border=7, frame=24,
    footer=26, footer_y=78, footer_sp=4,
)
LAYOUT_IPAD = dict(
    seed=9, specks=160, margin=96, rule_step=134, rule_y=64, kicker=42, kicker_y=98, kicker_sp=7,
    head=138, head_y=168, line_gap=0, rule=270, rule_h=15,
    detail=24, detail_sp=4,
    shot_w=1320, shot_gap=70, shot_min_y=742, radius=64, border=9, frame=30,
    footer=32, footer_y=78, footer_sp=6,
)


def main():
    tall = os.path.join(ROOT, "shots_tall")
    wide = os.path.join(ROOT, "shots_wide")
    out = os.path.join(ROOT, "store")
    os.makedirs(out, exist_ok=True)
    made = 0
    for i, (name, kicker, head, accent, detail) in enumerate(SHOTS_IPHONE, 1):
        img = compose(os.path.join(tall, name), kicker, head, accent, (1320, 2868), LAYOUT_IPHONE, detail)
        p = os.path.join(out, "iphone-%02d.png" % i)
        img.save(p)
        made += 1
        print("wrote", p, img.size)
    for i, (name, kicker, head, accent) in enumerate(SHOTS_IPAD, 1):
        img = compose(os.path.join(wide, name), kicker, head, accent, (2064, 2752), LAYOUT_IPAD)
        p = os.path.join(out, "ipad-%02d.png" % i)
        img.save(p)
        made += 1
        print("wrote", p, img.size)
    print("frames:", made)


if __name__ == "__main__":
    main()
