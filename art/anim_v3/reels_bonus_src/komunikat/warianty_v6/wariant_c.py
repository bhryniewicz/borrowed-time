#!/usr/bin/env python3
"""Wariant C „Cut-in + karta” (v6, 18.12.2026) – podgląd, nic nie trafia do gry.

Cięcie światła przecina pole na ukos, otwiera się ciemny pas cut-in (linie pędu płyną w nim w stronę wajchy), z lewej
wlatuje wirująca Karta Wyroku (XIII) i wbija się w pas – promienie krwi zza karty, bryzg; po prawej napis PRÓBA
uderza z rozszczepionym echem, OSTATECZNA wjeżdża od strony panelu, pod pasem tabliczka „CIĄGNIJ WAJCHĘ”.
Pętla: płynące linie, kapanie z dolnej krawędzi pasa, żar, dym. Wyjście: drugie cięcie i pas zatrzaskuje się w kreskę.
Uruchom: python3 wariant_c.py
"""
import math

import numpy as np

from common import (title_tint, CX, P, Frame, Particles, Sprite, TEXT, chevron_sprite, cl, drip, full_mask, grow, i_back, i_cubic,
                    o_back, o_cubic, o_quint, plaque_sprite, poly_mask, run, seg, skull_eyes, speed_lines, spring,
                    ss_sprite, swept, title_sprite, to_f, xform)
from wariant_a import FRONT
import cv2

BAND_C = (700, 452)
BL, BH, TILT = 960, 210, -6.0
CARD_C = (372, 440)
CARD_S = 0.82
TITLE_C = (800, 470)
SMALL_C = (760, 372)
SUB_C = (850, 612)


def build_band(s, q):
    hw, hh = BL / 2 * q, BH / 2 * q
    sk = 40 * q
    rng = np.random.default_rng(3)
    top = [(-hw + sk + (2 * hw) * i / 24, -hh + (rng.uniform(-6, 2) * q if 0 < i < 24 else 0)) for i in range(25)]
    bot = [(hw - sk - (2 * hw) * i / 24, hh + (rng.uniform(-2, 7) * q if 0 < i < 24 else 0)) for i in range(25)]
    shp = top + bot
    m = poly_mask(s.a.shape, shp, s.ax, s.ay)
    s.over(grow(m, 6 * q), P["ink"])
    s.over(m, s.grad_y("void-deep", "scab-deep", -hh, hh))
    st = poly_mask(s.a.shape, [(x, y + 0) for x, y in top] + [(x, -hh + 12 * q) for x, y in reversed(top)], s.ax, s.ay)
    s.over(st * m, P["blood"])
    sb = poly_mask(s.a.shape, [(x, hh - 16 * q) for x, y in reversed(bot)] + [(x, y) for x, y in bot], s.ax, s.ay)
    s.over(sb * m, s.grad_y("blood", "scab", hh - 16 * q, hh))
    s.line([(x, -hh + 14 * q) for x, y in top[1:-1]], 2 * q, P["bone-shade"])
    s.line([(x, hh - 18 * q) for x, y in bot[1:-1]], 2 * q, P["scab"])


BAND = ss_sprite(build_band, BL + 120, BH + 60)
CHEV = chevron_sprite(16)
SPR = {}
for lang in ("pl", "en"):
    SPR[lang] = dict(small=title_sprite(TEXT[lang][0], 54, face=("bone-shade", "flesh", "flesh-dark"), inner=("blood", 5), outer=("ink", 4),
                                        extrude=("scab-deep", 7)),
                     big=title_sprite(TEXT[lang][1], 138, face=("bone", "bone-shade", "blood"), inner=("blood", 9), outer=("ink", 6),
                                      extrude=("scab-deep", 15)),
                     sub=plaque_sprite(TEXT[lang][2], 28))

rng = np.random.default_rng(31)
T_SLASH, T_OPEN, T_CARD, T_TITLE, T_EXIT = 0.10, 0.18, 0.50, 0.70, 2.92
PS = Particles()
PS.burst(rng, T_CARD, CARD_C[0], CARD_C[1], 60, 1000, 1.0, "drop", "blood", 4.5, g=1700, drag=0.7, jitter=60)
PS.burst(rng, T_CARD, CARD_C[0], CARD_C[1], 50, 800, 1.1, "ember", "bone-shade", 2.4, g=250, drag=1.8, glow="blood", jitter=60)
PS.burst(rng, T_TITLE, TITLE_C[0], TITLE_C[1], 40, 900, 1.0, "drop", "blood", 4, g=1600, spread=(190, 350), drag=0.8, jitter=180)
PS.burst(rng, T_TITLE, TITLE_C[0], TITLE_C[1] + 50, 26, 420, 1.0, "ash", "flesh-dark", 3.5, g=140, spread=(190, 350), drag=2.0, jitter=200)
for i in range(70):
    PS.add(t0=rng.uniform(0.6, 3.3), x=CX + rng.uniform(-420, 420), y=rng.uniform(540, 760), vx=rng.uniform(-15, 15),
           vy=rng.uniform(-110, -50), life=rng.uniform(1.2, 2.0), kind="ember", color=("bone-shade" if i % 3 else "blood"),
           size=rng.uniform(1.4, 2.6), g=-10, drag=0.0, rot=0, vr=0, glow="blood")
