#!/usr/bin/env python3
"""Wariant A „Karta Wyroku” (v6, 18.12.2026) – podgląd, nic nie trafia do gry.

Karta-tarot (XIII) spętana łańcuchami spada z góry rewersem, wbija się w ekran (pęknięcia, kurz), drży, czerwone
światło przecieka zza krawędzi → łańcuchy pękają, karta obraca się awersem (czaszka + klepsydra), zza niej wybuchają
ciemne promienie krwi; pod nią spada ciężki napis OSTATECZNA PRÓBA, tabliczka „CIĄGNIJ WAJCHĘ”. Pętla: żar, popiół,
dym, kapiąca krew, przelot światła. Wyjście: karta i napis zapadają się w punkt.
Uruchom: python3 wariant_a.py  → proba_wariant_A.mp4 / .png / _en.png w scratchpadzie (patrz common.OUTDIR).
"""
import math
import sys

import numpy as np

from common import (title_tint, CX, P, Frame, Particles, Sprite, TEXT, chain, chevron_sprite, cl, crack_paths, draw_cracks, drip,
                    ell_pts, F_SERIF, grow, hourglass, i_back, i_cubic, link_sprite, o_back, o_cubic, o_quint,
                    plaque_sprite, poly_mask, run, seg, skull, skull_eyes, speed_lines, spring, ss_sprite, swept,
                    text_mask, title_sprite, xform)

CW, CH = 230, 330
CARD = (700, 296)
SMALL_Y, BIG_Y, SUB_Y = 508, 622, 746


def card_frame(s, q, inner_fn):
    hw, hh, ch = CW / 2 * q, CH / 2 * q, 12 * q
    rect = [(-hw + ch, -hh), (hw - ch, -hh), (hw, -hh + ch), (hw, hh - ch), (hw - ch, hh), (-hw + ch, hh), (-hw, hh - ch), (-hw, -hh + ch)]
    m = poly_mask(s.a.shape, rect, s.ax, s.ay)
    s.over(grow(m, 5 * q), P["ink"])
    s.over(m, s.grad_y("blood", "scab", -hh, hh))
    s.line([rect[i] for i in (7, 0, 1, 2)], 2 * q, P["alarm"] * 0 + P["bone-shade"])
    ins = 15 * q
    art = [(-hw + ins, -hh + ins), (hw - ins, -hh + ins), (hw - ins, hh - ins), (-hw + ins, hh - ins)]
    am = poly_mask(s.a.shape, art, s.ax, s.ay)
    s.over(grow(am, 3 * q), P["ink"])
    inner_fn(s, q, am, hw - ins, hh - ins)
    s.line(art, 2 * q, P["bone-shade"], closed=True)
    for sx_ in (-1, 1):
        for sy_ in (-1, 1):
            c = (sx_ * (hw - 7.5 * q), sy_ * (hh - 7.5 * q))
            st = poly_mask(s.a.shape, ell_pts(c[0], c[1], 5 * q, 5 * q, 24), s.ax, s.ay)
            s.over(grow(st, 2 * q), P["ink"])
            s.over(st, P["ash-light"])


