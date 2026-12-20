#!/usr/bin/env python3
"""Wariant B „Emblemat + punch” (v6, 18.12.2026) – podgląd, nic nie trafia do gry.

Ciężki żelazny medalion (czaszka na klepsydrze, wieniec zakrwawionych kolców) opuszczany z góry na dwóch łańcuchach:
spada, szarpie się na napiętych łańcuchach (iskry), zza niego wybuchają ciemne promienie krwi, kolce zaczynają się
obracać, oczy czaszki się zapalają. Potem napis PRÓBA wpada „w kamerę” (zoom-punch z rozszczepionym echem krwi/kości),
uderza – pęknięcia ekranu i bryzg krwi; cięcie pasem krwi odsłania OSTATECZNA; tabliczka „CIĄGNIJ WAJCHĘ”.
Wyjście: łańcuchy wyrywają medalion w górę, napis zapada się w kreskę.
Uruchom: python3 wariant_b.py
"""
import math

import numpy as np

from common import (title_tint, CX, P, Frame, Particles, Sprite, TEXT, chain, chevron_sprite, cl, crack_paths, draw_cracks, drip,
                    ell_pts, grow, hourglass, i_back, i_cubic, o_back, o_cubic, o_quint, plaque_sprite, poly_mask, run,
                    seg, shift, skull, skull_eyes, speed_lines, spring, ss_sprite, swept, text_mask, title_sprite, F_TITLE)

EM = (700, 318)
R = 150
STRIP_Y, BIG_Y, SUB_Y = 478, 590, 728


def build_emblem(s, q):
    r = R * q
    out = poly_mask(s.a.shape, ell_pts(0, 0, r, r, 160), s.ax, s.ay)
    s.over(grow(out, 6 * q), P["ink"])
    yy, xx = np.mgrid[0:s.h, 0:s.w].astype(np.float32)
    dx, dy = xx - s.ax, yy - s.ay
    lit = np.clip(0.5 - (dx + dy) / (2.8 * r), 0, 1)[..., None]
    s.over(out, P["ash-light"] * lit + P["void"] * (1 - lit))
    ri = 126 * q
    inn = poly_mask(s.a.shape, ell_pts(0, 0, ri, ri, 160), s.ax, s.ay)
    s.over(grow(inn, 4 * q), P["ink"])
    d = np.clip(np.sqrt(dx * dx + dy * dy) / ri, 0, 1)[..., None]
    s.over(inn, P["scab"] * (1 - d) + P["void-deep"] * d)
    ang = np.arctan2(dy, dx)
    rays = (np.sin(ang * 8) > 0.2).astype(np.float32) * np.clip(1 - d[..., 0], 0, 1) * 0.4
    s.over(inn * rays, P["blood"])
    s.line(ell_pts(0, 0, 138 * q, 138 * q, 160), 2 * q, P["void-deep"], closed=True)
    s.line(ell_pts(0, 0, 148 * q, 148 * q, 160, math.radians(195), math.radians(265)), 3 * q, P["bone-shade"])
    for i in range(12):
        a = 2 * math.pi * i / 12 + 0.26
        c = (math.cos(a) * 138 * q, math.sin(a) * 138 * q)
        m = poly_mask(s.a.shape, ell_pts(c[0], c[1], 5 * q, 5 * q, 20), s.ax, s.ay)
        s.over(grow(m, 2 * q), P["ink"])
        s.over(m, P["flesh-dark"])
        s.over(poly_mask(s.a.shape, ell_pts(c[0] - 1.5 * q, c[1] - 1.5 * q, 2 * q, 2 * q, 12), s.ax, s.ay), P["bone-shade"])
    tmp = Sprite(s.w, s.h, s.ax, s.ay)
    hourglass(tmp, 0, -2 * q, 214 * q, 58 * q, lw=3 * q)
    s.over(tmp.a * inn, tmp.rgb / np.maximum(tmp.a[..., None], 1e-4))
    skull(s, 0, 8 * q, 1.12 * q, line=4)


