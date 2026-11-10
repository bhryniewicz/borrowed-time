#!/usr/bin/env python3
"""Przejścia między ekranami (A4, 09.11.2026) – nakładki z przezroczystością, wg prototypów v3
(assets/Transitions/*.mp4, sekcja Ekrany · Przejścia), uproszczone i szybkie.

Uruchom: python3 art/anim_v3/src/_gen_transitions.py  → art/anim_v3/src/transition_<nazwa>.png
Kadr 640×360 × display_scale 3 = pełny ekran 1920×1080 (filtr liniowy). 20 fps, 1 tik na klatkę.
Klatka hit = ekran całkowicie zakryty → router podmienia ekran pod nakładką.

  sand       9 kl. 450 ms  piasek zasypuje od dołu ze strugami, potem spływa i odsłania od góry   hit 3
  ink        8 kl. 400 ms  kleks tuszu z czerwoną obwódką połyka ekran od prawej, wsiąka od środka hit 3
  veil       9 kl. 450 ms  welon demona (sylwetka w koronie cierni) przelatuje od lewej           hit 3
  hourglass 14 kl. 700 ms  ciemność, klepsydra rośnie i obraca się, otwór w środku odsłania ekran hit 8

Kolory z tokenów (void, ink, blood, scab, alarm, bone, bone-shade, flesh, flesh-dark) + odcienie piasku
z prototypu; klepsydra = assets/Sprites/hourglass.png (112×168).
"""
from __future__ import annotations

import math
import os
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
import _gen_demon as g  # noqa: E402  (save, hstrip)

W, H = 640, 360
VOID = (27, 26, 29)
INK = (0, 0, 0)
BLOOD = (172, 23, 23)
SCAB = (110, 23, 25)
ALARM = (239, 26, 26)
BONE = (243, 216, 216)
BONE_SH = (216, 181, 181)
FLESH = (177, 139, 139)
FLESH_D = (138, 106, 108)
SAND_TOP = (206, 178, 175)
SAND_BOT = (150, 120, 122)
V3 = g.V3


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(len(a)))