def build_front(s, q):
    def inner(s, q, am, iw, ih):
        yy, xx = np.mgrid[0:s.h, 0:s.w].astype(np.float32)
        d = np.sqrt(((xx - s.ax) / (iw * 1.1)) ** 2 + ((yy - s.ay + 10 * q) / (ih * 0.9)) ** 2)
        u = np.clip(d, 0, 1)[..., None]
        s.over(am, P["scab"] * (1 - u) * 0.9 + P["void-deep"] * u)
        ang = np.arctan2(yy - s.ay, xx - s.ax)
        rays = (np.sin(ang * 9) > 0.35).astype(np.float32) * np.clip(1 - d, 0, 1) * 0.35
        s.over(am * rays, P["blood"])
        tmp = Sprite(s.w, s.h, s.ax, s.ay)
        hourglass(tmp, 0, -6 * q, 238 * q, 64 * q, lw=3 * q)
        s.over(tmp.a * am, tmp.rgb / np.maximum(tmp.a[..., None], 1e-4))
        skull(s, 0, 6 * q, 1.22 * q, line=4)
    card_frame(s, q, inner)
    tm = text_mask("XIII", F_SERIF, int(26 * q))
    pw, ph = 74 * q, 34 * q
    top = -CH / 2 * q + 2 * q
    pl = [(-pw / 2, top - ph / 2), (pw / 2, top - ph / 2), (pw / 2 + 8 * q, top), (pw / 2, top + ph / 2), (-pw / 2, top + ph / 2), (-pw / 2 - 8 * q, top)]
    m = poly_mask(s.a.shape, pl, s.ax, s.ay)
    s.over(grow(m, 4 * q), P["ink"])
    s.over(m, P["void-deep"])
    s.line(pl, 2 * q, P["blood"], closed=True)
    z = np.zeros_like(s.a)
    y0, x0 = int(s.ay + top - tm.shape[0] / 2), int(s.ax - tm.shape[1] / 2)
    z[y0:y0 + tm.shape[0], x0:x0 + tm.shape[1]] = tm
    s.over(z, P["bone"])


def build_back(s, q):
    def inner(s, q, am, iw, ih):
        s.over(am, s.grad_y("void-2", "void-deep", -ih, ih))
        yy, xx = np.mgrid[0:s.h, 0:s.w].astype(np.float32)
        u, v = (xx - s.ax) + (yy - s.ay), (xx - s.ax) - (yy - s.ay)
        per = 34 * q
        lat = np.maximum(np.clip(1.2 * q - np.abs((u % per) - per / 2) + per / 2 - 1.2 * q, 0, 0), 0)
        lat = ((np.abs((u % per) - per / 2) < 1.3 * q) | (np.abs((v % per) - per / 2) < 1.3 * q)).astype(np.float32)
        s.over(am * lat * 0.9, P["scab-dark"])
        c = poly_mask(s.a.shape, ell_pts(0, 0, 66 * q, 66 * q), s.ax, s.ay)
        s.over(grow(c, 6 * q), P["ink"])
        s.over(c, P["void-deep"])
        s.line(ell_pts(0, 0, 66 * q, 66 * q), 5 * q, P["scab"], closed=True)
        s.line(ell_pts(0, 0, 56 * q, 56 * q), 2 * q, P["blood"], closed=True)
        hourglass(s, 0, 0, 84 * q, 24 * q, frame_c="flesh-dark", glass_c="bone-shade", sand_c="scab", lw=2 * q)
    card_frame(s, q, inner)


FRONT = ss_sprite(build_front, CW + 30, CH + 50)
BACK = ss_sprite(build_back, CW + 30, CH + 50)
LINK = link_sprite(28, 7)
CHEV = chevron_sprite(16)
SPR = {}
for lang in ("pl", "en"):
    sm, bg_, sub = TEXT[lang]
    SPR[lang] = dict(small=title_sprite(sm, 58, face=("bone-shade", "flesh", "flesh-dark"), inner=("blood", 5), outer=("ink", 4),
                                        extrude=("scab-deep", 7)),
                     big=title_sprite(bg_, 150, face=("bone", "bone-shade", "blood"), inner=("blood", 9), outer=("ink", 6), extrude=("scab-deep", 16)),
                     sub=plaque_sprite(sub, 28))

