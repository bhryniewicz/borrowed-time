#!/usr/bin/env python3
"""Tykacz (victim_timebomb) – przygarbiony demon z ładunkiem i tarczą zegara na plecach (26.12.2026, wersja wstępna).

Uruchom:  python3 art/v3/gen_creature_timebomb.py [--preview DIR]
  → assets/sprites/v3/cellar/victim_timebomb.png   sprite (stopy przy dole płótna)
  → assets/anim/victim/victim_timebomb_idle.png    pętla stania 12 kl.: oddech jak u reszty stworów (pole przesunięć
                                                   z art/anim_v3/src/victim_idle.py) + skok wskazówki i lampka
  → assets/anim/victim/victim_timebomb_death.png   śmierć 9 kl.: tarcza błyska, wybuch, cyfry i piasek czasu ulatują
  → assets/anim/victim/timebomb.tres               SpriteFrames obu animacji
Malowane od zera w technice demonów rang z arkusza autora (przygaszony fiolet i karmazyn, światło z góry-lewej,
poszarpana twarda krawędź, przerywany czarny obrys); pikseli arkusza nie używa.
"""
from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "art/anim_v3/src"))
import victim_idle  # noqa: E402

W, H, S = 200, 216, 4
SKIN, SKIN_L, SKIN_D = (65, 40, 57), (80, 53, 67), (43, 25, 44)
RED, HORN = (76, 18, 42), (94, 26, 50)
IRON, IRON_L, LEATHER = (60, 56, 68), (96, 90, 102), (52, 30, 32)
BONE, INK, ALARM, HOT = (188, 162, 154), (8, 6, 9), (212, 38, 44), (255, 226, 206)
DIAL = (69.0, 80.0)
R_DIAL = 28.0
FPS_IDLE, FPS_DEATH, N = 6, 12, 12
DEATH_N, DW, DH = 9, 320, 300  # kadr śmierci: szerszy, stopy w tym samym miejscu (patrz OFF)
OFF = (60, 78)  # lewy górny róg sprite'a w kadrze śmierci