def build_spikes(s, q):
    n = 16
    for i in range(n):
        a = 2 * math.pi * i / n
        ca, sa = math.cos(a), math.sin(a)
        r0, r1, bw = 140 * q, 205 * q, 17 * q
        p = [(ca * r0 - sa * bw, sa * r0 + ca * bw), (ca * r1, sa * r1), (ca * r0 + sa * bw, sa * r0 - ca * bw)]
        m = poly_mask(s.a.shape, p, s.ax, s.ay)
        s.over(grow(m, 4 * q), P["ink"])
        s.over(m, P["panel"])
        half = [p[0], p[1], (ca * r0, sa * r0)]
        s.over(poly_mask(s.a.shape, half, s.ax, s.ay), P["ash-light"])
        tip = [(ca * (r1 - 26 * q) - sa * bw * 0.4, sa * (r1 - 26 * q) + ca * bw * 0.4), (ca * r1, sa * r1),
               (ca * (r1 - 26 * q) + sa * bw * 0.4, sa * (r1 - 26 * q) - ca * bw * 0.4)]
        s.over(poly_mask(s.a.shape, tip, s.ax, s.ay), P["blood"])


def build_strip(lang):
    tm = title_sprite(TEXT[lang][0], 54, face=("bone", "bone", "bone-shade"), inner=("ink", 4), outer=("ink", 1), extrude=("scab-deep", 0))
    w = tm.w + 140
    h = 70

    def b(s, q):
        hw, hh = w / 2 * q, h / 2 * q
        sk = 22 * q
        shp = [(-hw + sk, -hh), (hw + sk, -hh), (hw - sk, hh), (-hw - sk, hh)]
        m = poly_mask(s.a.shape, shp, s.ax, s.ay)
        s.over(grow(m, 5 * q), P["ink"])
        s.over(m, s.grad_y("blood", "scab", -hh, hh))
        s.line([shp[0], shp[1]], 3 * q, P["alarm"] * 0.0 + P["bone-shade"])
        s.line([(-hw - sk + 6 * q, hh - 7 * q), (hw - sk - 6 * q, hh - 7 * q)], 2 * q, P["scab-dark"])
    sp = ss_sprite(b, w + 70, h + 30, ax=0, ay=(h + 30) / 2)
    sp.ax = 0
    st = Sprite(sp.w, sp.h, 0, sp.ay)
    st.rgb, st.a = sp.rgb.copy(), sp.a.copy()
    # przesunięcie: zaczep na lewym końcu pasa (do „cięcia” od lewej)
    st2 = Sprite(sp.w, sp.h, 0, sp.ay)
    st2.rgb[:, :], st2.a[:, :] = sp.rgb, sp.a
    y0 = int(st2.h / 2 - tm.h / 2)
    x0 = int(st2.w / 2 - tm.w / 2)
    tmp = Sprite(st2.w, st2.h, 0, st2.ay)
    tmp.rgb[y0:y0 + tm.h, x0:x0 + tm.w] = tm.rgb
    tmp.a[y0:y0 + tm.h, x0:x0 + tm.w] = tm.a
    st2.over(tmp.a, tmp.rgb / np.maximum(tmp.a[..., None], 1e-4))
    st2.half = st2.w / 2
    return st2


EMB = ss_sprite(build_emblem, 2 * R + 30, 2 * R + 30)
SPK = ss_sprite(build_spikes, 440, 440)
CHEV = chevron_sprite(16)
SPR = {}
for lang in ("pl", "en"):
    SPR[lang] = dict(strip=build_strip(lang),
                     big=title_sprite(TEXT[lang][1], 172, face=("bone", "bone-shade", "blood"), inner=("blood", 10), outer=("ink", 6),
                                      extrude=("scab-deep", 18)),
                     sub=plaque_sprite(TEXT[lang][2], 28))

rng = np.random.default_rng(23)
T_LAND, T_TITLE, T_STRIP, T_EXIT = 0.44, 0.76, 0.84, 2.92
CHAIN_TOP = [(EM[0] - 330, -420), (EM[0] + 330, -420)]
ATTACH = [(-96, -112), (96, -112)]
CRACKS = crack_paths(rng, CX, BIG_Y + 20, 10, 260, 420)
PS = Particles()
for ax_, ay_ in ATTACH:
    PS.burst(rng, T_LAND, EM[0] + ax_, EM[1] + ay_, 24, 700, 0.6, "ember", "bone", 2.2, g=1400, glow="blood", jitter=6)