rng = np.random.default_rng(11)
T_LAND, T_BREAK, T_TITLE, T_EXIT = 0.50, 0.84, 1.10, 2.92
CRACKS = crack_paths(rng, CARD[0], CARD[1] + 40, 9, 200, 330)
PS = Particles()
# kurz i odłamki przy uderzeniu karty
PS.burst(rng, T_LAND, CARD[0], CARD[1] + CH / 2, 26, 520, 0.7, "chip", "flesh-dark", 4, g=1200, spread=(190, 350), jitter=100)
PS.burst(rng, T_LAND, CARD[0], CARD[1] + CH / 2, 30, 300, 1.0, "ash", "ash-light", 3, g=120, spread=(200, 340), drag=2.5, jitter=110)
# pęknięcie łańcuchów: żar + krew
PS.burst(rng, T_BREAK, CARD[0], CARD[1], 70, 900, 1.1, "ember", "bone-shade", 2.6, g=300, drag=1.8, glow="blood", jitter=60)
PS.burst(rng, T_BREAK, CARD[0], CARD[1], 46, 1000, 1.0, "drop", "blood", 4.5, g=1600, drag=0.6, jitter=50)
PS.burst(rng, T_TITLE, CX, BIG_Y + 40, 24, 420, 0.9, "ash", "flesh-dark", 3.5, g=150, spread=(190, 350), drag=2.0, jitter=200)
PS.burst(rng, T_TITLE, CX, BIG_Y, 24, 700, 0.9, "drop", "blood", 3.5, g=1500, spread=(200, 340), drag=0.8, jitter=180)
# pętla: żar unosi się, popiół opada
for i in range(70):
    t0 = rng.uniform(0.9, 3.3)
    PS.add(t0=t0, x=CX + rng.uniform(-330, 330), y=rng.uniform(560, 780), vx=rng.uniform(-15, 15), vy=rng.uniform(-110, -50),
           life=rng.uniform(1.2, 2.0), kind="ember", color=("bone-shade" if i % 3 else "blood"), size=rng.uniform(1.4, 2.6),
           g=-10, drag=0.0, rot=0, vr=0, glow="blood")
for i in range(36):
    t0 = rng.uniform(0.6, 3.3)
    PS.add(t0=t0, x=CX + rng.uniform(-420, 420), y=rng.uniform(80, 300), vx=rng.uniform(-20, 20), vy=rng.uniform(20, 50),
           life=rng.uniform(1.5, 2.4), kind="ash", color="ash-light", size=rng.uniform(2, 3.5), g=8, drag=0.0,
           rot=rng.uniform(0, 6), vr=rng.uniform(-3, 3))
# ogniwa po pęknięciu
LINKS = []
for (ax_, ay_), (bx_, by_) in (((-1, -1), (1, 1)), ((1, -1), (-1, 1))):
    p0 = (CARD[0] + ax_ * (CW / 2 + 60), CARD[1] + ay_ * (CH / 2 + 50))
    p1 = (CARD[0] + bx_ * (CW / 2 + 60), CARD[1] + by_ * (CH / 2 + 50))
    L = math.hypot(p1[0] - p0[0], p1[1] - p0[1])
    n = int(L / (28 * 0.78))
    for i in range(n):
        x = p0[0] + (p1[0] - p0[0]) * i / n
        y = p0[1] + (p1[1] - p0[1]) * i / n
        dx, dy = x - CARD[0], y - CARD[1]
        d = math.hypot(dx, dy) + 1
        sp = rng.uniform(500, 1100)
        LINKS.append(dict(x=x, y=y, vx=dx / d * sp + rng.uniform(-80, 80), vy=dy / d * sp - rng.uniform(150, 400),
                          rot0=math.degrees(math.atan2(p1[1] - p0[1], p1[0] - p0[0])) + (90 if i % 2 else 0), vr=rng.uniform(-900, 900)))
DRIPS = [(-150, 0.0, 1.9), (35, 0.55, 1.6), (170, 1.1, 2.1)]


