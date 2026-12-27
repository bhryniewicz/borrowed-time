#!/usr/bin/env python3
"""Gniazda pułapek na posadzce sal walki (27.12.2026): żelazna obręcz wpuszczona w kamień, wytarta misa z odpływem
i cztery śruby. Pędzel, tusz i światło z lewej-góry te same co plansze sal (gen_room_boards.py), więc leży w nich jak
namalowane. Trzy pliki tego samego kadru 168×84 (środek (84, 42) = punkt gniazda):

    nest_pad      – obręcz (normalne mieszanie, miękki cień przy brzegu)
    nest_pad_lit  – żar w misie i na obręczy (mieszanie addytywne; wolne gniazdo przy stawianiu)
    nest_pad_ring – ręczny obrys pędzlem (barwę daje kod z Pal; wskazane gniazdo)

    python3 art/v3/gen_nest_pads.py [--out=assets/sprites/v3/cellar]"""
import os, sys
import cv2
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_room_boards as g

K = 3  # malowane w ×3, żeby ślady pędzla zeszły do skali Maszyn
W, H = 168, 84
RX, RY = 66., 24.  # obręcz

g.W, g.H, g.TOP = W * K, H * K, 0
g.yy, g.xx = np.mgrid[0:g.H, 0:g.W].astype(np.float32)
CX, CY = W * K / 2, H * K / 2


def small(a):
    return cv2.resize(a.astype(np.float32), (W, H), interpolation=cv2.INTER_AREA)


def ring(b, r, w):
    """Odległość od eliptycznej obręczy o promieniu r (ułamek RX) i połowie szerokości w (px ekranu)."""
    return np.abs(b.ell(CX, CY, RX * K * r, RY * K * r)) - w * K


def edge(rx, ry):
    """Odległość od brzegu elipsy w prawdziwych px (kreska równej grubości z boku i z przodu)."""
    u, v = (g.xx - CX) / rx, (g.yy - CY) / ry
    q = np.hypot(u, v)
    return (q - 1) * q / np.maximum(np.hypot(u / rx, v / ry), 1e-6)


def pad():
    b = g.Board(91)
    b.a[:] = (.20, .19, .24); b.h[:] = 0
    b.put(b.ell(CX, CY, RX * K, RY * K), (.225, .22, .27), 10, 9)  # kołnierz
    b.put(ring(b, .90, 1.0), (.10, .095, .12), 2, 3)
    b.put(b.ell(CX, CY, RX * K * .74, RY * K * .74), (.085, .08, .105), 0, 9)  # misa
    b.put(b.ell(CX, CY, RX * K * .60, RY * K * .58), (.115, .108, .14), 3, 8)
    for q in (-2, -1, 0, 1, 2):  # odpływ
        hh = RY * K * .34 * np.sqrt(max(0., 1 - (q / 3.) ** 2))
        b.put(b.rect(CX + q * 17 - 4, CY - hh, CX + q * 17 + 4, CY + hh, 4), (.02, .018, .028), 0, 2)
    for a in (28, 152, 208, 332):  # śruby
        x, y = CX + np.cos(np.radians(a)) * RX * K * .845, CY + np.sin(np.radians(a)) * RY * K * .845
        b.put(b.ell(x, y, 13, 9), (.34, .33, .38), 9, 6, 4); b.put(b.ell(x - 1, y - 1, 5, 3), (.20, .19, .23), 2, 2)
    wear = np.clip(g.noise(60, 24, 92) * 2 - 1.0, 0, 1); b.tint(wear, (.27, .13, .11), .42)  # rdza
    b.h += g.noise(12, 8, 93) * 2.2; b.sh = np.maximum(b.sh, .4)
    img = b.render((.92, .90, 1.05), (.7, .7, .85), dark=.40, haze=(.06, .05, .09), pool=.5).astype(np.float32) / 255
    d = b.ell(CX, CY, RX * K, RY * K) + (g.noise(20, 14, 94) - .5) * 7
    m = np.clip(.5 - d / 3, 0, 1)
    sh = .62 * np.exp(-np.maximum(d, 0) / (5 * K)) * g.ss(CX, CX * .80, np.abs(g.xx - CX)) * g.ss(CY, CY * .72, np.abs(g.yy - CY))
    a = m + sh * (1 - m)
    rgb = img * m[..., None] + np.float32([.035, .03, .05]) * (1 - m[..., None])
    prem = small(rgb * a[..., None]); al = small(a)
    return np.dstack([prem / np.maximum(al, 1e-3)[..., None], al])


def lit():
    e = np.zeros((g.H, g.W), np.float32); n = g.noise(26, 14, 96); k = RX * K, RY * K
    e += .30 * np.clip(-edge(k[0] * .70, k[1] * .70) / (9 * K), 0, 1) ** .7 * (.25 + 1.1 * n)
    e += .85 * np.exp(-(edge(k[0] * .78, k[1] * .76) / (1.5 * K)) ** 2) * (.45 + .8 * n)
    e += .40 * np.exp(-(edge(k[0] * .78, k[1] * .76) / (5 * K)) ** 2) * (.4 + .9 * n)
    e += .16 * np.exp(-np.maximum(edge(*k), 0) / (6 * K))
    e *= g.ss(CX, CX * .80, np.abs(g.xx - CX)) * g.ss(CY, CY * .72, np.abs(g.yy - CY))
    return np.dstack([np.ones((H, W, 3), np.float32), np.clip(small(e), 0, 1)])


def mark():
    """Obrys: dwa pociągnięcia pędzla o zmiennej grubości, niedomknięte, z suchym włosiem."""
    out = np.zeros((g.H, g.W), np.float32)
    ang = np.arctan2((g.yy - CY) / RY, (g.xx - CX) / RX); hair = g.noise(46, 3.2, 98)
    for r, w, a0, seed in ((1.10, 1.5, .5, 1), (1.13, .9, -2.5, 2)):
        t = np.mod(ang - a0, 2 * np.pi) / (2 * np.pi)
        wd = w * (.45 + .75 * np.maximum(np.sin(np.pi * np.clip(t * 1.04, 0, 1)), 0) ** .6) * K
        dd = np.abs(edge(RX * K * (r + .035 * t), RY * K * (r + .06 * t)))
        dry = np.clip(1.5 - np.clip(t - .55, 0, 1) * 2.2 * (hair * 1.6), .15, 1)
        out = np.maximum(out, np.clip((wd - dd) / 3 + .5, 0, 1) * dry * g.ss(1.0, .95, t) * g.ss(0, .03, t))
    glow = g.G(out, 5 * K) * .55
    return np.dstack([np.ones((H, W, 3), np.float32), np.clip(small(np.maximum(out, glow)), 0, 1)])


if __name__ == "__main__":
    dst = next((a[6:] for a in sys.argv[1:] if a.startswith("--out=")), os.path.join(g.ROOT, "assets/sprites/v3/cellar"))
    for name, f in (("nest_pad", pad), ("nest_pad_lit", lit), ("nest_pad_ring", mark)):
        Image.fromarray((np.clip(f(), 0, 1) * 255).round().astype(np.uint8), "RGBA").save(f"{dst}/{name}.png", optimize=True)
        print(name)