PS.burst(rng, T_LAND, EM[0], EM[1], 30, 380, 1.1, "ash", "ash-light", 3, g=100, drag=2.2, jitter=140)
PS.burst(rng, T_TITLE, CX, BIG_Y, 60, 1100, 1.0, "drop", "blood", 4.5, g=1700, spread=(195, 345), drag=0.7, jitter=200)
PS.burst(rng, T_TITLE, CX, BIG_Y + 40, 30, 500, 1.1, "chip", "flesh-dark", 4, g=1300, spread=(200, 340), jitter=220)
PS.burst(rng, T_TITLE, CX, BIG_Y, 50, 800, 1.2, "ember", "bone-shade", 2.4, g=200, drag=1.8, glow="blood", jitter=200)
for i in range(70):
    PS.add(t0=rng.uniform(0.8, 3.3), x=CX + rng.uniform(-340, 340), y=rng.uniform(560, 800), vx=rng.uniform(-15, 15),
           vy=rng.uniform(-110, -50), life=rng.uniform(1.2, 2.0), kind="ember", color=("bone-shade" if i % 3 else "blood"),
           size=rng.uniform(1.4, 2.6), g=-10, drag=0.0, rot=0, vr=0, glow="blood")
for i in range(36):
    PS.add(t0=rng.uniform(0.6, 3.3), x=CX + rng.uniform(-420, 420), y=rng.uniform(60, 280), vx=rng.uniform(-20, 20),
           vy=rng.uniform(20, 50), life=rng.uniform(1.5, 2.4), kind="ash", color="ash-light", size=rng.uniform(2, 3.5), g=8,
           drag=0.0, rot=rng.uniform(0, 6), vr=rng.uniform(-3, 3))
DRIPS = [(-170, 0.1, 1.8), (-20, 0.6, 2.2), (120, 0.35, 1.6)]


def emblem_state(t):
    if t < 0.10:
        return None
    if t < T_LAND:
        u = seg(t, 0.10, T_LAND)
        e = u ** 1.7
        y = -300 + (EM[1] + 300) * e
        return EM[0], y, 1.0, 1.0, 4 * math.sin(u * 7) * (1 - u)
    sp = spring(t - T_LAND, 2.6, 7.5)
    x, y = EM[0], EM[1] + 30 * sp
    sx, sy = 1 + 0.05 * sp, 1 - 0.07 * sp
    rot = 3 * spring(t - T_LAND - 0.05, 1.4, 4)
    if t > 1.3:
        y += 4 * math.sin(2 * math.pi * (t - 1.3) / 1.5)
        rot += 1.2 * math.sin(2 * math.pi * (t - 1.3) / 1.5 + 1)
    if t >= T_EXIT:
        a = o_cubic(seg(t, T_EXIT, T_EXIT + 0.1))
        c = i_cubic(seg(t, T_EXIT + 0.1, T_EXIT + 0.38))
        y += 18 * a * (1 - c) - 760 * c
    return x, y, sx, sy, rot