def card_state(t):
    """(x, y, sx, sy, rot, front?)"""
    if t < 0.12:
        return None
    if t < T_LAND:
        u = seg(t, 0.12, T_LAND)
        e = u * (2 - u) * 0.45 + u * 0.55
        x = (1 - e) ** 2 * 1260 + 2 * (1 - e) * e * 1080 + e * e * CARD[0]
        y = (1 - e) ** 2 * -220 + 2 * (1 - e) * e * 60 + e * e * CARD[1]
        sc = 0.55 + 0.45 * e
        return (x, y, sc, sc, -400 * (1 - e) ** 1.4, False)
    x, y, rot, sx, sy = CARD[0], CARD[1], 0.0, 1.0, 1.0
    sp = spring(t - T_LAND, 3.2, 11)
    sx, sy = 1 + 0.10 * sp, 1 - 0.13 * sp
    y += 10 * sp
    if T_LAND + 0.08 < t < T_BREAK:
        u = seg(t, T_LAND + 0.08, T_BREAK)
        j = 1.5 + 6 * u * u
        x += j * math.sin(t * 157)
        y += j * 0.6 * math.cos(t * 211)
        sc = 1 + 0.05 * o_cubic(seg(t, T_BREAK - 0.12, T_BREAK))
        sx, sy = sx * sc, sy * sc
    front = t >= T_BREAK + 0.07
    if t >= T_BREAK:
        u = o_cubic(seg(t, T_BREAK, T_BREAK + 0.20))
        phi = math.pi * (1 - u)
        pop = 1 + 0.12 * math.sin(math.pi * seg(t, T_BREAK, T_BREAK + 0.26)) + 0.03 * spring(t - T_BREAK - 0.26, 3, 9)
        sx, sy = abs(math.cos(phi)) * pop, pop
        rot = -6 * math.sin(phi)
        front = math.cos(phi) >= 0
    if t > 1.3:
        y += 5 * math.sin(2 * math.pi * (t - 1.3) / 1.5)
    if t >= T_EXIT:
        a = o_cubic(seg(t, T_EXIT, T_EXIT + 0.08)) * 0.06
        c = i_back(seg(t, T_EXIT + 0.08, T_EXIT + 0.36))
        k = (1 + a) * (1 - c)
        sx, sy, rot = sx * k, sy * k, rot + 25 * c
        y += 60 * c
    return (x, y, sx, sy, rot, front)


