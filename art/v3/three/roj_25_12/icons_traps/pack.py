#!/usr/bin/env python3
"""python3 pack.py [podglad.png] -> assets/sprites/v3/roj/icons_traps{,_<id>}.png

Miniatury 16 pułapek 48×48: uproszczone bryły rysowane wprost na kratce ikony (wg sprite'ów `trap_v3_<id>.png`),
2–3 najważniejsze elementy. Ton = skok z rampy materiału (światło z lewej-góry), kontur 1 px `void` wokół każdej
części. Tylko tokeny palety, alfa 0/255.
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: tuple(int(v[i:i + 2], 16) for i in (1, 3, 5)) for k, v in TOK.items() if v[0] == "#"}
FAMILIES = {
    "mech": ["horn_crusher", "salt_pump", "exorcism_bell", "relic_mill"],
    "tesla": ["fear_condenser", "sacred_light", "sigil_projector", "penance_clock"],
    "ecto": ["resonance_cage", "mist_compressor", "soul_separator", "ecto_still"],
    "seal": ["seal_generator", "cleansing_furnace", "curse_splitter", "sin_archive"],
}
N = 48
Y, X = np.mgrid[0:N, 0:N].astype(float)
LIGHT = np.array([-.50, -.60, .62]) / np.linalg.norm([-.50, -.60, .62])
# materiał: cień, półcień, światło, blik (jak w icons_perks)
IRON = ["void-2", "panel", "ash-light", "steel-dark"]
STEEL = ["panel", "ash-light", "steel-dark", "steel"]
BONE = ["flesh", "bone-shade", "bone", "bone"]
TIN = ["ash-light", "steel-dark", "steel", "bone"]     # okucia, koła, dzwon: stal (próba 25.12.2026; cofnięcie: ../_stal/README.md)
VOLT = ["volt-dark", "volt-dark", "volt", "bone"]      # prąd: cewki, szkło pod napięciem, soczewka
RED = ["scab-dark", "scab", "blood", "alarm"]
HOT = ["blood", "alarm", "alarm", "bone"]
GREEN = ["grace-dark", "grace-dark", "grace", "bone"]
GLASS = ["wall-seam", "panel", "ash-light", "bone-shade"]
DARK = ["void", "void", "void", "void-2"]


class Icon:
    def __init__(self):
        self.a = np.zeros((N, N, 4), np.uint8)

    def fill(self, m, ramp, tone, line=True):
        if line:                                                 # kontur części
            g = m.copy()
            g[1:] |= m[:-1]
            g[:-1] |= m[1:]
            g[:, 1:] |= m[:, :-1]
            g[:, :-1] |= m[:, 1:]
            self.a[g] = (*C["void"], 255)
        t = np.broadcast_to(tone, (N, N))
        for y, x in zip(*np.nonzero(m)):
            self.a[y, x] = (*C[ramp[int(t[y, x])]], 255)

    def rect(self, x0, y0, x1, y1, ramp=IRON, sh="box", line=True):
        m = (X >= x0) & (X <= x1) & (Y >= y0) & (Y <= y1)
        if isinstance(sh, str) and sh == "box":
            t = np.where((X == x0) | (Y == y0), 2, 1)
            t = np.where((X == x1) | (Y == y1), 0, t)
        elif isinstance(sh, str):
            u = (X - x0 + .5) / (x1 - x0 + 1) if sh == "cyl" else (Y - y0 + .5) / (y1 - y0 + 1)
            t = np.digitize(u, [.14, .34, .56, .82])
            t = np.array([2, 3, 2, 1, 0])[t]
        else:
            t = sh
        self.fill(m, ramp, t, line)

    def ell(self, cx, cy, rx, ry, ramp=IRON, sh="sph", line=True, y0=-1, y1=99):
        u, v = (X - cx) / rx, (Y - cy) / ry
        q = u * u + v * v
        m = (q <= 1) & (Y >= y0) & (Y <= y1)
        t = sh
        if isinstance(sh, str):
            lum = u * LIGHT[0] + v * LIGHT[1] + np.sqrt(np.clip(1 - q, 0, 1)) * LIGHT[2]
            t = np.digitize(lum, [.22, .60, .95])
        self.fill(m, ramp, t, line)

    def ring(self, cx, cy, r1, r0, ramp=IRON, line=True, y0=-1, y1=99):
        dx, dy = X - cx, Y - cy
        r = np.hypot(dx, dy)
        m = (r <= r1) & (r >= r0) & (Y >= y0) & (Y <= y1)
        mid = (r0 + r1) / 2
        k = (-dx * .64 - dy * .77) / np.maximum(r, 1) * np.where(r > mid - .3, 1, -.7)
        self.fill(m, ramp, np.digitize(k, [-.45, .15, .80]), line)

    def poly(self, pts, ramp=IRON, sh="box", line=True):
        m = np.zeros((N, N), bool)
        j = len(pts) - 1
        for i in range(len(pts)):
            (xa, ya), (xb, yb) = pts[i], pts[j]
            if ya != yb:
                m ^= ((ya > Y + .01) != (yb > Y + .01)) & (X < (xb - xa) * (Y + .01 - ya) / (yb - ya) + xa)
            j = i
        t = sh
        if isinstance(sh, str) and sh == "box":
            p = np.pad(m, 1)
            t = np.where(~p[:-2, 1:-1] | ~p[1:-1, :-2], 2, 1)
            t = np.where((~p[2:, 1:-1] | ~p[1:-1, 2:]) & (t < 2), 0, t)
        self.fill(m, ramp, t, line)

    def path(self, pts, w, ramp=IRON, line=True, tones=(2, 1, 0)):
        """Rura / pręt: łamana o grubości w; jasna strona od lewej-góry."""
        best, side = np.full((N, N), 99.), np.zeros((N, N))
        for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
            dx, dy = xb - xa, yb - ya
            k = np.clip(((X - xa) * dx + (Y - ya) * dy) / max(dx * dx + dy * dy, .01), 0, 1)
            ex, ey = X - xa - k * dx, Y - ya - k * dy
            d = np.hypot(ex, ey)
            side = np.where(d < best, -ex * .64 - ey * .77, side)
            best = np.minimum(d, best)
        t = np.where(side > w * .16, tones[0], np.where(side < -w * .16, tones[2], tones[1]))
        self.fill(best <= w / 2, ramp, t, line)

    def dots(self, col, *pts):
        for x, y in pts:
            self.a[y, x] = (*C[col], 255)

    def art(self, x, y, rows, key):
        for j, r in enumerate(rows):
            for i, ch in enumerate(r):
                if ch in key:
                    self.a[y + j, x + i] = (*C[key[ch]], 255)

    def gear(self, cx, cy, r, teeth, ramp=TIN, hole=2.5, off=0.):
        dx, dy = X - cx, Y - cy
        rr, a = np.hypot(dx, dy), np.arctan2(dy, dx) + off
        m = (rr <= r - 2) | ((rr <= r) & (np.cos(a * teeth) > .1))
        k = (-dx * .64 - dy * .77) / np.maximum(rr, 1)
        self.fill(m, ramp, np.digitize(np.where(rr > r - 4, k, -k), [-.5, .3, .9]))
        self.ell(cx, cy, hole, hole, DARK, 0, False)

    def base(self, x0, y0, x1, y1=45):
        """Kamienny cokół z dwóch stopni."""
        self.rect(x0, y0 + 3, x1, y1, IRON)
        self.rect(x0 + 2, y0, x1 - 2, y0 + 2, STEEL, "box")


def horn_crusher(i):
    i.poly([(13, 15), (15, 9), (10, 1), (11, 1), (19, 5), (22, 12), (21, 15)], BONE)          # rogi w leju
    i.poly([(34, 15), (32, 9), (37, 1), (36, 1), (28, 5), (25, 12), (26, 15)], BONE)
    i.poly([(6, 11), (42, 11), (36, 19), (12, 19)])
    i.rect(5, 11, 42, 13, STEEL)
    for k in range(12):                                                                       # kolce bębna
        a = math.tau * (k + .5) / 12
        c, s = math.cos(a), math.sin(a)
        i.poly([(23.5 + 11 * c - 3 * s, 31 + 11 * s + 3 * c), (23.5 + 17 * c, 31 + 17 * s),
                (23.5 + 11 * c + 3 * s, 31 + 11 * s - 3 * c)], BONE, 1 if c + s < .3 else 0)
    i.ell(23.5, 31, 12, 12)
    i.ell(23.5, 31, 6, 6, RED, 1)
    i.ell(23.5, 31, 3.2, 3.2, HOT, 1, False)
    i.rect(3, 35, 8, 45, IRON)
    i.rect(39, 35, 44, 45, IRON)
    i.rect(2, 44, 45, 46, STEEL)


def salt_pump(i):
    i.rect(17, 41, 44, 45, IRON)
    i.path([(20, 13), (9, 13), (9, 24)], 6, STEEL)
    i.rect(5, 24, 13, 27, TIN)
    i.ell(31, 13, 13, 10, IRON, "sph", y1=13)
    i.rect(29, 1, 33, 3, TIN)
    i.rect(18, 13, 44, 40, IRON, "cyl")
    i.rect(17, 12, 45, 14, STEEL)
    i.rect(17, 38, 45, 40, STEEL)
    i.rect(30, 18, 33, 34, BONE, 2, False)
    i.rect(26, 22, 37, 25, BONE, 2, False)
    i.rect(8, 28, 10, 36, BONE, 2)
    i.poly([(1, 46), (6, 38), (9, 35), (13, 38), (19, 46)], BONE)
    i.dots("flesh", (8, 42), (12, 40), (13, 43), (5, 44), (10, 44))


def exorcism_bell(i):
    i.rect(5, 12, 9, 45, IRON, "cyl")
    i.rect(38, 12, 42, 45, IRON, "cyl")
    i.poly([(2, 13), (23, 2), (25, 2), (46, 13)], STEEL)
    i.rect(2, 11, 45, 14, STEEL)
    i.rect(2, 43, 13, 46, STEEL)
    i.rect(34, 43, 45, 46, STEEL)
    i.rect(22, 15, 25, 18, STEEL)
    i.ell(23.5, 38, 4, 4, IRON)
    i.poly([(19, 17), (28, 17), (31, 21), (32, 29), (36, 36), (11, 36), (15, 29), (16, 21)], TIN, "box")
    m = np.zeros((N, N), bool)
    for y in range(18, 35):                                                                   # walcowe światło dzwonu
        for x in range(12, 36):
            if tuple(i.a[y, x][:3]) in tuple(C[k] for k in TIN[:3]):
                m[y, x] = True
    u = (X - 23.5) / np.interp(Y, [17, 21, 29, 36], [4.5, 7.5, 8.5, 12.5])
    i.fill(m, TIN, np.digitize(u, [-.62, -.36, .22, .78]).choose([1, 3, 2, 1, 0]), False)
    i.rect(10, 35, 37, 37, TIN, np.where(X < 28, 2, 1))
    i.rect(23, 21, 24, 31, RED, 1, False)
    i.rect(20, 24, 27, 25, RED, 1, False)


def relic_mill(i):
    i.rect(6, 38, 34, 45, IRON)
    i.rect(3, 44, 38, 46, STEEL)
    i.rect(18, 4, 21, 16, STEEL, "cyl")
    i.ell(19.5, 31, 17, 7, IRON, 1)                                                           # kamień dolny
    i.rect(3, 26, 36, 31, IRON, "cyl")
    i.ell(19.5, 27, 17, 6, HOT, 1)
    i.rect(3, 17, 36, 23, IRON, "cyl")                                                        # kamień górny
    i.ell(19.5, 23, 17, 6, IRON, np.digitize(X, [5, 8, 14, 24]).choose([1, 3, 2, 1, 0]), y0=23)
    i.ell(19.5, 17, 17, 6, STEEL, np.where(((X - 20.5) / 17) ** 2 + ((Y - 18) / 6) ** 2 > 1, 2, 1))
    i.ell(19.5, 17, 6, 2.4, TIN, 2)
    i.rect(18, 9, 21, 17, STEEL, "cyl")
    i.path([(10, 9), (29, 5)], 4, BONE)                                                       # kość
    for x, y in ((9, 7), (10, 11), (29, 3), (30, 7)):
        i.ell(x, y, 2.3, 2.3, BONE, 2)
    i.path([(10, 9), (29, 5)], 3, BONE, False)
    i.gear(37, 31, 9.6, 8)


def coil(i, x0, y0, x1, y1, ramp=VOLT):
    for y in range(y0, y1, 3):
        i.rect(x0, y, x1, y + 1, ramp, np.where(X < (x0 + x1) / 2, 2, 1))


def fear_condenser(i):
    i.rect(2, 41, 45, 45, IRON)
    i.rect(4, 36, 43, 40, STEEL)
    i.ell(23.5, 38, 13, 2.2, HOT, 1)
    coil(i, 2, 15, 8, 35)
    coil(i, 39, 15, 45, 35)
    i.ell(5, 11, 3.6, 3.6, STEEL)
    i.ell(42, 11, 3.6, 3.6, STEEL)
    i.rect(9, 3, 38, 8, STEEL)
    for x in (12, 26):                                                                        # szklane ampuły
        i.rect(x + 2, 8, x + 7, 11, TIN)
        i.poly([(x, 12), (x + 9.5, 12), (x + 9.5, 23), (x + 5.5, 34), (x + 4, 34), (x, 23)], GLASS, 1)
        i.poly([(x + 1, 18), (x + 9, 18), (x + 9, 23), (x + 5.5, 32), (x + 4.5, 32), (x + 1, 23)], VOLT, 2, False)
        i.rect(x + 1, 18, x + 8, 18, BONE, 2, False)
        i.rect(x + 2, 14, x + 2, 24, BONE, 2, False)
    i.dots("volt-dark", (17, 26), (31, 26), (16, 29), (30, 29), (18, 22), (32, 22))


def sacred_light(i):
    i.rect(9, 43, 38, 46, IRON)
    i.rect(14, 39, 33, 42, STEEL)
    coil(i, 19, 33, 28, 38)
    for k in range(8):                                                                        # promienie
        a = math.tau * k / 8
        c, s = math.cos(a), math.sin(a)
        i.poly([(23.5 + 12 * c - 4.6 * s, 18 + 12 * s + 4.6 * c), (23.5 + 17.4 * c, 18 + 17.4 * s),
                (23.5 + 12 * c + 4.6 * s, 18 + 12 * s - 4.6 * c)], TIN, 2 if c + s < .5 else 1)
    i.ring(23.5, 18, 13.4, 10.2, TIN)
    i.ell(23.5, 18, 9.8, 9.8, VOLT, 2)                                                        # soczewka
    r = np.hypot(X - 23.5, Y - 18)
    i.fill((r > 6.2) & (r <= 7.4), VOLT, 1, False)
    i.ell(23.5, 18, 5.4, 5.4, BONE, 2, False)
    i.ell(23.5, 18, 2.4, 2.4, VOLT, 2, False)
    i.path([(17, 16), (21, 11.5)], 1.6, BONE, False, (2, 2, 2))


def sigil_projector(i):
    i.rect(5, 41, 34, 45, IRON)
    i.rect(9, 36, 30, 40, STEEL)
    i.rect(16, 26, 23, 35, IRON, "cyl")
    i.rect(3, 15, 9, 27, IRON, "box")                                                         # skrzynka z żarem
    i.rect(5, 18, 7, 24, VOLT, 2)
    i.poly([(9, 14), (17, 14), (28, 4), (28, 37), (17, 27), (9, 27)], IRON,
           np.digitize(Y, [10, 15, 20, 27]).choose([2, 3, 2, 1, 0]))
    i.rect(12, 13, 15, 28, VOLT, np.digitize(Y, [16, 20, 25]).choose([2, 3, 2, 1]))
    i.ell(33, 20, 12, 18, STEEL, np.where((X - 33) * 1.2 + (Y - 20) < -6, 3, np.where(X - 33 + Y - 20 > 9, 0, 1)))
    i.ell(33, 20, 9.6, 15.4, DARK, 0)
    d = ((X - 33) / 7.6) ** 2 + ((Y - 20) / 12) ** 2                                          # znak w tubie
    i.fill((d <= 1) & (d >= .55), VOLT, 2, False)
    i.rect(32, 12, 33, 28, GREEN, 2, False)
    i.rect(29, 17, 36, 18, GREEN, 2, False)
    i.ell(20, 38, 5.4, 5.4, TIN)
    i.ell(20, 38, 3.2, 3.2, VOLT, 2, False)


def penance_clock(i):
    i.gear(8, 25, 7.5, 8, off=.3)
    i.gear(39, 25, 7.5, 8, off=.3)
    i.rect(12, 20, 35, 42, IRON)
    i.rect(16, 27, 31, 41, DARK, 0)
    i.rect(9, 42, 38, 45, STEEL)
    i.rect(23, 26, 24, 34, TIN, 2, False)
    i.ell(23.5, 36, 4.2, 4.2, VOLT)
    i.rect(20, 1, 27, 3, VOLT)
    i.ring(23.5, 16, 13.5, 10, STEEL)
    i.ell(23.5, 16, 10.4, 10.4, BONE, np.digitize(X + Y, [44]).choose([2, 1]))
    for k in range(12):
        a = math.tau * k / 12
        x, y = 23.5 + 8.6 * math.cos(a), 16 + 8.6 * math.sin(a)
        i.dots("void", (int(round(x)), int(round(y))))
    i.path([(23, 16), (23, 10)], 1.6, DARK, False)
    i.path([(23, 16), (29, 12)], 1.6, HOT, False, (1, 1, 1))
    i.rect(22, 15, 24, 17, DARK, 0, False)


def resonance_cage(i):
    i.rect(4, 42, 43, 45, IRON)
    i.poly([(12, 42), (17, 34), (30, 34), (35, 42)], STEEL)
    for a in range(0, 360, 45):                                                               # nity obręczy
        i.ell(23.5 + 19 * math.cos(math.radians(a)), 21 + 18 * math.sin(math.radians(a)), 2.4, 2.4, STEEL)
    i.ring(23.5, 21, 18.5, 14.6, STEEL)
    i.path([(23.5, 6), (23.5, 10)], 2, TIN)
    i.poly([(15, 14), (23, 8), (24, 8), (32, 14)], TIN)                                       # klatka z żarem
    i.rect(16, 14, 31, 28, HOT, np.digitize(np.hypot(X - 23.5, (Y - 21) * .8), [2.6, 6.2]).choose([3, 1, 0]))
    for x in (16, 21, 26, 31):
        i.rect(x, 14, x, 28, DARK, 0, False)
    i.rect(16, 21, 31, 21, DARK, 0, False)
    i.rect(14, 29, 33, 31, TIN)


def mist_compressor(i):
    i.rect(2, 41, 45, 45, IRON)
    i.path([(17, 14), (17, 5), (38, 5), (38, 11)], 6, STEEL)
    i.rect(12, 12, 22, 15, TIN)
    i.ell(17, 28, 14.5, 13.5, IRON)
    i.ell(17, 29, 7, 7, TIN, 2)
    i.ell(17, 29, 5, 5, BONE, 2)
    i.path([(17, 29), (20, 26)], 1.5, HOT, False, (1, 1, 1))
    i.dots("void", (13, 29), (17, 25), (21, 29), (17, 30))
    i.rect(33, 10, 44, 13, STEEL)
    i.rect(34, 14, 43, 37, GLASS, 0)
    i.rect(34, 23, 43, 37, GREEN, 2, False)                                                    # mgła w cylindrze
    i.ell(36, 23, 2.4, 2.4, GREEN, 2, False)
    i.ell(41, 21, 2.6, 2.6, GREEN, 2, False)
    i.rect(41, 26, 43, 37, GREEN, 0, False)
    i.dots("grace", (38, 18), (36, 16))
    i.dots("grace-dark", (36, 34), (38, 31), (39, 35), (37, 28))
    i.rect(35, 16, 35, 32, BONE, 2, False)
    i.rect(33, 38, 44, 40, STEEL)


def soul_separator(i):
    i.rect(1, 42, 46, 45, IRON)
    i.rect(3, 23, 9, 41, IRON, "cyl")
    i.rect(38, 23, 44, 41, IRON, "cyl")
    i.ring(23.5, 23, 21, 14.4, IRON, y1=23)                                                   # łuk z runami
    i.poly([(20, 1), (28, 1), (26, 9), (22, 9)], TIN)
    i.rect(1, 22, 10, 25, STEEL)
    i.rect(37, 22, 46, 25, STEEL)
    for a in (-160, -132, -108, -72, -48, -20):
        x, y = 23.5 + 17.8 * math.cos(math.radians(a)), 23 + 17.8 * math.sin(math.radians(a))
        x, y = int(round(x)), int(round(y))
        i.dots("alarm", (x, y - 1), (x, y), (x, y + 1), (x + (1 if a < -90 else -1), y))
    for y in (29, 33, 37):
        i.dots("alarm", (6, y), (6, y + 1), (41, y), (41, y + 1))
    i.rect(14, 38, 33, 41, STEEL)
    ghost = [".....vvvvvv.....", "...vvggggggvv...", "..vgggggggggGv..", "..vgbgggggggGv..", ".vgbggggggggGGv.",
             ".vggvvggggvvgGv.", ".vggvvggggvvgGv.", ".vggvvggggvvgGv.", ".vggggggggggGGv.", ".vgggggvvgggGGv.",
             ".vgggggggggGGGv.", ".vgggggggggGGGv.", ".vggggggggGGGGv.", ".vggggggggGGGGv.", ".vgGvggGGvGGvGv.",
             "..vv.vGGv.vv.v..", "......vv........"]
    i.art(16, 18, ghost, {"v": "void", "g": "grace", "G": "grace-dark", "b": "bone"})


def ecto_still(i):
    i.rect(2, 43, 45, 46, IRON)
    i.path([(30, 30), (30, 6), (39, 6), (39, 12)], 5, STEEL)
    i.rect(34, 11, 44, 14, STEEL)
    i.rect(35, 15, 43, 38, RED, 2)                                                             # kolumna destylatu
    i.rect(35, 15, 43, 20, GLASS, 0, False)
    i.rect(35, 21, 43, 21, HOT, 1, False)
    i.rect(41, 22, 43, 38, RED, 1, False)
    i.rect(36, 17, 36, 34, BONE, 2, False)
    i.rect(34, 39, 44, 42, STEEL)
    i.ell(15, 40, 11, 3.5, HOT, 1)
    i.dots("bone", (10, 41), (15, 42), (19, 41))
    i.ell(16, 30, 13.5, 11, IRON)
    i.rect(2, 21, 30, 24, STEEL, "hcyl")
    puff = np.zeros((N, N), bool)                                                              # opar: trzy języki
    lo = puff.copy()
    for cx, amp, w, top in ((16, 3.6, 5.2, 1), (7, -1.6, 3., 9), (25, 1.8, 2.8, 8)):
        k = np.clip((20 - Y) / (20 - top), 0, 1)
        c = cx + amp * np.sin(k * 5.6) * (.5 + k * .6)
        half = w * (1 - k) ** .55 * (1 + .25 * np.sin(k * 9))
        m = (np.abs(X - c) <= half) & (Y <= 20) & (Y >= top)
        puff |= m
        lo |= m & (X - c > half * .35)
    i.fill(puff, GREEN, np.where(lo, 0, 2))
    i.dots("grace", (22, 4), (21, 5), (11, 7), (10, 6), (26, 5))
    i.ell(6, 28, 2.6, 2.6, TIN)
    i.ell(26, 28, 2.6, 2.6, TIN)


def seal_generator(i):
    i.rect(3, 41, 44, 45, IRON)
    i.rect(5, 15, 10, 40, IRON, "cyl")
    i.rect(37, 15, 42, 40, IRON, "cyl")
    i.rect(18, 1, 29, 4, TIN)
    i.rect(2, 5, 45, 15, STEEL)
    i.ell(23.5, 10, 4.6, 4.6, DARK, 0)
    i.ring(23.5, 10, 4.6, 3, ["alarm"] * 4, False)
    i.rect(23, 7, 24, 13, HOT, 1, False)
    i.rect(20, 9, 27, 10, HOT, 1, False)
    i.rect(17, 16, 30, 26, HOT, np.digitize(X, [19, 22, 27, 29]).choose([1, 3, 1, 1, 0]))      # rozżarzony trzon
    i.rect(14, 27, 33, 31, IRON, "box")
    i.ell(23.5, 38, 13, 4.6, RED, 1)                                                           # pieczęć
    d = ((X - 23.5) / 13) ** 2 + ((Y - 38) / 4.6) ** 2
    i.fill((d <= 1) & (d > .62), HOT, 1, False)
    i.rect(23, 34, 24, 42, HOT, 1, False)
    i.rect(13, 38, 34, 38, HOT, 1, False)


def cleansing_furnace(i):
    i.path([(4, 45), (4, 4), (16, 4)], 3, STEEL)                                               # żuraw z tyglem
    i.path([(13, 4), (13, 15)], 1.2, TIN)
    i.rect(22, 2, 35, 5, STEEL)
    i.rect(24, 6, 33, 16, IRON, "cyl")
    i.ell(28.5, 33, 16.5, 19, IRON, "sph", y1=45)
    i.rect(16, 24, 41, 24, DARK, 0, False)
    for x, y in ((22, 19), (30, 20), (36, 21)):
        i.rect(x, y, x, y + 3, DARK, 0, False)
    i.ell(28.5, 36, 9.6, 9.6, STEEL, np.where(X + Y < 62, 3, 1), y1=45)
    i.rect(19, 36, 38, 45, STEEL, np.where(X < 28, 2, 1), False)
    i.ell(28.5, 36, 7, 7, RED, 2, y1=45)
    i.rect(22, 36, 35, 45, RED, 2, False)
    i.poly([(23, 45.5), (23, 37), (26, 40), (28, 32), (31, 38), (34, 36), (34, 45.5)], HOT, 1, False)
    i.poly([(26, 45.5), (28, 39), (30, 42), (31.5, 45.5)], BONE, 2, False)
    i.rect(12, 45, 45, 46, STEEL)
    i.ell(13, 17, 4.6, 5, IRON, "sph", y0=17)
    i.rect(8, 15, 18, 17, HOT, 1)


def curse_splitter(i):
    i.rect(3, 1, 44, 27, STEEL)
    i.rect(6, 4, 41, 24, DARK, 3)
    for x, y in ((11, 8), (23, 19), (35, 12)):                                                # trzy dźwignie
        i.rect(x - 2, 6, x + 3, 22, STEEL, 1)
        i.rect(x, 7, x + 1, 21, DARK, 0, False)
        i.path([(x + .5, 14), (x + .5, y)], 2.2, BONE, True, (1, 1, 0))
        i.ell(x + .5, y, 3.1, 3.1, HOT, np.where(X - x + Y - y > 1, 0, 1))
        i.dots("bone", (x - 1, y - 1))
    for x, lv in ((2, 38), (18, 34), (34, 40)):                                                # trzy słoje
        i.rect(x + 4, 28, x + 7, 30, TIN)
        i.rect(x, 32, x + 11, 45, GLASS, 1)
        i.rect(x, lv, x + 11, 45, RED, 2, False)
        i.rect(x, lv, x + 11, lv, HOT, 1, False)
        i.rect(x + 9, lv + 1, x + 11, 45, RED, 1, False)
        i.rect(x + 1, 34, x + 1, 42, BONE, 2, False)
        i.rect(x + 1, 30, x + 10, 32, STEEL)


def sin_archive(i):
    for k in range(14):                                                                        # wachlarz kart sortera
        a = math.tau * k / 14 + .1
        c, s = math.cos(a), math.sin(a)
        i.path([(35 + 6 * c, 21 + 6 * s), (35 + 10 * c, 21 + 10 * s)], 3, BONE, True, (2, 2, 1))
    i.gear(35, 21, 6.6, 8, hole=1.8)
    i.poly([(2, 9), (13, 1), (15, 1), (26, 9)], STEEL)
    i.rect(1, 8, 26, 11, STEEL)
    i.rect(3, 12, 24, 43, IRON)
    for y in (14, 24, 34):                                                                     # szuflady
        i.rect(5, y, 22, y + 7, TIN, "box")
        i.rect(10, y + 2, 17, y + 5, BONE, 2)
        i.rect(12, y + 3, 15, y + 3, RED, 1, False)
    i.poly([(28, 45), (32, 35), (38, 35), (42, 45)], IRON)
    i.rect(1, 43, 45, 46, STEEL)


def preview(icons, path):
    st = Image.open(ROOT / "assets/ui/side_panel/v6/tabs/tab-stones.png").convert("RGBA").crop((0, 0, 88, 129))
    a = np.asarray(st)
    tile = Image.fromarray(np.vstack([a[:72], a[113:129]]))                                    # 88×88: góra + dół tabliczki
    bg = Image.new("RGB", (1520, 1960), C["void"])
    for k, ic in enumerate(icons):
        t = tile.copy()
        t.alpha_composite(ic, (20, 20))
        bg.paste(t, (8 + k * 94, 12), t)
        b = t.resize((352, 352), 0)
        bg.paste(b, (20 + k % 4 * 372, 120 + k // 4 * 372), b)
    floor = Image.new("RGB", (16 * 94, 70), C["panel"])
    for k, ic in enumerate(icons):
        floor.paste(ic, (20 + k * 94, 11), ic)
    bg.paste(floor, (8, 1640))
    old = ["horn_crusher", "iron_maiden", "acid_vat", "great_wheel", "key_chest", "sand_cage"]
    for k, n in enumerate(old[1:]):                                                            # dzisiejsze ikony obok
        im = Image.open(ROOT / f"assets/ui/machines/icons/icon_machine_{n}.png").convert("RGBA")
        bg.paste(im, (20 + k * 140, 1730), im)
        b = icons[k * 3].resize((144, 144), 0)
        bg.paste(b, (740 + k * 150, 1722), b)
    bg.save(path)


if __name__ == "__main__":
    ids = sum(FAMILIES.values(), [])
    sheet, icons = Image.new("RGBA", (N * 4, N * 4)), []
    for k, n in enumerate(ids):
        ico = Icon()
        globals()[n](ico)
        im = Image.fromarray(ico.a)
        im.save(OUT / f"icons_traps_{n}.png", optimize=True)
        sheet.paste(im, (k % 4 * N, k // 4 * N))
        icons.append(im)
        e = ico.a
        ok = {tuple(C["void"]), (0, 0, 0)}
        for side in (e[0], e[-1], e[:, 0], e[:, -1]):                                          # brzeg pliku = tylko kontur
            if any(tuple(p[:3]) not in ok for p in side.tolist() if p[3]):
                print("ucięty kontur:", n)
                break
    sheet.save(OUT / "icons_traps.png", optimize=True)
    a = np.asarray(sheet)
    assert {tuple(c) for c in a[a[..., 3] > 0][:, :3].tolist()} <= set(C.values()) and set(np.unique(a[..., 3])) <= {0, 255}
    if len(sys.argv) > 1:
        preview(icons, sys.argv[1])
