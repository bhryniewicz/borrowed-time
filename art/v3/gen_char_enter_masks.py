#!/usr/bin/env python3
"""Maski wejścia postaci na ekranie wyboru (21.12.2026, Grafik – ROBOCZE).

Wyjście: assets/sprites/characters/enter/ (960×540, RGB, czytane w shaderach char_enter_*.gdshader progowo):
  char_enter_brush.png – wariant a, trzy szerokie maźnięcia pędzla na cały ekran:
    R – czas dotarcia farby (0…1 postępu), G – włosie (smugi wzdłuż ruchu), B – suchy brzeg pociągnięcia.
  char_enter_motif_<id>.png – wariant c i zasłona po „play life”, motyw postaci:
    R – kolejność zasłaniania czernią, G – kolejność odsłaniania, B – rysunek motywu świecący na czerni.
    condemned – kurtyna z łachmanów i rozdarcie, butcher – cięcie tasaka i drugie na krzyż, penitent – krzyż
    w ołowianym witrażu, gambler – rozsypane karty, clockmaker – wskazówki i zębate koło.
Użycie: python3 art/v3/gen_char_enter_masks.py [--preview <plik.png>]
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from scipy.spatial import cKDTree

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/sprites/characters/enter"
W, H = 1920, 1080  # układ rysowania; zapis w połowie
YY, XX = np.mgrid[0:H:2, 0:W:2].astype(np.float32)
SH = XX.shape


def noise(rng, sx, sy=None):
    """Gładki szum 0…1 o skali plam sx × sy (px ekranu)."""
    sy = sy or sx
    n = ndimage.gaussian_filter(rng.standard_normal(SH), (sy / 4.0, sx / 4.0), mode="reflect")
    lo, hi = np.percentile(n, [1, 99])
    return np.clip((n - lo) / (hi - lo), 0, 1)


def pace(a, k=0.6):
    """Wyrównanie tempa: domieszka rangi, żeby odsłaniana powierzchnia rosła równo; wynik 0…1."""
    a = (a - a.min()) / (a.max() - a.min())
    rank = np.empty(a.size, np.float32)
    rank[np.argsort(a, axis=None)] = np.linspace(0, 1, a.size)
    return a * (1 - k) + rank.reshape(SH) * k


def save(name, r, g, b):
    rgb = np.stack([np.clip(c, 0, 1) for c in (r, g, b)], -1)
    Image.fromarray((rgb * 255 + 0.5).astype(np.uint8)).save(OUT / name, optimize=True)


def brush():
    """Trzy zamachy: w prawo górą, w lewo środkiem, w prawo dołem; włosie, poszarpane czoło i brzegi."""
    rng = np.random.default_rng(21)
    strokes = [  # P0, P1, P2, szerokość, start, czas
        ((-320, 330), (900, -60), (2260, 210), 560, 0.00, 0.40),
        ((2260, 440), (1000, 690), (-340, 500), 540, 0.15, 0.40),
        ((-320, 850), (900, 1090), (2260, 800), 620, 0.31, 0.41)]
    t_map = np.full(SH, 9.0, np.float32)
    bris = np.full(SH, 0.5, np.float32)
    edge = np.zeros(SH, np.float32)
    pts = np.stack([XX.ravel(), YY.ravel()], -1)
    for p0, p1, p2, width, t0, dur in strokes:
        u = np.linspace(0, 1, 1500)[:, None]
        cur = (1 - u) ** 2 * np.array(p0) + 2 * u * (1 - u) * np.array(p1) + u ** 2 * np.array(p2)
        dist, idx = cKDTree(cur).query(pts)
        tan = np.gradient(cur, axis=0)
        tan /= np.linalg.norm(tan, axis=1, keepdims=True)
        rel = pts - cur[idx]
        c = ((tan[idx, 0] * rel[:, 1] - tan[idx, 1] * rel[:, 0]) / (width / 2)).reshape(SH)
        s = u[idx, 0].reshape(SH)
        # włosie: szum 1D w poprzek, lekko wędrujący wzdłuż pociągnięcia
        prof = np.zeros((2, 600))
        for sig, amp in ((1.0, 0.45), (3.2, 0.7), (11, 0.9), (34, 1.0)):  # od pojedynczych włosów po kępy
            layer = ndimage.gaussian_filter1d(rng.standard_normal((2, 600)), sig, axis=1)
            prof += amp * layer / layer.std()
        prof = (prof - prof.min()) / (prof.max() - prof.min())
        ci = np.clip((c * 0.5 + 0.5) * 420 + 90 + 14 * np.sin(s * 5), 0, 598)
        i0 = ci.astype(int)
        f = ci - i0
        strand = [(prof[k][i0] * (1 - f) + prof[k][i0 + 1] * f) for k in (0, 1)]
        h = strand[0] * (1 - s) + strand[1] * s
        lim = 0.9 + 0.13 * noise(rng, 260, 20) + 0.08 * (h - 0.5)
        inside = np.abs(c) < lim
        ease = 0.75 * s + 0.25 * s * s * (3 - 2 * s)
        t = t0 + dur * ease + 0.05 * c * c + 0.07 * (h - 0.5) + 0.015 * noise(rng, 60, 12)
        take = inside & (t < t_map)
        t_map[take] = t[take]
        bris[take] = h[take]
        edge[take] = np.clip((np.abs(c) / lim - 0.82) / 0.18, 0, 1)[take]
    hole = t_map > 5
    if hole.any():
        d, (iy, ix) = ndimage.distance_transform_edt(hole, return_indices=True)
        t_map = np.where(hole, t_map[iy, ix] + 0.004 * d, t_map)
        bris = np.where(hole, bris[iy, ix], bris)
        print("brush: dziury %.2f%%" % (100 * hole.mean()))
    t_map = np.clip(t_map, 0, None)
    save("char_enter_brush.png", t_map / t_map.max(), bris, edge)


def condemned():
    rng = np.random.default_rng(3)
    # strzępy różnej szerokości spadają z góry
    x = np.arange(0, W, 2)
    cuts = np.sort(rng.uniform(0, W, 26))
    wob = 26 * (noise(rng, 90, 160) - 0.5)
    strip = np.searchsorted(cuts, np.clip(XX + wob, 0, W))
    delay = rng.uniform(0, 1, 28)[strip]
    fray = ndimage.gaussian_filter1d(rng.standard_normal(x.size), 1.5)
    fray = fray / np.abs(fray).max()
    r = YY / H + 0.45 * delay + 0.05 * fray[None, :] + 0.05 * noise(rng, 30)
    # rozdarcie: poszarpana pionowa szczelina w miejscu postaci
    rip = 1180 + 190 * (noise(rng, 5000, 240)[:, :1] - 0.5) + 80 * (noise(rng, 5000, 36)[:, :1] - 0.5)
    g = np.abs(XX - rip) + 90 * noise(rng, 160, 26) + 0.12 * np.abs(YY - 480)
    # rysunek: krawędzie strzępów i ściegi
    e = np.zeros(SH, np.float32)
    e[:, 1:] = strip[:, 1:] != strip[:, :-1]
    b = 0.7 * ndimage.gaussian_filter(e, (3, 0.9)) * 2 + 0.12 * noise(rng, 5, 160)
    for k in range(-6, 7):
        y0 = 480 + k * 84
        off = XX - rip[min(SH[0] - 1, max(0, y0 // 2)), 0]
        b = np.maximum(b, ((np.abs(YY - y0 - off * 0.28) < 5) & (np.abs(off) < 48)) * 0.9)
    save("char_enter_motif_condemned.png", pace(r, 0.3), pace(g), b)


def cut_line(p, ang):
    n = np.array([-math.sin(ang), math.cos(ang)])
    d = (XX - p[0]) * n[0] + (YY - p[1]) * n[1]
    a = (XX - p[0]) * math.cos(ang) + (YY - p[1]) * math.sin(ang)
    return d, a


def butcher():
    """Cięcie: ostrze przelatuje po skosie (kąt CUT w CharEnterFx), rana rozchodzi się na boki; drugie na krzyż."""
    rng = np.random.default_rng(8)
    nick = noise(rng, 70, 12)
    d, a = cut_line((960, 540), math.radians(-32))
    r = 0.34 * (1 - (a + 1200) / 2400) + 0.66 * np.abs(d) / 1000 + 0.02 * nick
    d2, a2 = cut_line((1060, 520), math.radians(41))
    g = 0.34 * (a2 + 1200) / 2400 + 0.66 * np.abs(d2) / 1000 + 0.02 * nick
    b = np.exp(-(d / 5) ** 2) + 0.35 * np.exp(-np.abs(d) / 60) * noise(rng, 60, 8)
    # krople wzdłuż cięcia
    im = Image.new("L", (W, H))
    dr = ImageDraw.Draw(im)
    for _ in range(150):
        t = rng.uniform(-1100, 1100)
        off = rng.normal(0, 130)
        px = 960 + t * math.cos(math.radians(-32)) + off * 0.53
        py = 540 + t * math.sin(math.radians(-32)) + off * 0.85
        q = rng.uniform(2, 13) * max(0.25, 1 - abs(off) / 320)
        dr.ellipse((px - q, py - q * 0.8, px + q, py + q * 0.8), fill=int(rng.uniform(120, 235)))
    b = np.maximum(b, np.asarray(im.resize((W // 2, H // 2), Image.BOX)) / 255)
    save("char_enter_motif_butcher.png", pace(r, 0.35), pace(g, 0.35), b)


def penitent():
    rng = np.random.default_rng(5)
    cx, cy = 1150, 420

    def box(x0, y0, hw, hh):
        qx, qy = np.abs(XX - x0) - hw, np.abs(YY - y0) - hh
        return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0)

    d = np.minimum(box(cx, cy + 90, 42, 390), box(cx, cy, 220, 42))
    seeds = np.stack([rng.uniform(-60, W + 60, 190), rng.uniform(-60, H + 60, 190)], -1)
    dd, ii = cKDTree(seeds).query(np.stack([XX.ravel(), YY.ravel()], -1), k=2)
    lead = (dd[:, 1] - dd[:, 0]).reshape(SH)
    # szybka witrażu znika / wraca w całości: wartość pola liczona w środku szybki
    sd = np.minimum(np.hypot(np.maximum(np.abs(seeds[:, 0] - cx) - 42, 0), np.maximum(np.abs(seeds[:, 1] - cy - 90)
                    - 390, 0)), np.hypot(np.maximum(np.abs(seeds[:, 0] - cx) - 220, 0),
                    np.maximum(np.abs(seeds[:, 1] - cy) - 42, 0)))
    pane = sd[ii[:, 0]].reshape(SH) + rng.uniform(0, 110, 190)[ii[:, 0]].reshape(SH)
    f = np.where(d <= 0, -60 + d * 0.5, 0.25 * d + 0.75 * pane)
    b = np.clip(1 - np.abs(d) / 7, 0, 1) + 0.5 * np.exp(-np.maximum(d, 0) / 70) * (d > 0)
    b = np.maximum(b, 0.42 * np.clip(1 - lead / 7, 0, 1))
    save("char_enter_motif_penitent.png", 1 - pace(f), pace(f), b)


def pip(dr, kind, cx, cy, s, ang, fill):
    def pt(x, y):
        return (cx + s * (x * math.cos(ang) - y * math.sin(ang)), cy + s * (x * math.sin(ang) + y * math.cos(ang)))

    def disc(x, y, q):
        px, py = pt(x, y)
        dr.ellipse((px - q * s, py - q * s, px + q * s, py + q * s), fill=fill)

    if kind == 0:  # karo
        dr.polygon([pt(0, -1), pt(0.72, 0), pt(0, 1), pt(-0.72, 0)], fill=fill)
    elif kind == 1:  # kier
        disc(-0.42, -0.35, 0.46)
        disc(0.42, -0.35, 0.46)
        dr.polygon([pt(-0.84, -0.14), pt(0.84, -0.14), pt(0, 1)], fill=fill)
    elif kind == 2:  # pik
        disc(-0.42, 0.25, 0.46)
        disc(0.42, 0.25, 0.46)
        dr.polygon([pt(-0.84, 0.05), pt(0.84, 0.05), pt(0, -1)], fill=fill)
        dr.polygon([pt(0, 0.1), pt(0.32, 1), pt(-0.32, 1)], fill=fill)
    else:  # trefl
        disc(0, -0.45, 0.42)
        disc(-0.46, 0.2, 0.42)
        disc(0.46, 0.2, 0.42)
        dr.polygon([pt(0, -0.1), pt(0.32, 1), pt(-0.32, 1)], fill=fill)


def gambler():
    """Karty rozsypane z ręki postaci (ok. 900, 440): bliższe wcześniej; wcześniejsza leży na wierzchu."""
    rng = np.random.default_rng(13)
    hand = np.array([900.0, 440.0])
    cards = []
    for gx in range(9):
        for gy in range(5):
            p = np.array([gx * 240 + rng.uniform(-60, 60), gy * 270 + rng.uniform(-55, 55)])
            cards.append((np.hypot(*(p - hand)) / 1150 + rng.uniform(0, 0.28), p, rng.uniform(-0.75, 0.75)))
    cards.sort(key=lambda c: c[0])
    r, g, b = (np.full((H, W), v, np.float32) for v in (2.0, 0.0, 0.0))
    for k, (_, p, ang) in enumerate(cards):
        im = Image.new("L", (W, H))
        ink = Image.new("L", (W, H))
        dr, di = ImageDraw.Draw(im), ImageDraw.Draw(ink)

        def quad(hw, hh):
            return [(p[0] + x * math.cos(ang) - y * math.sin(ang), p[1] + x * math.sin(ang) + y * math.cos(ang))
                    for x, y in ((-hw, -hh), (hw, -hh), (hw, hh), (-hw, hh))]

        dr.polygon(quad(165, 232), fill=255)
        di.polygon(quad(165, 232), fill=250)
        di.polygon(quad(160, 227), fill=22)
        di.polygon(quad(146, 213), fill=90)
        di.polygon(quad(143, 210), fill=26)
        pip(di, int(rng.integers(4)), p[0], p[1], 62, ang, 170)
        free = (np.asarray(im) > 127) & (r > 1.5)
        r[free] = k / (len(cards) - 1)
        # odsłanianie karta po karcie, od postaci na zewnątrz
        g[free] = 0.5 * rng.uniform(0, 1) + 0.5 * min(1.0, np.hypot(p[0] - 1180, p[1] - 480) / 1150)
        b[free] = (np.asarray(ink) / 255.0)[free]
    r[r > 1.5] = 1.0
    b2 = np.asarray(Image.fromarray((b * 255).astype(np.uint8)).resize((W // 2, H // 2), Image.BOX)) / 255
    g[g == 0.0] = 1.0
    save("char_enter_motif_gambler.png", r[::2, ::2], g[::2, ::2], b2)


def clockmaker():
    cx, cy = 1300, 440
    dx, dy = XX - cx, YY - cy
    rad = np.hypot(dx, dy)
    ang = np.arctan2(dx, -dy) % (2 * math.pi)  # 0 = godzina 12, zgodnie z ruchem wskazówek
    r = (ang % math.pi) / math.pi
    teeth = np.clip(np.sin(ang * 18) * 3, -1, 1) * 26
    g = rad - teeth
    b = np.zeros(SH, np.float32)
    for q, w in ((230, 3), (330, 5), (470, 4), (900, 4)):
        b = np.maximum(b, np.clip(1.5 - np.abs(rad - q) / w, 0, 1) * 0.8)
    hour = np.abs((ang + math.pi / 12) % (math.pi / 6) - math.pi / 12) * rad
    minute = np.abs((ang + math.pi / 60) % (math.pi / 30) - math.pi / 60) * rad
    b = np.maximum(b, (hour < 9) * (rad > 350) * (rad < 450) * 0.9)
    b = np.maximum(b, (minute < 3) * (rad > 480) * (rad < 510) * 0.8)
    b = np.maximum(b, (hour < 6) * (rad > 860) * (rad < 890) * 0.7)
    save("char_enter_motif_clockmaker.png", r, pace(g, 0.35), ndimage.gaussian_filter(b, 0.6))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for f in (brush, condemned, butcher, penitent, gambler, clockmaker):
        f()
    if "--preview" in sys.argv:
        files = sorted(OUT.glob("*.png"))
        sheet = Image.new("RGB", (480 * 4, 270 * len(files)))
        for j, p in enumerate(files):
            im = Image.open(p).resize((480, 270))
            sheet.paste(im, (0, 270 * j))
            for i, c in enumerate(im.split()):
                sheet.paste(c.convert("RGB"), (480 * (i + 1), 270 * j))
        sheet.save(sys.argv[sys.argv.index("--preview") + 1])


if __name__ == "__main__":
    main()