def render(t, lang, bg):
    S = SPR[lang]
    dim = 0.5 * o_cubic(seg(t, 0.04, 0.32)) * (1 - seg(t, 3.05, 3.5))
    vig = (CX, 470, 560, 0.75 * dim / 0.5) if dim > 0 else None
    F = Frame(bg, dim, vig)
    shake = [0.0, 0.0]
    live = 1 - seg(t, 3.05, 3.4)
    F.smoke(CX, 470, 560, 380, t, P["scab-deep"], 0.85 * dim / 0.5, speed=(40, -26), seed=1)
    F.smoke(CX, 520, 480, 300, t, P["void-deep"], 0.7 * dim / 0.5, speed=(-30, -12), seed=2)
    # linie pędu przed lądowaniem i przy odsłonięciu
    speed_lines(F, CARD[0], CARD[1], t, 46, 330, 900, "bone-shade", 0.55 * (seg(t, 0.08, 0.2) - seg(t, 0.42, 0.52)), seed=1)
    speed_lines(F, CARD[0], CARD[1], t, 40, 300, 760, "blood", 0.8 * (seg(t, T_BREAK, T_BREAK + 0.02) - seg(t, T_BREAK + 0.12, T_BREAK + 0.3)), seed=2, th=(2, 5))
    # promienie zza karty
    ru = o_back(seg(t, T_BREAK + 0.02, T_BREAK + 0.3), 1.1)
    rk = ru * (1 - i_cubic(seg(t, T_EXIT + 0.05, T_EXIT + 0.35)))
    if rk > 0:
        rot = 14 * t
        F.radial(CARD[0], CARD[1], 420 * rk, P["scab"], 0.55, add=False, power=1.2)
        F.rays(CARD[0], CARD[1], 16, 90, 460 * rk, rot, P["scab"], 0.85, width=0.55, var=0.35, seed=3)
        F.rays(CARD[0], CARD[1], 16, 90, 400 * rk, rot + 11.25, P["blood"], 0.75, width=0.28, var=0.45, seed=4)
        F.radial(CARD[0], CARD[1], 260 * rk, P["blood"], 0.35 + 0.1 * math.sin(t * 4.2))
    # tlące się światło za kartą w napięciu
    tens = seg(t, T_LAND + 0.06, T_BREAK)
    if 0 < tens and t < T_BREAK + 0.1:
        F.radial(CARD[0], CARD[1], 260 + 120 * tens, P["blood"], 0.65 * tens ** 1.5 * (1 - seg(t, T_BREAK, T_BREAK + 0.1)))
    # pęknięcia ekranu
    draw_cracks(F, CRACKS, o_quint(seg(t, T_LAND, T_LAND + 0.08)), k=1 - seg(t, 1.6, 2.2), glow_k=0.4 * tens)
    # fala uderzenia
    for t0, col, R0, R1, th in ((T_LAND, "flesh-dark", 150, 460, 22), (T_BREAK, "blood", 160, 620, 34), (T_TITLE, "scab", 120, 520, 18)):
        u = seg(t, t0, t0 + 0.34)
        if 0 < u < 1:
            F.ring(CARD[0] if t0 != T_TITLE else CX, CARD[1] if t0 != T_TITLE else BIG_Y, R0 + (R1 - R0) * o_cubic(u), th * (1 - u) + 2,
                   P[col], 0.9 * (1 - u), squash=1.0 if t0 != T_TITLE else 0.45)
    # karta
    st = card_state(t)
    if st:
        x, y, sx, sy, rot, front = st
        if t < T_LAND:   # smuga ruchu
            for k in range(1, 5):
                pst = card_state(t - 0.012 * k)
                if pst:
                    F.place(BACK, pst[0], pst[1], pst[2], pst[3], pst[4], op=0.42 - 0.08 * k, tint="blood")
        if T_LAND - 0.01 < t < T_BREAK + 0.1:
            pl = F.place(BACK, x, y, sx, sy, rot, op=0.0001)
        spr = FRONT if front else BACK
        flash = 1 - seg(t, T_BREAK, T_BREAK + 0.1) if t >= T_BREAK else (1 - seg(t, T_LAND, T_LAND + 0.05) if t >= T_LAND else 0)
        pl = F.place(spr, x, y, sx, sy, rot, tint="bone", tint_k=flash * 0.9)
        if T_LAND < t < T_BREAK:
            F.glow(pl, P["blood"], 18, 0.9 * tens ** 1.3)
        if front and pl and t < T_EXIT + 0.4:
            F.glow(pl, P["blood"], 26, 0.25 + 0.6 * (1 - seg(t, T_BREAK, T_BREAK + 0.5)))
            for ex, ey in skull_eyes(0, 6, 1.22):
                gx, gy = (x + ex * sx, y + ey * sy)
                pulse = 0.55 + 0.3 * math.sin(2 * math.pi * (t - 1.3) / 0.75)
                F.radial(gx, gy, 26 * min(sx, sy), P["blood"], pulse * live)
                F.radial(gx, gy, 9 * min(sx, sy), P["bone"], 0.5 * pulse * live)
        # łańcuchy (całe do pęknięcia)
        if t < T_BREAK:
            for (a1, a2), (b1, b2) in (((-1, -1), (1, 1)), ((1, -1), (-1, 1))):
                p0 = xform(x, y, sx, sy, rot, a1 * (CW / 2 + 60), a2 * (CH / 2 + 50))
                p1 = xform(x, y, sx, sy, rot, b1 * (CW / 2 + 60), b2 * (CH / 2 + 50))
                if tens > 0:
                    j = 3 * tens * math.sin(t * 190 + a1)
                    p0, p1 = (p0[0] + j, p0[1]), (p1[0] - j, p1[1])
                chain(F, p0, p1, 28, 7)
            if tens > 0.3:
                F.radial(x, y, 40, P["bone"], 0.0)
    if T_BREAK <= t < T_BREAK + 1.2:
        u = t - T_BREAK
        for L in LINKS:
            lx = L["x"] + L["vx"] * u * 0.85
            ly = L["y"] + L["vy"] * u * 0.85 + 0.5 * 2200 * u * u
            F.place(LINK, lx, ly, 1, 1, L["rot0"] + L["vr"] * u, op=1 - seg(u, 0.5, 1.0))
    # napis
    if t >= T_TITLE - 0.11:
        ex = 1 - i_back(seg(t, T_EXIT + 0.05, T_EXIT + 0.3))
        u = seg(t, T_TITLE - 0.11, T_TITLE)
        sc = 2.7 - 1.7 * i_cubic(u)
        sp = spring(t - T_TITLE, 3.0, 10)
        sx, sy = sc * (1 + 0.07 * sp), sc * (1 - 0.11 * sp)
        if t >= T_TITLE:   # echo konturu po uderzeniu
            v = seg(t, T_TITLE, T_TITLE + 0.34)
            if v < 1:
                for k in (0.0, 0.5):
                    vv = cl(v * 1.4 - k * 0.4)
                    F.place(S["big"], CX, BIG_Y, 1 + 0.32 * o_cubic(vv), 1 + 0.32 * o_cubic(vv), -5, op=0.55 * (1 - vv), tint="blood")
            shake[0] += 12 * spring(t - T_TITLE, 9, 14)
            shake[1] += 16 * spring(t - T_TITLE + 0.02, 7, 14)
        big = swept(S["big"], seg(t, 1.42, 1.72)) if t < 2.0 else swept(S["big"], seg(t, 2.35, 2.65))
        if ex > 0:
            pl = F.place(big, CX, BIG_Y, sx * ex, sy * ex, -5, **title_tint(t, T_TITLE, u))
            F.glow(pl, P["blood"], 22, 0.35 * live)
        us = o_quint(seg(t, T_TITLE + 0.04, T_TITLE + 0.2))
        if us > 0 and ex > 0:
            for k in range(1, 4):
                uk = o_quint(seg(t - 0.014 * k, T_TITLE + 0.04, T_TITLE + 0.2))
                if uk < 0.98:
                    F.place(S["small"], CX - 280 * (1 - uk), SMALL_Y, ex, ex, -5, op=0.35 - 0.08 * k, tint="blood")
            F.place(S["small"], CX - 280 * (1 - us), SMALL_Y, ex * (1 + 0.25 * (1 - us)), ex * (1 - 0.15 * (1 - us)), -5, op=us)
        # krew kapie z napisu
        if T_TITLE + 0.3 < t < T_EXIT:
            for dx, ph, per in DRIPS:
                uu = ((t - T_TITLE - 0.3) / per + ph) % 1.0
                drip(F, CX + dx + 0.09 * -(BIG_Y + 58 - BIG_Y) * 0, BIG_Y + 62 + dx * 0.087, uu, 7)
        up = seg(t, T_TITLE + 0.16, T_TITLE + 0.34)
        if up > 0 and ex > 0:
            puls = 1 + 0.035 * max(0, math.sin(2 * math.pi * (t - 1.5) / 0.75)) ** 4
            F.place(S["sub"], CX, SUB_Y + 26 * (1 - o_cubic(up)), ex * puls, o_back(up, 1.2) * ex * puls)
            if up >= 1:
                for i in range(3):
                    ph = ((t - 1.4) / 0.75 - i * 0.18) % 1.0
                    a = max(0.0, math.sin(math.pi * ph))
                    F.place(CHEV, CX + S["sub"].chev_x - 30 + i * 22 + 8 * ph, SUB_Y, ex, ex, 0, op=(0.35 + 0.65 * a) * ex)
    PS.draw(F, t)
    # błysk odsłonięcia
    F.radial(CARD[0], CARD[1], 700, P["bone"], 0.55 * (1 - seg(t, T_BREAK, T_BREAK + 0.14)) * (t >= T_BREAK))
    F.radial(CX, 470, 900, P["bone-shade"], 0.25 * (1 - seg(t, T_EXIT + 0.28, T_EXIT + 0.42)) * (t >= T_EXIT + 0.28))
    for t0, amp in ((T_LAND, 22), (T_BREAK, 12)):
        if t >= t0:
            shake[0] += amp * 0.6 * spring(t - t0, 9, 12)
            shake[1] += amp * spring(t - t0 + 0.01, 8, 12)
    return F.out(shake)


if __name__ == "__main__":
    run(render, "A", 1.8)