def render(t, lang, bg):
    S = SPR[lang]
    dim = 0.5 * o_cubic(seg(t, 0.04, 0.32)) * (1 - seg(t, 3.05, 3.5))
    F = Frame(bg, dim, (CX, 470, 560, 0.75 * dim / 0.5) if dim > 0 else None)
    shake = [0.0, 0.0]
    live = 1 - seg(t, 3.05, 3.4)
    F.smoke(CX, 450, 560, 400, t, P["scab-deep"], 0.85 * dim / 0.5, speed=(36, -30), seed=4)
    F.smoke(CX, 520, 480, 320, t, P["void-deep"], 0.7 * dim / 0.5, speed=(-30, -12), seed=5)
    est = emblem_state(t)
    ru = o_back(seg(t, T_LAND, T_LAND + 0.3), 1.1) * (1 - i_cubic(seg(t, T_EXIT + 0.05, T_EXIT + 0.35)))
    if est and ru > 0:
        ex, ey = est[0], est[1]
        rot = -10 * t
        F.radial(ex, ey, 440 * ru, P["scab"], 0.55, add=False, power=1.2)
        F.rays(ex, ey, 18, 120, 470 * ru, rot, P["scab"], 0.85, width=0.5, var=0.35, seed=7)
        F.rays(ex, ey, 18, 120, 410 * ru, rot + 10, P["blood"], 0.7, width=0.25, var=0.5, seed=8)
        F.radial(ex, ey, 280 * ru, P["blood"], 0.3 + 0.1 * math.sin(t * 4.2))
    speed_lines(F, EM[0], EM[1], t, 44, 330, 880, "blood", 0.75 * (seg(t, T_LAND, T_LAND + 0.02) - seg(t, T_LAND + 0.1, T_LAND + 0.3)), seed=3, th=(2, 5))
    speed_lines(F, CX, BIG_Y, t, 50, 300, 900, "bone-shade", 0.5 * (seg(t, T_TITLE - 0.12, T_TITLE - 0.06) - seg(t, T_TITLE, T_TITLE + 0.03)), seed=4)
    draw_cracks(F, CRACKS, o_quint(seg(t, T_TITLE, T_TITLE + 0.09)), k=1 - seg(t, 1.8, 2.4), glow_k=0.3 * (1 - seg(t, T_TITLE, T_TITLE + 0.6)))
    for t0, col, c, R0, R1, th, sq in ((T_LAND, "flesh-dark", EM, 160, 520, 26, 1.0), (T_TITLE, "blood", (CX, BIG_Y), 160, 640, 30, 0.42)):
        u = seg(t, t0, t0 + 0.36)
        if 0 < u < 1:
            F.ring(c[0], c[1], R0 + (R1 - R0) * o_cubic(u), th * (1 - u) + 2, P[col], 0.9 * (1 - u), squash=sq)
    if est:
        x, y, sx, sy, rot = est
        for (ax_, ay_), top in zip(ATTACH, CHAIN_TOP):
            p = (x + ax_ * sx, y + ay_ * sy)
            chain(F, top, p, 26, 7)
        if t < T_LAND:
            for k in range(1, 5):
                pe = emblem_state(t - 0.012 * k)
                if pe:
                    F.place(EMB, pe[0], pe[1], 1, 1, pe[4], op=0.4 - 0.08 * k, tint="blood")
        spin = 0.0
        if t >= T_LAND:
            dt = t - T_LAND
            spin = 20 * dt + 380 * (1 - math.exp(-3.2 * dt)) / 3.2
        grow_s = 0.82 + 0.18 * o_back(seg(t, T_LAND, T_LAND + 0.25), 2.0) if t >= T_LAND else 0.82
        pls = F.place(SPK, x, y, sx * grow_s, sy * grow_s, rot + spin)
        flash = (1 - seg(t, T_LAND, T_LAND + 0.06)) if t >= T_LAND else 0
        pl = F.place(EMB, x, y, sx, sy, rot, tint="bone", tint_k=0.9 * flash)
        F.glow(pls, P["blood"], 22, 0.35 * live)
        ign = seg(t, T_LAND + 0.1, T_LAND + 0.25)
        if ign > 0:
            for exx, eyy in skull_eyes(0, 8, 1.12):
                gx, gy = x + exx * sx, y + eyy * sy
                pulse = (0.55 + 0.3 * math.sin(2 * math.pi * (t - 1.3) / 0.75)) * ign + 0.8 * (1 - seg(t, T_LAND + 0.25, T_LAND + 0.5)) * ign
                F.radial(gx, gy, 30, P["blood"], pulse * live)
                F.radial(gx, gy, 10, P["bone"], 0.55 * pulse * live)
        # przelot blasku po pierścieniu
        g = seg(t, 1.28, 1.5)
        if 0 < g < 1:
            a = math.radians(200 + 140 * g)
            F.radial(x + math.cos(a) * 140, y + math.sin(a) * 140, 46, P["bone"], 0.8 * math.sin(math.pi * g))
    # napis: zoom-punch w kamerę
    if t >= T_TITLE - 0.12:
        u = seg(t, T_TITLE - 0.12, T_TITLE)
        sc = 2.6 - 1.6 * i_cubic(u)
        sp = spring(t - T_TITLE, 3.0, 10)
        ex = 1.0
        exs = 1.0
        if t >= T_EXIT:
            a = o_cubic(seg(t, T_EXIT, T_EXIT + 0.1))
            c = i_cubic(seg(t, T_EXIT + 0.1, T_EXIT + 0.3))
            ex = (1 + 0.08 * a) * (1 - c)
            exs = 1 + 0.4 * c
        sx, sy = sc * (1 + 0.08 * sp) * exs, sc * (1 - 0.12 * sp) * ex
        if t >= T_TITLE:
            v = seg(t, T_TITLE, T_TITLE + 0.3)
            if v < 1:
                off = 26 * (1 - o_cubic(v))
                F.place(S["big"], CX - off, BIG_Y, sx, sy, -4, op=0.75 * (1 - v), tint="blood")
                F.place(S["big"], CX + off, BIG_Y + off * 0.3, sx, sy, -4, op=0.6 * (1 - v), tint="bone-shade")
            shake[0] += 14 * spring(t - T_TITLE, 9, 13)
            shake[1] += 20 * spring(t - T_TITLE + 0.02, 7, 13)
        else:
            F.place(S["big"], CX, BIG_Y, sx * 1.08, sy * 1.08, -4, op=0.3 * u, tint="blood")
        big = swept(S["big"], seg(t, 1.2, 1.5)) if t < 2.0 else swept(S["big"], seg(t, 2.3, 2.6))
        if ex > 0.01:
            pl = F.place(big, CX, BIG_Y, sx, sy, -4, **title_tint(t, T_TITLE, u))
            F.glow(pl, P["blood"], 22, 0.6 * live)
        if t >= T_EXIT + 0.28 and t < T_EXIT + 0.45:
            F.ring(CX, BIG_Y, 10, 4, P["bone"], 0.0)
            g = seg(t, T_EXIT + 0.28, T_EXIT + 0.45)
            F.radial(CX, BIG_Y, 520 * (1 - g) + 60, P["bone-shade"], 0.6 * (1 - g), squash=0.08)
    # pas krwi z OSTATECZNA – cięcie od lewej
    us = seg(t, T_STRIP, T_STRIP + 0.14)
    if us > 0:
        st = S["strip"]
        e = o_quint(us)
        xo = 0.0
        if t >= T_EXIT:
            xo = 900 * i_cubic(seg(t, T_EXIT, T_EXIT + 0.3))
        left = CX - st.half + xo
        sxs = e
        pl = F.place(st, left, STRIP_Y, sxs, 1.0, -4, op=1 - seg(t, T_EXIT + 0.15, T_EXIT + 0.3))
        if us < 1:
            tip = (left + st.w * e * math.cos(math.radians(-4)), STRIP_Y + st.w * e * math.sin(math.radians(-4)))
            F.radial(tip[0], tip[1], 90, P["bone"], 0.9)
            F.radial(tip[0], tip[1], 260, P["blood"], 0.5, squash=0.25)
        if T_STRIP + 0.3 < t < T_EXIT:
            for dx, ph, per in DRIPS:
                uu = ((t - T_STRIP - 0.3) / per + ph) % 1.0
                drip(F, CX + dx, STRIP_Y + 34 - dx * 0.07, uu, 6)
    up = seg(t, T_STRIP + 0.14, T_STRIP + 0.32)
    if up > 0:
        exx = 1 - i_back(seg(t, T_EXIT + 0.05, T_EXIT + 0.3))
        if exx > 0:
            puls = 1 + 0.035 * max(0, math.sin(2 * math.pi * (t - 1.5) / 0.75)) ** 4
            F.place(S["sub"], CX, SUB_Y + 26 * (1 - o_cubic(up)), exx * puls, o_back(up, 1.2) * exx * puls)
            if up >= 1:
                for i in range(3):
                    ph = ((t - 1.4) / 0.75 - i * 0.18) % 1.0
                    a = max(0.0, math.sin(math.pi * ph))
                    F.place(CHEV, CX + S["sub"].chev_x - 30 + i * 22 + 8 * ph, SUB_Y, exx, exx, 0, op=(0.35 + 0.65 * a) * exx)
    PS.draw(F, t)
    F.radial(EM[0], EM[1], 700, P["bone"], 0.45 * (1 - seg(t, T_LAND, T_LAND + 0.12)) * (t >= T_LAND))
    F.radial(CX, BIG_Y, 800, P["bone"], 0.4 * (1 - seg(t, T_TITLE, T_TITLE + 0.12)) * (t >= T_TITLE), squash=0.6)
    if t >= T_LAND:
        shake[0] += 10 * spring(t - T_LAND, 9, 12)
        shake[1] += 24 * spring(t - T_LAND + 0.01, 8, 11)
    return F.out(shake)


if __name__ == "__main__":
    run(render, "B", 1.8)