class Canvas:
    def __init__(self, seed: int = 7) -> None:
        self.rgb = np.zeros((H * S, W * S, 3), np.float32)
        self.a = np.zeros((H * S, W * S), np.uint8)
        rng = np.random.default_rng(seed)
        big = cv2.resize(rng.normal(0, 1, (27, 25)).astype(np.float32), (W * S, H * S), interpolation=cv2.INTER_CUBIC)
        mid = cv2.resize(rng.normal(0, 1, (108, 100)).astype(np.float32), (W * S, H * S), interpolation=cv2.INTER_CUBIC)
        self.noise = big * 0.045 + mid * 0.03

    def empty(self) -> np.ndarray:
        return np.zeros((H * S, W * S), np.uint8)

    def limb(self, pts) -> np.ndarray:
        """Łańcuch zwężanych kapsuł: (x, y, promień)."""
        m = self.empty()
        for x, y, r in pts:
            cv2.circle(m, (int(x * S), int(y * S)), int(r * S), 255, -1)
        for (x0, y0, r0), (x1, y1, r1) in zip(pts, pts[1:]):
            d = math.hypot(x1 - x0, y1 - y0) or 1.0
            nx, ny = -(y1 - y0) / d, (x1 - x0) / d
            q = [(x0 + nx * r0, y0 + ny * r0), (x1 + nx * r1, y1 + ny * r1),
                 (x1 - nx * r1, y1 - ny * r1), (x0 - nx * r0, y0 - ny * r0)]
            cv2.fillPoly(m, [np.int32(np.array(q) * S)], 255)
        return m

    def poly(self, pts) -> np.ndarray:
        m = self.empty()
        cv2.fillPoly(m, [np.int32(np.array(pts, float) * S)], 255)
        return m

    def ell(self, x, y, rx, ry, ang=0.0) -> np.ndarray:
        m = self.empty()
        cv2.ellipse(m, (int(x * S), int(y * S)), (int(rx * S), int(ry * S)), ang, 0, 360, 255, -1)
        return m

    def paint(self, m, col, vol=1.0, edge=1.3, shine=0.0) -> None:
        """Plama z bryłą: jasność z pochyłości (światło z góry-lewej), chłodny cień, obrys tuszem pod spodem."""
        if edge > 0:
            k = int(edge * S) * 2 + 1
            rim = cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (k, k)))
            rim = np.roll(rim, (S // 2, S // 2), (0, 1))  # tusz mocniejszy od dołu i prawej, miejscami urwany
            on = (rim > 0) & ((self.a > 0) | (self.noise > -0.03))
            self.rgb[on] = INK
            self.a[on] = 255
        d = cv2.distanceTransform(m, cv2.DIST_L2, 5) / S
        r = max(1.0, float(d.max()))
        hgt = np.sqrt(np.clip(r * r - (r - d) ** 2, 0, None)).astype(np.float32)
        hgt = cv2.GaussianBlur(hgt, (0, 0), 1.6 * S)
        gy, gx = np.gradient(hgt * S)
        nz = 1.0 / np.sqrt(gx * gx + gy * gy + 1.0)
        lam = (gx * 0.55 + gy * 0.75) * nz * 1.0 + nz * 0.45
        # płaty tonu o rwanych brzegach jak w arkuszu, nie gładki render
        lam = np.round((lam - 0.42 + self.noise * 1.5) * 4) / 4 * 0.8 + (lam - 0.42) * 0.2
        k = 1.0 + vol * 0.40 * lam + self.noise * 1.2
        c = np.array(col, np.float32)[None, None] * np.clip(k, 0.35, 1.5)[..., None]
        sh = np.clip(1.0 - k, 0, 0.6)[..., None]
        c = c * (1 - sh * 0.5) + np.array((26, 14, 34), np.float32) * sh * 0.5
        if shine:
            c += np.clip(lam - 0.18, 0, 1)[..., None] * 255 * shine
        on = m > 0
        self.rgb[on] = c[on]
        self.a[on] = 255

    def flat(self, m, col, k=1.0) -> None:
        on = (m > 0) & (self.a > 0)
        self.rgb[on] = self.rgb[on] * (1 - k) + np.array(col, np.float32) * k

    def line(self, p, q, w, col, k=1.0) -> None:
        m = self.empty()
        cv2.line(m, (int(p[0] * S), int(p[1] * S)), (int(q[0] * S), int(q[1] * S)), 255, max(1, int(w * S)), cv2.LINE_8)
        self.flat(m, col, k)

    def out(self) -> np.ndarray:
        """Do rozmiaru pliku: twarda, lekko poszarpana krawędź (alfa 0/255) i drobne ziarno jak w arkuszu."""
        rng = np.random.default_rng(3)
        yy, xx = np.mgrid[0:H * S, 0:W * S].astype(np.float32)
        wob = [cv2.resize(rng.normal(0, 1, (H // 3, W // 3)).astype(np.float32), (W * S, H * S)) * 0.6 * S for _ in "xy"]
        calm = np.clip((np.hypot(xx / S - DIAL[0], yy / S - DIAL[1]) - 36) / 6, 0, 1)  # tarcza zostaje równa
        mx, my = xx + wob[0] * calm, yy + wob[1] * calm
        self.a = cv2.remap(self.a, mx, my, cv2.INTER_NEAREST)
        self.rgb = cv2.remap(self.rgb, mx, my, cv2.INTER_NEAREST)
        a = cv2.resize(self.a, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
        pre = cv2.resize(self.rgb * (self.a[..., None] > 0), (W, H), interpolation=cv2.INTER_AREA)
        rgb = pre / np.maximum(a, 0.05)[..., None]
        jag = np.kron(rng.uniform(-0.28, 0.28, (H // 2, W // 2)), np.ones((2, 2)))
        rgb += rng.normal(0, 1.6, (H, W, 1))
        al = np.where(a > 0.5 + jag, 255, 0)
        return np.dstack([np.clip(rgb, 0, 255), al]).astype(np.uint8)


def hand(c: Canvas, x, y, fingers, r=6.0, col=SKIN) -> None:
    for pts in fingers:
        c.paint(c.limb(pts), col, edge=1.0)
        fx, fy, _ = pts[-1]
        c.flat(c.ell(fx, fy, 1.7, 1.9), (150, 112, 116))
    c.paint(c.ell(x, y, r, r * 1.1), col, edge=0)


def foot(c: Canvas, x, y, col) -> None:
    c.paint(c.poly([(x - 9, y - 12), (x + 4, y - 14), (x + 15, y - 6), (x + 17, y), (x - 11, y)]), col)
    for i in range(4):
        c.flat(c.ell(x - 5 + i * 6.5, y - 2, 2.4, 2.4), (142, 104, 110))


def sprite(hand_deg=-60.0, lamp=1.0, hot=0.0) -> np.ndarray:
    c = Canvas()
    # ogon
    c.paint(c.limb([(84, 146, 7), (62, 158, 5), (47, 174, 3.6), (43, 191, 2.6), (51, 200, 2)]), SKIN_D)
    c.paint(c.poly([(48, 197), (62, 196), (56, 206)]), RED, edge=1)
    # dalsza ręka i noga
    c.paint(c.limb([(140, 98, 11), (160, 122, 8), (167, 148, 6.5)]), SKIN_D)
    hand(c, 168, 155, [[(170, 158, 3), (178, 166, 2.6), (177, 176, 1.8)], [(168, 160, 3), (171, 172, 2.6), (167, 181, 1.8)],
                       [(164, 158, 3), (161, 170, 2.6), (157, 177, 1.8)]], 7, SKIN_D)
    c.paint(c.limb([(114, 146, 15), (138, 166, 12), (135, 196, 7)]), (56, 34, 52))
    c.paint(c.ell(139, 165, 8, 8), (72, 45, 60), edge=0)
    foot(c, 137, 211, (62, 38, 54))
    # zbiorniki ładunku za plecami
    for i, (x, y) in enumerate([(94, 96), (74, 86), (55, 78)]):
        p, q = (x - 17, y + 34), (x + 15, y - 30)
        c.paint(c.limb([(*p, 12), (*q, 12)]), (74, 24, 34) if i != 1 else (86, 28, 38), vol=1.2, shine=0.12)
        for t in (0.02, 0.98):
            cx, cy = p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t
            c.paint(c.ell(cx, cy, 13, 5.5, 27), IRON, vol=1.2, edge=0.8, shine=0.12)
    # tułów: garb, pierś, brzuch
    c.paint(c.limb([(100, 143, 19), (108, 120, 24), (124, 98, 25), (138, 86, 17)]), SKIN)
    c.paint(c.ell(132, 108, 17, 14, -40), (68, 41, 58), edge=0)
    for i in range(3):
        c.line((112 + i * 3, 135 - i * 8), (127 + i * 3, 132 - i * 8), 1.2, SKIN_D, 0.7)
    c.flat(c.poly([(128, 78), (140, 84), (140, 112), (133, 124), (130, 104)]), RED, 0.35)
    # bliższa noga
    c.paint(c.limb([(94, 146, 18), (86, 176, 13), (74, 196, 7.5)]), SKIN)
    c.paint(c.ell(84, 177, 9.5, 9, 20), SKIN_L, edge=0)
    foot(c, 72, 211, SKIN_L)
    # przepaska
    c.paint(c.poly([(80, 134), (124, 142), (126, 152), (120, 164), (118, 182), (113, 171), (109, 190), (104, 172),
                    (99, 180), (96, 160), (78, 148)]), RED)
    c.line((108, 148), (109, 182), 1.4, (50, 12, 30), 0.8)
    c.paint(c.limb([(80, 138, 3.4), (102, 143, 3.6), (126, 143, 3.4)]), LEATHER, edge=1)
    c.paint(c.ell(114, 144, 5, 5), (150, 118, 116), edge=1.2)
    # szyja, głowa, rogi
    c.paint(c.limb([(138, 86, 14), (153, 80, 11)]), SKIN_D)
    c.paint(c.limb([(171, 62, 6), (181, 57, 5.2), (187, 47, 3.4), (185, 36, 1.4)]), HORN)
    c.paint(c.poly([(147, 66), (152, 57), (164, 54), (174, 58), (178, 67), (175, 77), (177, 90), (172, 99), (161, 100),
                    (157, 91), (149, 84)]), SKIN_L, vol=0.8)
    c.paint(c.limb([(153, 62, 7), (142, 57, 6), (135, 47, 4), (136, 35, 1.5)]), HORN)
    c.flat(c.ell(166, 74, 6, 4, 24), INK)
    c.flat(c.ell(164.6, 74, 2.0, 1.6), ALARM)
    c.line((158, 66), (172, 73), 2.4, SKIN_D, 0.9)
    c.flat(c.ell(175, 86, 1.8, 2.4), INK)
    c.flat(c.poly([(160, 93), (175, 91), (173, 95), (161, 97)]), INK)
    for i in range(4):
        c.flat(c.poly([(162 + i * 3, 92.5), (164.4 + i * 3, 92), (163.4 + i * 3, 96)]), (168, 134, 132))
    # pasy ładunku przez bark i pierś
    for pts in ([(86, 62), (112, 74), (131, 92), (138, 112), (126, 129), (104, 128)],):
        c.paint(c.limb([(x, y, 4.2) for x, y in pts]), LEATHER, vol=0.7, edge=1.1)
        for x, y in pts[1:5]:
            c.flat(c.ell(x, y, 1.4, 1.4), IRON_L)
    c.paint(c.poly([(131, 95), (142, 97), (142, 108), (131, 107)]), IRON_L, edge=1.1)
    c.flat(c.poly([(134, 98.5), (139, 99.5), (139, 104.5), (134, 104)]), LEATHER)
    # bliższa ręka podpiera ciężar
    c.paint(c.limb([(119, 100, 15), (112, 126, 10.5), (131, 150, 8)]), SKIN)
    c.paint(c.ell(118, 99, 14, 13), SKIN_L, edge=0)
    c.flat(c.ell(114, 94, 3, 2, -30), (128, 92, 100), 0.6)
    c.paint(c.ell(111, 126, 7, 7), SKIN_L, edge=0)
    hand(c, 135, 157, [[(139, 159, 3.4), (149, 166, 2.8), (150, 176, 1.8)], [(136, 162, 3.4), (142, 174, 2.8), (139, 183, 1.8)],
                       [(131, 161, 3.4), (131, 174, 2.8), (127, 182, 1.8)]], 8.5, SKIN)
    clock(c, hand_deg, lamp, hot)
    return c.out()


def clock(c: Canvas, deg: float, lamp: float, hot: float) -> None:
    x, y = DIAL
    # obejma, dzwonki i młoteczek
    c.paint(c.limb([(x - 30, y + 26, 4), (x + 24, y + 34, 4)]), LEATHER, vol=0.7, edge=1.1)
    for a in (-122, -62):
        bx, by = x + math.cos(math.radians(a)) * 37, y + math.sin(math.radians(a)) * 37
        c.paint(c.limb([(x, y, 3), (bx, by, 3)]), IRON)
        dome = c.ell(bx, by, 11, 8, a + 90)
        c.paint(dome, (112, 34, 40), vol=1.3, edge=1.3, shine=0.2)
    hx, hy = x + math.cos(math.radians(-92)) * 42, y + math.sin(math.radians(-92)) * 42
    c.paint(c.limb([(x, y - 26, 1.6), (hx, hy, 1.6)]), IRON_L, edge=1)
    c.paint(c.ell(hx, hy, 4, 3), IRON_L, edge=1)
    # przewody do zbiorników
    for pts in ([(x + 22, y + 14), (x + 36, y + 24), (x + 28, y + 40)], [(x - 20, y + 18), (x - 32, y + 24), (x - 28, y + 40)]):
        c.paint(c.limb([(px, py, 2) for px, py in pts]), (150, 30, 38), edge=0.9)
    # tarcza
    c.paint(c.ell(x, y, R_DIAL + 4, R_DIAL + 4), IRON, vol=1.2, edge=1.6, shine=0.15)
    c.flat(c.ell(x, y, R_DIAL + 0.6, R_DIAL + 0.6), tuple(int(v * 0.8 + 40 * hot) for v in ALARM))
    face = tuple(BONE[i] * (1 - hot) + HOT[i] * hot for i in range(3))
    c.flat(c.ell(x, y, R_DIAL - 2.6, R_DIAL - 2.6), (92, 70, 74))
    c.flat(c.ell(x + 0.9, y + 1.2, R_DIAL - 3.8, R_DIAL - 3.8), face)
    if hot < 0.5:
        c.flat(c.ell(x + 9, y + 13, 9, 6, -30), (176, 146, 142), 0.5)  # zabrudzenie
        c.flat(c.ell(x - 12, y + 8, 4, 7, 20), (166, 128, 126), 0.35)
    for i in range(12):
        a = math.radians(i * 30 - 90)
        r0 = 16.5 if i % 3 == 0 else 19.5
        c.line((x + math.cos(a) * r0, y + math.sin(a) * r0), (x + math.cos(a) * 22.5, y + math.sin(a) * 22.5),
               3.4 if i % 3 == 0 else 2.0, INK)
    wedge = [(x, y)] + [(x + math.cos(math.radians(a)) * 15, y + math.sin(math.radians(a)) * 15)
                        for a in np.linspace(deg, -90, 12)]
    c.flat(c.poly(wedge), ALARM, 0.85)
    c.line((x, y), (x, y - 17), 3.4, INK)
    a = math.radians(deg)
    c.line((x, y), (x + math.cos(a) * 21, y + math.sin(a) * 21), 3.0, ALARM if hot < 0.5 else INK)
    c.flat(c.ell(x, y, 3.6, 3.6), INK)
    # lampka
    lx, ly = x + 25, y - 25
    c.paint(c.ell(lx, ly, 5.4, 5.4), IRON, edge=1.2)
    c.flat(c.ell(lx, ly, 3.9, 3.9), tuple(ALARM[i] * lamp + (70, 16, 24)[i] * (1 - lamp) for i in range(3)))
    if lamp > 0.6:
        c.flat(c.ell(lx - 1, ly - 1, 1.5, 1.5), HOT)


def idle_frames() -> list[Image.Image]:
    """Oddech z generatora stworów na klatce k + skok wskazówki co 2 klatki (powrót w pętli = pół sekundy ticku)."""
    tmp = Path(PREVIEW or "/tmp") / "_tb.png"
    out = []
    ch = {"id": "victim_timebomb", "src": str(tmp), "chest": 0.44, "hip": 0.62, "amp": 4, "fps": FPS_IDLE,
          "profile": [0, 0.5, 1, 1, 0.5, 0, 0, 0.5, 1, 1, 0.5, 0], "durations": [2] * N}
    tick = [0, 6, 6, 0, 6, 6, 0, 6, 6, 0, 6, 6]  # wskazówka drga jak zacięty zegar
    for k in range(N):
        Image.fromarray(sprite(-60.0 + tick[k], 1.0 if k % 3 == 0 else 0.15), "RGBA").save(tmp)
        out.append(victim_idle.build_frames(ch, {})[0][k])
    tmp.unlink()
    return out


def death_frames() -> list[Image.Image]:
    """Wybuch: 0–1 tarcza błyska, 2 sylwetka w ogniu, 3–4 kula ognia, 5–8 dym, odłamki, kreski tarczy i piasek w górę."""
    rng = np.random.default_rng(11)
    cx, cy = OFF[0] + DIAL[0], OFF[1] + DIAL[1]
    mx, my = cx + 18, cy + 20  # środek ognia: tarcza i kark
    yy, xx = np.mgrid[0:DH, 0:DW].astype(np.float32)
    lump = cv2.resize(rng.normal(0, 1, (15, 16)).astype(np.float32), (DW, DH), interpolation=cv2.INTER_CUBIC)
    fine = cv2.resize(rng.normal(0, 1, (60, 64)).astype(np.float32), (DW, DH), interpolation=cv2.INTER_CUBIC)
    dist = np.hypot(xx - mx, (yy - my) * 1.05) + lump * 9 + fine * 4
    body = np.zeros((DH, DW, 4), np.uint8)
    base = sprite()
    body[OFF[1]:OFF[1] + H, OFF[0]:OFF[0] + W] = base
    bits = [(rng.uniform(0, math.tau), rng.uniform(0.55, 1.15), rng.uniform(2.5, 7), int(rng.integers(0, 4)))
            for _ in range(46)]
    out = []
    for k in range(DEATH_N):
        f = np.zeros((DH, DW, 4), np.uint8)
        if k < 2:
            f[OFF[1]:OFF[1] + H, OFF[0]:OFF[0] + W] = sprite(-90.0, 1.0, 0.45 if k == 0 else 1.0)
            if k == 1:
                rays(f, cx, cy, 34, 58, 12, HOT)
        elif k == 2:
            f[:] = body
            on = f[..., 3] > 0
            lum = f[..., :3].mean(axis=2) / 90.0
            f[on, :3] = np.clip(np.array(ALARM) * (0.45 + 0.6 * lum[on])[:, None], 0, 255).astype(np.uint8)
            blot(f, dist, 40, [(1.0, ALARM), (0.78, (240, 128, 92)), (0.6, HOT)])
            rays(f, cx, cy, 44, 84, 16, HOT)
        else:
            t = (k - 3) / (DEATH_N - 4)  # 0..1
            if k == 3:
                f[:] = body
                hold = f[..., 3] > 0
                f[hold, :3] = INK
                blot(f, dist, 78, [(1.0, (96, 20, 40)), (0.9, ALARM), (0.7, (240, 128, 92)), (0.5, HOT)])
                rays(f, mx, my, 80, 128, 18, ALARM)
            elif k == 4:
                blot(f, dist, 96, [(1.0, (44, 24, 42)), (0.86, (112, 24, 44)), (0.62, ALARM), (0.4, (240, 128, 92))])
            else:
                hole = {5: 0.45, 6: 0.72, 7: 0.9, 8: 1.02}[k]
                smoke(f, dist + (yy - my) * 0.10, 100 + (k - 5) * 3, hole, lump + fine * 0.8, k, yy)
            for ang, sp, r, kind in bits:  # odłamki: metal, skóra, karmazyn, kość
                d = 30 + sp * (58 + 72 * t)
                px, py = mx + math.cos(ang) * d, my + math.sin(ang) * d * 0.8 + 62 * t * t
                rr = r * (1 - 0.55 * t)
                if k == 8 and kind == 1 or py > DH - 3:
                    py = min(py, DH - 4)
                chunk(f, px, py, rr, ang + t * 5, [IRON_L, SKIN, (112, 28, 44), BONE][kind])
            if k >= 4:  # tarcza rozlatuje się na kreski godzin, które lecą w górę – zabrany czas
                for i in range(12):
                    a = i * math.tau / 12 - math.pi / 2
                    d = 36 + 46 * t
                    chunk(f, cx + 12 + math.cos(a) * d, cy + math.sin(a) * d * 0.8 - 34 * t, 5.5 - 2.8 * t, a, ALARM, 0.42)
        out.append(Image.fromarray(f, "RGBA"))
    return out


def blot(f, dist, r, rings) -> None:
    for k, col in rings:
        on = dist < r * k
        f[on, :3] = col
        f[on, 3] = 255


def smoke(f, dist, r, hole, tex, k, yy) -> None:
    on = (dist < r) & (dist > r * hole - 18 + tex * 13) & (tex > -1.2 + (k - 5) * 0.62)
    shade = np.clip(0.55 + tex * 0.16 + (180 - yy) / 700, 0.3, 1.1)
    col = np.array((84, 58, 82) if k > 5 else (102, 50, 68), np.float32)
    f[on, :3] = np.clip(col * shade[on][:, None], 0, 255).astype(np.uint8)
    f[on, 3] = 255


def rays(f, x, y, r0, r1, n, col) -> None:
    im = f.copy()
    for i in range(n):
        a = i * math.tau / n + 0.13
        ln = r1 if i % 2 == 0 else r0 + (r1 - r0) * 0.55
        w = 0.045
        p = [(x + math.cos(a - w) * r0, y + math.sin(a - w) * r0), (x + math.cos(a + w) * r0, y + math.sin(a + w) * r0),
             (x + math.cos(a) * ln, y + math.sin(a) * ln)]
        cv2.fillPoly(im, [np.int32(p)], (*col, 255))
    f[:] = im


def chunk(f, x, y, r, a, col, thin=0.75) -> None:
    pts = [(x + math.cos(a + b) * r * q, y + math.sin(a + b) * r * q)
           for b, q in ((0, 1.2), (math.pi / 2, thin), (math.pi, 1.0), (math.pi * 1.5, thin))]
    im = f.copy()
    cv2.fillPoly(im, [np.int32([(px + 1, py + 1) for px, py in pts])], (*INK, 255))
    cv2.fillPoly(im, [np.int32(pts)], (*[int(v) for v in col], 255))
    f[:] = im


def strip(frames: list[Image.Image], path: Path) -> None:
    w, h = frames[0].size
    s = Image.new("RGBA", (w * len(frames), h))
    for i, fr in enumerate(frames):
        s.paste(fr, (i * w, 0))
    s.save(path)


def main() -> None:
    base = sprite()
    Image.fromarray(base, "RGBA").save(ROOT / "assets/sprites/v3/cellar/victim_timebomb.png")
    if PREVIEW and FAST:
        return
    idle, death = idle_frames(), death_frames()
    assert np.array_equal(np.asarray(idle[0]), base), "klatka 0 ≠ sprite statyczny"
    out = "assets/anim/victim/"
    strip(idle, ROOT / out / "victim_timebomb_idle.png")
    strip(death, ROOT / out / "victim_timebomb_death.png")
    tres = ROOT / out / "timebomb.tres"
    victim_idle.anim_name = lambda cid: cid
    victim_idle.write_tres(tres, [
        ("timebomb_idle", out + "victim_timebomb_idle.png", {"n": N, "size": [W, H], "durations": [2] * N, "fps": FPS_IDLE}),
        ("timebomb_death", out + "victim_timebomb_death.png",
         {"n": DEATH_N, "size": [DW, DH], "durations": [1] * DEATH_N, "fps": FPS_DEATH})])
    txt = tres.read_text(encoding="utf-8")
    tres.write_text(txt.replace('"loop": true,\n"name": &"timebomb_death"', '"loop": false,\n"name": &"timebomb_death"'),
                    encoding="utf-8")
    if PREVIEW:
        for n, fr in (("idle", idle), ("death", death)):
            w, h = fr[0].size
            cols = 5
            s = Image.new("RGB", (w * cols, h * math.ceil(len(fr) / cols)), (40, 38, 48))
            for i, im in enumerate(fr):
                s.paste(im, (i % cols * w, i // cols * h), im)
            s.save(Path(PREVIEW) / f"{n}.png")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview")
    ap.add_argument("--fast", action="store_true", help="tylko sprite")
    ns = ap.parse_args()
    PREVIEW, FAST = ns.preview, ns.fast
    main()