for i in range(30):
    PS.add(t0=rng.uniform(0.5, 3.3), x=CX + rng.uniform(-460, 460), y=rng.uniform(150, 320), vx=rng.uniform(-30, -10),
           vy=rng.uniform(20, 50), life=rng.uniform(1.5, 2.4), kind="ash", color="ash-light", size=rng.uniform(2, 3.5), g=8,
           drag=0.0, rot=rng.uniform(0, 6), vr=rng.uniform(-3, 3))
LINES = [dict(y=rng.uniform(-BH / 2 + 20, BH / 2 - 22), len=rng.uniform(60, 260), sp=rng.uniform(900, 2200), ph=rng.uniform(0, 1),
              th=rng.uniform(1.5, 4), col=("bone-shade" if rng.random() < 0.3 else "scab")) for _ in range(34)]
DRIPS = [(-300, 0.0, 1.7), (-60, 0.5, 2.1), (150, 0.25, 1.5), (330, 0.75, 1.9)]


def band_sy(t):
    if t < T_OPEN:
        return 0.0
    u = seg(t, T_OPEN, T_OPEN + 0.16)
    s = o_quint(u) * (1 + 0.06 * spring(t - T_OPEN - 0.16, 3, 9) * (u >= 1))
    if t >= T_EXIT + 0.12:
        s *= 1 - i_cubic(seg(t, T_EXIT + 0.12, T_EXIT + 0.24))
    return s


def card_state(t):
    if t < T_CARD - 0.2:
        return None
    if t < T_CARD:
        u = seg(t, T_CARD - 0.2, T_CARD)
        e = u * (2 - u) * 0.4 + u * 0.6
        x = -260 + (CARD_C[0] + 260) * e
        y = 180 + (CARD_C[1] - 180) * e - 120 * math.sin(math.pi * e) * 0.5
        return x, y, CARD_S * (0.7 + 0.3 * e), CARD_S * (0.7 + 0.3 * e), -8 - 720 * (1 - e) ** 1.3
    sp = spring(t - T_CARD, 3.2, 10)
    x, y = CARD_C[0] - 14 * sp, CARD_C[1]
    sx, sy = CARD_S * (1 - 0.10 * sp), CARD_S * (1 + 0.08 * sp)
    rot = -8 + 4 * sp
    if t > 1.3:
        y += 4 * math.sin(2 * math.pi * (t - 1.3) / 1.5)
        rot += 1.0 * math.sin(2 * math.pi * (t - 1.3) / 1.5 + 0.7)
    return x, y, sx, sy, rot