# ------------------------------------------------------------------ piasek
def sand_body(seed=7) -> Image.Image:
    """Pełny kadr piasku: gradient, warstwy (strata), ziarno."""
    rnd = random.Random(seed)
    im = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(im)
    for y in range(H):
        d.line([(0, y), (W, y)], fill=lerp(SAND_TOP, SAND_BOT, y / H) + (255,))
    for k in range(7):
        base = 40 + k * 48
        ph = rnd.random() * 6.28
        pts = [(x, base + 6 * math.sin(x / 70 + ph) + 3 * math.sin(x / 23 + ph * 2)) for x in range(0, W + 8, 8)]
        d.line(pts, fill=lerp(FLESH_D, BLOOD, 0.25) + (110,), width=1)
        d.line([(x, y + 2) for x, y in pts], fill=BONE + (40,), width=1)
    px = im.load()
    for _ in range(W * H // 14):
        x, y = rnd.randrange(W), rnd.randrange(H)
        p = px[x, y]
        k = rnd.choice((-18, -10, 12))
        px[x, y] = (max(0, min(255, p[0] + k)), max(0, min(255, p[1] + k)), max(0, min(255, p[2] + k)), 255)
    return im


def wave(x, t, amp, ph):
    return amp * (0.55 * math.sin(x / 41 + ph) + 0.3 * math.sin(x / 17 + ph * 1.7) + 0.15 * math.sin(x / 7 + ph * 3))


def sand_frame(body, top_fn, streams=None) -> Image.Image:
    """top_fn(x) = y górnej krawędzi piasku (piasek od niej w dół)."""
    mask = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(mask)
    pts = [(x, top_fn(x)) for x in range(0, W + 4, 4)]
    md.polygon(pts + [(W, H + 10), (0, H + 10)], fill=255)
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    if streams:
        sd = ImageDraw.Draw(out)
        for (x, w, y0, y1) in streams:
            sd.rectangle([x - 1, y0, x + w, y1], fill=VOID + (255,))
            sd.rectangle([x, y0, x + w - 1, y1], fill=BONE_SH + (255,))
            sd.rectangle([x, y0, x + max(1, w // 3) - 1, y1], fill=BONE + (255,))
    sand = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sand.paste(body, (0, 0), mask)
    out.alpha_composite(sand)
    d = ImageDraw.Draw(out)
    d.line(pts, fill=VOID + (255,), width=3)
    d.line([(x, y + 2) for x, y in pts], fill=BONE + (200,), width=1)
    return out


def sand():
    body = sand_body()
    rnd = random.Random(3)
    cols = sorted(rnd.sample(range(10, W - 10, 18), 15))
    widths = [rnd.choice((3, 4, 5, 6)) for _ in cols]
    speeds = [0.8 + 0.4 * rnd.random() for _ in cols]
    fr = []
    cover = [0.12, 0.38, 0.70, 1.08, 1.08]
    for i, c in enumerate(cover):
        level = H * (1 - c)
        top = (lambda lv, ph: (lambda x: lv + wave(x, 0, 12, ph)))(level, i * 0.9)
        streams = []
        if c < 1.0:
            for x, w, s in zip(cols, widths, speeds):
                y1 = top(x)
                y0 = max(-2, -2 + (0 if i else H * (0.55 - 0.4 * s) * 0))
                if i == 0:
                    y1 = min(y1, H * 0.95 * s)
                streams.append((x, w, y0, y1))
        fr.append(sand_frame(body, top, streams))
    for j, rv in enumerate([0.30, 0.55, 0.78, 0.95]):
        lv = H * rv
        top = (lambda lv, ph: (lambda x: lv + wave(x, 0, 26, ph)))(lv, 2 + j * 0.7)
        fr.append(sand_frame(body, top))
    return fr  # 9, hit 3


# ------------------------------------------------------------------ tusz
def blob_mask(cx, cy, r, seed, jag=0.12, n=90) -> list:
    rnd = random.Random(seed)
    offs = [1 + jag * (rnd.random() - 0.5) * 2 for _ in range(n)]
    pts = []
    for k in range(n):
        a = 2 * math.pi * k / n
        o = (offs[k] + offs[(k + 1) % n] + offs[k - 1]) / 3
        o *= 1 + 0.06 * math.sin(a * 5 + seed)
        pts.append((cx + r * o * math.cos(a), cy + r * o * math.sin(a)))
    return pts


def ink_frame(r_cover=None, r_hole=None, seed=1) -> Image.Image:
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(out)
    if r_cover is not None:  # kleks od prawej krawędzi
        c = (W + 60, H * 0.52)
        d.polygon(blob_mask(*c, r_cover * 1.08, seed + 5, 0.18), fill=SCAB + (200,))
        d.polygon(blob_mask(*c, r_cover * 1.04, seed + 9, 0.16), fill=BLOOD + (235,))
        d.polygon(blob_mask(*c, r_cover, seed, 0.14), fill=INK + (255,))
    else:  # wsiąkanie: dziura w środku
        d.rectangle([0, 0, W, H], fill=INK + (255,))
        c = (W * 0.5, H * 0.5)
        d.polygon(blob_mask(*c, r_hole * 1.0, seed + 9, 0.16), fill=BLOOD + (235,))
        d.polygon(blob_mask(*c, r_hole * 0.96, seed + 5, 0.18), fill=SCAB + (230,))
        hole = Image.new("L", (W, H), 255)
        ImageDraw.Draw(hole).polygon(blob_mask(*c, r_hole * 0.92, seed, 0.14), fill=0)
        a = out.getchannel("A")
        from PIL import ImageChops
        out.putalpha(ImageChops.multiply(a, hole))
    return out


def ink():
    fr = [ink_frame(r_cover=r, seed=11 + i) for i, r in enumerate([150, 330, 560])]
    fr.append(Image.new("RGBA", (W, H), INK + (255,)))
    fr += [ink_frame(r_hole=r, seed=21 + i) for i, r in enumerate([55, 140, 260, 420])]
    return fr  # 8, hit 3


# ------------------------------------------------------------------ welon
BAND = int(W * 1.35)


def veil_band(seed=5) -> Image.Image:
    """Welon szer. BAND: fałdy blood/scab/void, poszarpane brzegi, sylwetka w kapturze z koroną cierni."""
    rnd = random.Random(seed)
    im = Image.new("RGBA", (BAND, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    x = 0
    while x < BAND:
        w = rnd.randint(26, 54)
        for k in range(w):
            t = k / w
            sh = 0.5 - 0.5 * math.cos(t * 2 * math.pi)  # środek fałdy jasny
            col = lerp(lerp(VOID, SCAB, 0.6), BLOOD, sh * 0.95)
            d.line([(x + k + 4 * math.sin(y / 60), y) for y in range(0, H + 20, 20)], fill=col + (255,), width=1)
        x += w
    # poszarpane brzegi
    m = Image.new("L", (BAND, H), 255)
    md = ImageDraw.Draw(m)
    for edge, sgn in ((0, 1), (BAND, -1)):
        pts = [(edge, -5)]
        y = -5
        while y < H + 10:
            dep = rnd.randint(10, 46)
            pts.append((edge + sgn * dep, y + rnd.randint(6, 14)))
            y += rnd.randint(14, 30)
            pts.append((edge + sgn * rnd.randint(0, 8), y))
        pts.append((edge, H + 10))
        md.polygon(pts, fill=0)
    im.putalpha(m)
    # sylwetka
    cx, base = BAND * 0.42, H + 4
    sd = ImageDraw.Draw(im)
    hw, top = 92, 70
    body = [(cx - hw * 1.25, base)]
    for k in range(0, 21):
        a = math.pi * k / 20
        body.append((cx - hw * math.cos(a), top + 60 - 60 * math.sin(a) + (1 - math.sin(a)) * 40))
    body.append((cx + hw * 1.25, base))
    sd.polygon(body, fill=INK + (255,))
    for k in range(13):  # korona cierni
        a = math.pi * (0.1 + 0.8 * k / 12)
        bx, by = cx - 70 * math.cos(a), top + 40 - 22 * math.sin(a)
        L = rnd.randint(16, 34)
        sd.polygon([(bx - 4, by), (bx + 4, by), (bx - 0.6 * L * math.cos(a), by - L)], fill=INK + (255,))
    sd.ellipse([cx - 52, top + 52, cx + 52, top + 190], fill=(12, 10, 12, 255))
    for ex in (-15, 15):
        sd.ellipse([cx + ex - 3, top + 96, cx + ex + 3, top + 100], fill=ALARM + (255,))
    return im


def veil():
    band = veil_band()
    fr = []
    # pozycja prawego (wiodącego) brzegu welonu w ułamkach W
    for lead in [0.14, 0.48, 0.84, 1.20, 1.52, 1.78, 2.02, 2.22, 2.33]:
        x0 = int(lead * W) - BAND
        f = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        f.alpha_composite(band.crop((max(0, -x0), 0, min(BAND, W - x0), H)), (max(0, x0), 0)) if x0 < W else None
        fr.append(f)
    return fr  # 9, hit 3


# ------------------------------------------------------------------ klepsydra
def backdrop(alpha: float) -> Image.Image:
    f = Image.new("RGBA", (W, H), VOID + (int(255 * alpha),))
    m = Image.radial_gradient("L").resize((W, W), Image.BILINEAR)
    m = m.point(lambda v: int(255 * alpha * 0.55 * max(0.0, 1 - v / 128.0) ** 1.2))
    a = Image.new("L", (W, H), 0)
    a.paste(m, (0, (H - W) // 2))
    red = Image.new("RGBA", (W, H), SCAB + (0,))
    red.putalpha(a)
    f.alpha_composite(red)
    return f


def hourglass():
    hg = Image.open(V3 / "assets/Sprites/hourglass.png").convert("RGBA")
    base_h = 250
    plan = [  # (krycie tła, skala, obrót, krycie klepsydry, promień otworu)
        (0.45, 0.35, 0, 0.5, 0), (0.80, 0.62, 0, 0.85, 0), (1.0, 0.86, 0, 1.0, 0), (1.0, 1.0, 0, 1.0, 0),
        (1.0, 1.0, 25, 1.0, 0), (1.0, 1.0, 70, 1.0, 0), (1.0, 1.0, 115, 1.0, 0), (1.0, 1.0, 160, 1.0, 0),
        (1.0, 1.0, 180, 1.0, 0), (1.0, 1.0, 180, 1.0, 0),
        (1.0, 0.92, 180, 0.7, 50), (1.0, 0.8, 180, 0.35, 130), (1.0, 0.7, 180, 0.0, 250), (1.0, 0.6, 180, 0.0, 400),
    ]
    fr = []
    for i, (ba, s, rot, ha, hole) in enumerate(plan):
        f = backdrop(ba)
        if ha > 0:
            h = int(base_h * s)
            w = int(hg.width * h / hg.height)
            im = hg.resize((w, h), Image.LANCZOS)
            if rot:
                im = im.rotate(-rot, Image.BICUBIC, expand=True)
            if ha < 1:
                im.putalpha(im.getchannel("A").point(lambda v: int(v * ha)))
            f.alpha_composite(im, ((W - im.width) // 2, (H - im.height) // 2))
        if hole:
            c = (W / 2, H / 2)
            d = ImageDraw.Draw(f)
            d.polygon(blob_mask(*c, hole * 1.06, 40 + i, 0.08), fill=FLESH_D + (255,))
            d.polygon(blob_mask(*c, hole * 1.02, 50 + i, 0.06), fill=BONE_SH + (255,))
            mask = Image.new("L", (W, H), 255)
            ImageDraw.Draw(mask).polygon(blob_mask(*c, hole * 0.97, 60 + i, 0.05), fill=0)
            from PIL import ImageChops
            f.putalpha(ImageChops.multiply(f.getchannel("A"), mask))
        fr.append(f)
    return fr  # 14, hit 8


def main() -> int:
    for name, fn in (("sand", sand), ("ink", ink), ("veil", veil), ("hourglass", hourglass)):
        g.save(f"transition_{name}", fn())
    return 0


if __name__ == "__main__":
    sys.exit(main())
