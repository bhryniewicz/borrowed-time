#!/usr/bin/env python3
"""Śmierć na Końcu życia (A4 09.11.2026, ruch zaakceptowany D200; demon v7 „Zawoalowany” 10.11.2026):
demon faza 3 otwiera paszczę, z gardzieli leci na gracza zielone światło (grace) aż do pełnego ekranu.

Uruchom: python3 -I art/anim_v3/src/_gen_demon_death.py  → art/anim_v3/src/demon_death_beam.png
Kadr 960×540 (display_scale 2 = pełny ekran 1920×1080), 13 klatek, 12 fps, hit = klatka 9 (błysk).
Źródło (paczka v7, _gen_demon.V7): p1/bust-c (czarna pustka pod kapturem – v7 nie ma zamkniętej paszczy)
→ przenikanie → p3/bust-c, dolna szczęka siatką (jaw) do +80;
popiersie „rzuca się” na gracza (skala klatkami, gardziel jedzie do środka kadru).
Kolory światła: grace #9ad37f, grace-dark #4f8a4c, rdzeń bone #f3d8d8 zmieszany z grace; tło void #1b1a1d.
Faza 3 bez krwi (zielone światło, jak demon_counter_*_p3) → gore none.
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import _gen_demon as g  # noqa: E402  (ustawia też ścieżkę Pillow przy python3 -I)
from PIL import Image, ImageChops, ImageDraw, ImageFilter  # noqa: E402

W, H = 960, 540
GRACE = (154, 211, 127)
GRACE_D = (79, 138, 76)
CORE = (226, 244, 205)  # bone + grace
VOID = (27, 26, 29)
THROAT = (443, 315)  # gardziel (zielone światło) w popiersiu v7 p3 888×960
BASE_H = 500  # wysokość popiersia w kadrze przy skali 1

# dolna szczęka paszczy v7 p3 w popiersiu 888×960: zęby górne ~y 175, środek gardzieli ~315, zęby dolne ~490
JAW3 = dict(cx=443, lip=330, chin=490, bottom=620, rx=125)


def smooth(t: float) -> float:
    t = min(max(t, 0.0), 1.0)
    return t * t * (3 - 2 * t)


def warp(im: Image.Image, field, step: int = 6) -> Image.Image:
    """Siatka: piksel wyjścia (x, y) bierze piksel źródła (x - dx, y - dy); field(x, y) -> (dx, dy)."""
    Wd, Hd = im.size
    mesh = []
    for y0 in range(0, Hd, step):
        for x0 in range(0, Wd, step):
            x1, y1 = min(x0 + step, Wd), min(y0 + step, Hd)
            q = []
            for (x, y) in ((x0, y0), (x0, y1), (x1, y1), (x1, y0)):
                dx, dy = field(x, y)
                q += [x - dx, y - dy]
            mesh.append(((x0, y0, x1, y1), q))
    return im.transform(im.size, Image.MESH, mesh, Image.BICUBIC)


def jaw_img(amount: float) -> Image.Image:
    """p3/bust-c z dolną szczęką opuszczoną o amount px (poniżej lip, płynnie do 0 na bottom; poziomo miękko w rx)."""
    cx, lip, chin, bottom, rx = (JAW3[k] for k in ("cx", "lip", "chin", "bottom", "rx"))

    def f(x, y):
        wx = 1 - smooth((abs(x - cx) - rx * 0.55) / (rx * 0.45))
        if y <= lip:
            gg = 0.0
        elif y <= chin:
            gg = smooth((y - lip) / max(1.0, (chin - lip) * 0.35))
        else:
            gg = 1 - smooth((y - chin) / max(1.0, bottom - chin))
        return 0.0, amount * wx * gg
    return warp(g.bust(3, "c"), f)


# klatka: (szczęka, skala, krycie tła, promień światła, krycie światła, promienie, tryb)
PLAN = [
    ("p1", 1.00, 0.78, 0, 0.0, 0, "demon"),
    ("mix", 1.03, 0.82, 25, 0.45, 0, "demon"),
    (10, 1.07, 0.86, 55, 0.70, 0, "demon"),
    (40, 1.13, 0.90, 90, 0.80, 0, "demon"),
    (64, 1.21, 0.94, 140, 0.85, 6, "demon"),
    (80, 1.32, 1.00, 220, 0.90, 9, "demon"),
    (80, 1.46, 1.00, 340, 0.95, 12, "demon"),
    (80, 1.62, 1.00, 560, 1.00, 14, "demon"),
    (80, 1.80, 1.00, 950, 1.00, 16, "demon"),
    (0, 0, 1.0, 0, 1.0, 0, "flash"),
    (0, 0, 1.0, 0, 1.0, 0, "grace"),
    (0, 0, 1.0, 0, 1.0, 0, "fade"),
    (0, 0, 1.0, 0, 1.0, 0, "end"),
]
DURATIONS = [3, 1, 1, 1, 1, 1, 1, 1, 1, 2, 1, 1, 3]
HIT = 9


def radial(r: float, color, alpha: float, center, hard: float = 0.35) -> Image.Image:
    """Poświata: pełne krycie do hard·r, potem miękko do 0 na r."""
    lay = Image.new("RGBA", (W, H), color + (0,))
    if r <= 0:
        return lay
    m = Image.radial_gradient("L")  # 256×256, 0 w środku, 255 przy krawędzi (promień 128)
    size = int(r * 2)
    m = m.resize((max(2, size), max(2, size)), Image.BILINEAR)
    lut = []
    for v in range(256):
        t = v / 128.0
        k = 1.0 if t <= hard else max(0.0, 1 - (t - hard) / (1 - hard))
        lut.append(int(255 * alpha * k * k))
    m = m.point(lut)
    a = Image.new("L", (W, H), 0)
    a.paste(m, (int(center[0] - size / 2), int(center[1] - size / 2)))
    lay.putalpha(a)
    return lay


def rays(n: int, length: float, center, alpha: float, phase: float) -> Image.Image:
    lay = Image.new("RGBA", (W, H), GRACE + (0,))
    if n <= 0:
        return lay
    a = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(a)
    cx, cy = center
    for i in range(n):
        ang = phase + 2 * math.pi * i / n + (0.13 if i % 2 else 0)
        wdt = 0.018 + 0.014 * (i % 3)
        L = length * (0.75 + 0.25 * ((i * 37) % 5) / 4)
        p1 = (cx + L * math.cos(ang - wdt), cy + L * math.sin(ang - wdt))
        p2 = (cx + L * math.cos(ang + wdt), cy + L * math.sin(ang + wdt))
        d.polygon([(cx, cy), p1, p2], fill=int(120 * alpha))
    a = a.filter(ImageFilter.GaussianBlur(6))
    lay.putalpha(a)
    return lay


def demon_frame(jaw, s, bg_a, r, ga, nrays, idx) -> Image.Image:
    f = Image.new("RGBA", (W, H), VOID + (int(255 * bg_a),))
    # czerwonawa winieta za demonem
    f.alpha_composite(radial(420, (70, 18, 22), 0.55 * bg_a, (W // 2, H - 60), hard=0.1))
    if jaw == "p1":  # v7: zamknięta = czarna pustka pod kapturem fazy 1
        b = g.bust(1, "c")
    elif jaw == "mix":
        b = Image.blend(g.bust(1, "c"), g.bust(3, "c"), 0.5)
    else:
        b = jaw_img(jaw) if jaw else g.bust(3, "c")
    k = BASE_H / 960 * s
    bw, bh = int(888 * k), int(960 * k)
    b = b.resize((bw, bh), Image.LANCZOS)
    # gardziel: przy skali 1 popiersie stoi na dole kadru; przy rzucie gardziel jedzie do środka kadru
    t = (s - 1.0) / 0.8
    tx0, ty0 = W / 2, H - BASE_H + THROAT[1] * BASE_H / 960
    cx = tx0
    cy = ty0 + (H / 2 - ty0) * min(1.0, t)
    x0, y0 = int(cx - THROAT[0] * k), int(cy - THROAT[1] * k)
    f.alpha_composite(b, (x0, y0)) if x0 >= 0 and y0 >= 0 else _paste_clip(f, b, x0, y0)
    c = (cx, cy)
    if nrays:
        f.alpha_composite(rays(nrays, r * 1.8 + 80, c, ga, idx * 0.11))
    if r:
        f.alpha_composite(radial(r * 1.6, GRACE_D, ga * 0.55, c, hard=0.05))
        f.alpha_composite(radial(r, GRACE, ga, c, hard=0.3))
        f.alpha_composite(radial(r * 0.45, CORE, ga, c, hard=0.5))
    return f


def _paste_clip(dst, src, x0, y0):
    cx0, cy0 = max(0, -x0), max(0, -y0)
    part = src.crop((cx0, cy0, src.width, src.height))
    px, py = max(0, x0), max(0, y0)
    part = part.crop((0, 0, min(part.width, W - px), min(part.height, H - py)))
    dst.alpha_composite(part, (px, py))


def flat(color, vign=0.0, demon_ghost=0.0) -> Image.Image:
    f = Image.new("RGBA", (W, H), color + (255,))
    if demon_ghost:
        b = g.bust(3, "c").resize((int(888 * 0.95), int(960 * 0.95)), Image.LANCZOS)
        sil = Image.new("RGBA", b.size, GRACE_D + (0,))
        sil.putalpha(b.getchannel("A").point(lambda v: int(v * demon_ghost)))
        f.alpha_composite(sil, (int(W / 2 - THROAT[0] * 0.95), int(H / 2 - THROAT[1] * 0.95)))
    if vign:
        m = Image.radial_gradient("L").resize((int(W * 1.3), int(W * 1.3)), Image.BILINEAR)
        m = m.point(lambda v: int(255 * vign * max(0.0, (v / 128.0 - 0.45) / 0.55) ** 1.5) if v < 181 else int(255 * vign))
        a = Image.new("L", (W, H), 0)
        a.paste(m, (int(W / 2 - m.width / 2), int(H / 2 - m.height / 2)))
        v = Image.new("RGBA", (W, H), VOID + (0,))
        v.putalpha(a)
        f.alpha_composite(v)
    return f


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def frames():
    out = []
    for i, (jaw, s, bg_a, r, ga, nr, mode) in enumerate(PLAN):
        if mode == "demon":
            out.append(demon_frame(jaw, s, bg_a, r, ga, nr, i))
        elif mode == "flash":
            out.append(flat(mix(GRACE, CORE, 0.6)))
        elif mode == "grace":
            out.append(flat(GRACE, vign=0.25))
        elif mode == "fade":
            out.append(flat(mix(GRACE, GRACE_D, 0.6), vign=0.5, demon_ghost=0.35))
        else:
            out.append(flat(GRACE_D, vign=0.7, demon_ghost=0.2))
    return out


def main() -> int:
    fr = frames()
    g.save("demon_death_beam", fr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