def render(t, lang, bg):
    S = SPR[lang]
    dim = 0.5 * o_cubic(seg(t, 0.04, 0.3)) * (1 - seg(t, 3.05, 3.45))
    F = Frame(bg, dim, (CX, 460, 600, 0.75 * dim / 0.5) if dim > 0 else None)
    shake = [0.0, 0.0]
    live = 1 - seg(t, 3.05, 3.4)
    bsy = band_sy(t)
    coll = bsy if t >= T_EXIT else 1.0     # zatrzaśnięcie wszystkiego razem z pasem
    F.smoke(CX, 450, 600, 330, t, P["scab-deep"], 0.85 * dim / 0.5, speed=(-60, -14), seed=6)
    F.smoke(CX, 470, 520, 280, t, P["void-deep"], 0.6 * dim / 0.5, speed=(-40, 10), seed=7)
    # promienie zza karty
    ru = o_back(seg(t, T_CARD, T_CARD + 0.28), 1.1) * coll
    if ru > 0:
        rot = 16 * t
        F.radial(CARD_C[0], CARD_C[1], 360 * ru, P["scab"], 0.5, add=False, power=1.2)
        F.rays(CARD_C[0], CARD_C[1], 14, 90, 400 * ru, rot, P["scab"], 0.85, width=0.5, var=0.35, seed=9)
        F.rays(CARD_C[0], CARD_C[1], 14, 90, 350 * ru, rot + 12, P["blood"], 0.7, width=0.25, var=0.5, seed=10)
    speed_lines(F, CARD_C[0], CARD_C[1], t, 40, 260, 700, "blood", 0.8 * (seg(t, T_CARD, T_CARD + 0.02) - seg(t, T_CARD + 0.1, T_CARD + 0.28)), seed=5, th=(2, 5))
    # pas
    if bsy > 0.003:
        pl = F.place(BAND, BAND_C[0], BAND_C[1], 1.0, bsy, TILT, tint="bone", tint_k=0.8 * (1 - seg(t, T_OPEN, T_OPEN + 0.1)))
        F.glow(pl, P["blood"], 20, 0.3 * live)
        if pl:
            x0, y0, a = pl
            m = full_mask()
            th_ = math.radians(TILT)
            c, s_ = math.cos(th_), math.sin(th_)
            for L in LINES:
                xx = BL / 2 + 200 - ((t * L["sp"] + L["ph"] * 1600) % 1600)
                ly = L["y"] * bsy
                p0 = (BAND_C[0] + c * xx - s_ * ly, BAND_C[1] + s_ * xx + c * ly)
                p1 = (BAND_C[0] + c * (xx + L["len"]) - s_ * ly, BAND_C[1] + s_ * (xx + L["len"]) + c * ly)
                cv2.line(m, (int(p0[0] * 16), int(p0[1] * 16)), (int(p1[0] * 16), int(p1[1] * 16)), 255 if L["col"] == "scab" else 254,
                         int(L["th"]), cv2.LINE_AA, 4)
            sub = to_f(m[y0:y0 + a.shape[0], x0:x0 + a.shape[1]]) * np.clip((a - 0.5) * 2, 0, 1)
            F.add_mask(sub, x0, y0, "scab", 0.9, over=True)
    # cięcie
    for t0 in (T_SLASH, T_EXIT):
        u = seg(t, t0, t0 + 0.1)
        if 0 < u < 1 or (t0 == T_EXIT and T_EXIT <= t < T_EXIT + 0.24):
            e = o_quint(u)
            th_ = math.radians(TILT)
            L = BL + 260
            xa = L / 2 - L * e
            xb = L / 2 - L * max(0, e - 0.5) * 2 if t0 == T_SLASH else L / 2 - L * cl(e * 1.6 - 0.3)
            xb = min(L / 2, L / 2 - L * cl((u - 0.35) / 0.65))
            pa = (BAND_C[0] + math.cos(th_) * xa, BAND_C[1] + math.sin(th_) * xa)
            pb = (BAND_C[0] + math.cos(th_) * xb, BAND_C[1] + math.sin(th_) * xb)
            m = full_mask()
            cv2.line(m, (int(pa[0] * 16), int(pa[1] * 16)), (int(pb[0] * 16), int(pb[1] * 16)), 255, 4, cv2.LINE_AA, 4)
            mf = to_f(m)
            g = cv2.GaussianBlur(mf, (0, 0), 7)
            F.add_mask(g, 0, 0, "blood", 2.5)
            F.mask_over(mf, "bone")
            F.radial(pa[0], pa[1], 70, P["bone"], 0.8)
    # karta
    cs = card_state(t)
    if cs:
        x, y, sx, sy, rot = cs
        if t < T_CARD:
            for k in range(1, 5):
                pc = card_state(t - 0.012 * k)
                if pc:
                    F.place(FRONT, pc[0], pc[1], pc[2], pc[3], pc[4], op=0.4 - 0.08 * k, tint="blood")
        flash = (1 - seg(t, T_CARD, T_CARD + 0.08)) if t >= T_CARD else 0
        pl = F.place(FRONT, x, y, sx, sy * coll, rot, tint="bone", tint_k=0.9 * flash)
        F.glow(pl, P["blood"], 24, (0.3 + 0.6 * (1 - seg(t, T_CARD, T_CARD + 0.5))) * live * (t >= T_CARD))
        if t >= T_CARD:
            for ex, ey in skull_eyes(0, 6, 1.22):
                gx, gy = xform(x, y, sx, sy * coll, rot, ex, ey)
                pulse = 0.55 + 0.3 * math.sin(2 * math.pi * (t - 1.3) / 0.75)
                F.radial(gx, gy, 22, P["blood"], pulse * live)
                F.radial(gx, gy, 8, P["bone"], 0.5 * pulse * live)
    for t0, col, c, R0, R1, th, sq in ((T_CARD, "blood", CARD_C, 140, 520, 28, 1.0), (T_TITLE, "scab", TITLE_C, 120, 520, 22, 0.45)):
        u = seg(t, t0, t0 + 0.34)
        if 0 < u < 1:
            F.ring(c[0], c[1], R0 + (R1 - R0) * o_cubic(u), th * (1 - u) + 2, P[col], 0.9 * (1 - u), squash=sq)
    # napis
    if t >= T_TITLE - 0.1:
        u = seg(t, T_TITLE - 0.1, T_TITLE)
        sc = 2.5 - 1.5 * i_cubic(u)
        sp = spring(t - T_TITLE, 3.0, 10)
        sx, sy = sc * (1 + 0.07 * sp), sc * (1 - 0.11 * sp) * coll
        if t >= T_TITLE:
            v = seg(t, T_TITLE, T_TITLE + 0.3)
            if v < 1:
                off = 22 * (1 - o_cubic(v))
                F.place(S["big"], TITLE_C[0] - off, TITLE_C[1], sx, sy, TILT, op=0.7 * (1 - v), tint="blood")
                F.place(S["big"], TITLE_C[0] + off, TITLE_C[1] + off * 0.3, sx, sy, TILT, op=0.55 * (1 - v), tint="bone-shade")
            shake[0] += 12 * spring(t - T_TITLE, 9, 13)
            shake[1] += 16 * spring(t - T_TITLE + 0.02, 7, 13)
        big = swept(S["big"], seg(t, 1.2, 1.5)) if t < 2.0 else swept(S["big"], seg(t, 2.3, 2.6))
        pl = F.place(big, TITLE_C[0], TITLE_C[1], sx, sy, TILT, **title_tint(t, T_TITLE, u))
        F.glow(pl, P["blood"], 20, 0.3 * live)
    us = seg(t, T_TITLE + 0.06, T_TITLE + 0.2)
    if us > 0:
        e = o_quint(us)
        for k in range(1, 4):
            uk = o_quint(seg(t - 0.014 * k, T_TITLE + 0.06, T_TITLE + 0.2))
            if uk < 0.98:
                F.place(S["small"], SMALL_C[0] + 420 * (1 - uk), SMALL_C[1], 1, coll, TILT, op=0.35 - 0.08 * k, tint="blood")
        F.place(S["small"], SMALL_C[0] + 420 * (1 - e), SMALL_C[1], 1 + 0.3 * (1 - e), (1 - 0.15 * (1 - e)) * coll, TILT, op=e)
    if T_TITLE + 0.3 < t < T_EXIT:
        th_ = math.radians(TILT)
        for dx, ph, per in DRIPS:
            uu = ((t - T_TITLE - 0.3) / per + ph) % 1.0
            bx = BAND_C[0] + math.cos(th_) * dx - math.sin(th_) * (BH / 2 + 2)
            by = BAND_C[1] + math.sin(th_) * dx + math.cos(th_) * (BH / 2 + 2)
            drip(F, bx, by, uu, 6)
    up = seg(t, T_TITLE + 0.2, T_TITLE + 0.38)
    if up > 0:
        exx = 1 - i_back(seg(t, T_EXIT, T_EXIT + 0.2))
        if exx > 0:
            puls = 1 + 0.035 * max(0, math.sin(2 * math.pi * (t - 1.5) / 0.75)) ** 4
            F.place(S["sub"], SUB_C[0], SUB_C[1] - 30 * (1 - o_cubic(up)), exx * puls, o_back(up, 1.2) * exx * puls)
            if up >= 1:
                for i in range(3):
                    ph = ((t - 1.4) / 0.75 - i * 0.18) % 1.0
                    a = max(0.0, math.sin(math.pi * ph))
                    F.place(CHEV, SUB_C[0] + S["sub"].chev_x - 30 + i * 22 + 8 * ph, SUB_C[1], exx, exx, 0, op=(0.35 + 0.65 * a) * exx)
    PS.draw(F, t)
    F.radial(CARD_C[0], CARD_C[1], 600, P["bone"], 0.45 * (1 - seg(t, T_CARD, T_CARD + 0.12)) * (t >= T_CARD))
    g = seg(t, T_EXIT + 0.22, T_EXIT + 0.4)
    if 0 < g < 1:
        F.radial(BAND_C[0], BAND_C[1], 640 * (1 - g) + 40, P["bone"], 0.8 * (1 - g), squash=0.05)
        F.radial(BAND_C[0], BAND_C[1], 500, P["blood"], 0.5 * (1 - g), squash=0.2)
    if t >= T_CARD:
        shake[0] += 18 * spring(t - T_CARD, 9, 12)
        shake[1] += 10 * spring(t - T_CARD + 0.01, 8, 12)
    if t >= T_EXIT + 0.22:
        shake[1] += 10 * spring(t - T_EXIT - 0.22, 9, 14)
    return F.out(shake)


if __name__ == "__main__":
    run(render, "C", 1.8)
