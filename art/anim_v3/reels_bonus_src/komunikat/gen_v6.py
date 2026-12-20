#!/usr/bin/env python3
"""Komunikat „OSTATECZNA PRÓBA / FINAL TRIAL” v6 „Karta Wyroku” – CZĘŚCI poruszane kodem (18.12.2026, Animator).

Autor wybrał wariant A (warianty_v6/wariant_a.py); uwaga: „tę czaszkę jakoś mroczniej” → skull_dark(): głębsze,
skośne oczodoły z żarem w głębi, pęknięcia z odpryskami, mocny światłocień (światło z lewej-góry), brud, krew
z oczodołów i spod zębów, ubytek zęba. Ilustracja gładka w GAMIE palety (wyjątek autora; tokeny i ich mieszaniny),
filtr liniowy. Kontrakt dla kodu: README.md, sekcja v6 (oś czasu, warstwy, zaczepy).

Wynik: assets/anim/reels_banner/v6/*.png + komunikat/v6/czesci_v6.json (metadane do reels_bonus_wnies.py).
Uruchom: python3 art/anim_v3/reels_bonus_src/komunikat/gen_v6.py [--sheet <png>]
"""
import json
import math
import os
import sys

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "warianty_v6"))
import common as C  # noqa: E402
from common import (P, Sprite, TEXT, F_SERIF, ell_pts, grow, noise_tex, poly_mask, polyline_mask, shift, shrink, smooth,
                    ss_sprite, text_mask, title_sprite, plaque_sprite, chevron_sprite, hourglass, skull, crack_paths, to_f)  # noqa: E402
import wariant_a as A  # noqa: E402  (card_frame, build_back, stałe CW/CH; buduje też stary awers – do porównania)

REPO = C.REPO
OUT = os.path.join(REPO, "assets", "anim", "reels_banner", "v6")
META = os.path.join(HERE, "v6", "czesci_v6.json")
CW, CH = A.CW, A.CH
SK_Y, SK_S = 6, 1.22          # czaszka na awersie: środek (0, 6) w układzie karty, skala 1.22
PARTS = {}


# ---------------------------------------------------------------- zapis
def save(key, spr, note, blend="mix", tint=None, display_scale=1, lang=None, extra=None):
    a = np.clip(spr.a, 0, 1)
    rgb = np.where(a[..., None] > 1e-4, spr.rgb / np.maximum(a[..., None], 1e-4), 0)
    img = np.dstack([np.clip(rgb, 0, 1), a])
    img = (img * 255 + 0.5).astype(np.uint8)
    img[img[..., 3] == 0, :3] = 0
    fn = key + ".png"
    Image.fromarray(img, "RGBA").save(os.path.join(OUT, fn), optimize=True)
    e = dict(file=fn, size=[spr.w, spr.h], anchor=[round(float(spr.ax), 1), round(float(spr.ay), 1)], blend=blend,
             display_scale=display_scale, note=note)
    if tint:
        e["tint"] = tint
    if lang:
        e["lang"] = lang
    if extra:
        e.update(extra)
    PARTS[key] = e
    PARTS[key]["_spr"] = spr


def white(m, w=None, h=None, ax=None, ay=None):
    s = Sprite(m.shape[1], m.shape[0], ax, ay)
    s.a = np.clip(m, 0, 1).astype(np.float32)
    s.rgb = np.ones_like(s.rgb) * s.a[..., None]
    return s


# ---------------------------------------------------------------- mroczna czaszka
SOCK = [(-39, -4), (-33, -12), (-20, -9), (-7, -1), (-5, 9), (-11, 21), (-26, 23), (-37, 14)]   # lewy; brew skośna w dół do środka


def skull_dark(spr, cx, cy, s, ember=0.55, line=4.0):
    """Czaszka „mroczniej”: ta sama sylwetka co v6-A (oczy w tym samym miejscu), ale światłocień, głębia, krew."""
    sh = spr.a.shape
    def Q(pts):
        return [(cx + x * s, cy + y * s) for x, y in pts]

    def M(pts):
        return poly_mask(sh, Q(pts), spr.ax, spr.ay)

    head = np.maximum(poly_mask(sh, [(cx + x * s, cy + y * s) for x, y in ell_pts(0, -12, 48, 46)], spr.ax, spr.ay),
                      M([(-45, -4), (-43, 14), (-38, 24), (-31, 37), (-20, 41), (20, 41), (31, 37), (38, 24), (43, 14), (45, -4)]))
    # wcięcia skroni pod kośćmi policzkowymi
    for sg in (-1, 1):
        head *= 1 - M([(sg * 46, 16), (sg * 40, 22), (sg * 38, 30), (sg * 47, 34)])
    jaw = M([(-26, 34), (-27, 50), (-22, 60), (-14, 66), (14, 66), (22, 60), (27, 50), (26, 34)])
    allm = np.maximum(head, jaw)
    yy, xx = np.mgrid[0:sh[0], 0:sh[1]].astype(np.float32)
    lx, ly = (xx - spr.ax - cx) / (50 * s), (yy - spr.ay - cy) / (55 * s)
    # obrys + ciemna aureola (czaszka wyłania się z cienia)
    spr.over(cv2.GaussianBlur(grow(allm, 8 * s), (0, 0), 6 * s) * 0.8, P["void-deep"])
    spr.over(grow(allm, line * s), P["ink"])
    # baza: światło z lewej-góry → kość, prawa-dół → flesh-dark / scab-dark
    u = np.clip(0.5 + 0.55 * (lx * 0.7 + ly * 0.7), 0, 1)[..., None]
    base = np.where(u < 0.5, P["bone-shade"] * (1 - u * 2) + P["flesh"] * (u * 2),
                    P["flesh"] * (1 - (u - 0.5) * 2) + P["flesh-dark"] * ((u - 0.5) * 2))
    spr.over(allm, base)
    # brud / plamy (szum) – mniej „czysto”
    n = cv2.resize(noise_tex()[:256, :256], (sh[1], sh[0]), interpolation=cv2.INTER_CUBIC)
    spr.over(allm * smooth(0.5, 0.8, n) * 0.45, P["scab-dark"])
    spr.over(allm * smooth(0.62, 0.9, n) * 0.35, P["scab-deep"])
    # rdzeń cienia: sierp z prawej-dołu (twardy) + okluzja wokół
    d = 12 * s
    sh_m = allm * (1 - shift(allm, -d, -d * 0.9))
    spr.over(np.clip(sh_m, 0, 1) * 0.92, P["scab-dark"])
    d2 = 5 * s
    spr.over(np.clip(allm * (1 - shift(allm, -d2, -d2)), 0, 1) * 0.85, P["scab-deep"])
    # blik na lewej-górze sklepienia
    hi = allm * (1 - shift(allm, 5 * s, 6 * s))
    spr.over(np.clip(hi, 0, 1) * 0.75 * (ly < -0.2), P["bone"])
    # kości policzkowe: jasny garb + cień pod spodem
    for sg in (-1, 1):
        spr.over(M([(sg * 40, 20), (sg * 30, 24), (sg * 20, 26), (sg * 26, 31), (sg * 38, 28)]) * 0.75, P["scab-dark"])
        spr.over(M([(sg * 40, 17), (sg * 30, 21), (sg * 22, 23), (sg * 30, 19)]) * (0.6 if sg < 0 else 0.25), P["bone-shade"])
    # oczodoły: okluzja wokół, brew (cień nad), głęboka czerń, żar w głębi
    socks = np.maximum(M(SOCK), M([(-x, y) for x, y in SOCK]))
    spr.over(np.clip(cv2.GaussianBlur(grow(socks, 4 * s), (0, 0), 4 * s) - socks, 0, 1) * 0.95, P["scab-deep"])
    for sg in (-1, 1):   # wał brwiowy skośny – złowrogi
        spr.over(M([(sg * 42, -9), (sg * 33, -17), (sg * 18, -14), (sg * 4, -4), (sg * 6, 1), (sg * 20, -8), (sg * 34, -10)]) * 0.9,
                 P["scab-dark"])
    spr.over(grow(socks, 1.2 * s), P["ink"])
    spr.over(socks, P["void-deep"])
    if ember > 0:
        for sg in (-1, 1):
            ex, ey = cx + sg * 21 * s, cy + 10 * s
            r = np.sqrt(((xx - spr.ax - ex) / (11 * s)) ** 2 + ((yy - spr.ay - ey) / (8 * s)) ** 2)
            g = np.clip(1 - r, 0, 1) ** 1.8 * socks
            spr.over(g * ember, P["scab"])
            spr.over(np.clip(1 - r * 1.6, 0, 1) ** 2 * socks * ember, P["blood"])
            spr.over(np.clip(1 - r * 3.2, 0, 1) ** 2 * socks * ember * 0.8, P["bone-shade"])
    # nos: postrzępiony trójkąt
    nose = M([(0, 17), (-4, 22), (-8, 31), (-4, 30), (-2, 34), (0, 31), (2, 34), (4, 30), (8, 31), (4, 22)])
    spr.over(grow(nose, 1.2 * s), P["ink"])
    spr.over(nose, P["void-deep"])
    # zęby: szczelina, nierówne zęby, jeden wybity, przyciemnione dolne
    spr.over(polyline_mask(sh, Q([(-23, 47), (-10, 49), (0, 48), (11, 49), (23, 47)]), 3.0 * s, spr.ax, spr.ay), P["ink"])
    gaps = [-15, -8, -1, 7, 14]
    for i, x in enumerate(gaps):
        spr.over(polyline_mask(sh, Q([(x, 40), (x * 1.06 + (1 if i % 2 else -1), 63)]), 2.2 * s, spr.ax, spr.ay), P["ink"])
    spr.over(M([(1, 41), (6, 41), (6.5, 47), (1.5, 47)]), P["void-deep"])           # wybity górny ząb
    spr.over(M([(-14, 50), (-8, 50), (-8, 61), (-14, 62)]), P["void-deep"])         # wybity dolny
    spr.over(jaw * (yy - spr.ay - cy > 52 * s) * 0.3, P["scab-dark"])
    # pęknięcia (czarne z jasną krawędzią od światła i odpryskiem)
    cracks = [
        [(9, -57), (14, -43), (6, -33), (15, -21), (11, -12), (14, -5)],
        [(14, -43), (24, -40), (30, -31)],
        [(-30, -44), (-24, -36), (-28, -28), (-21, -18), (-24, -11)],
        [(-24, -36), (-15, -34)],
        [(41, -22), (34, -17), (37, -9)],
        [(20, 56), (17, 61), (21, 66)],
        [(-38, 6), (-44, 10)],
    ]
    for c_ in cracks:
        pts = Q(c_)
        spr.over(polyline_mask(sh, pts, 2.8 * s, spr.ax, spr.ay) * allm, P["void-deep"])
        spr.over(polyline_mask(sh, [(x - 1.6 * s, y - 1.2 * s) for x, y in pts], 0.8 * s, spr.ax, spr.ay) * allm * 0.35, P["bone-shade"])
    spr.over(M([(12, -46), (17, -43), (14, -37), (9, -40)]) * allm, P["void-deep"])   # odprysk kości
    # krew: łzy z oczodołów (lewa dłuższa), z nosa, spod zębów – z ciemnym brzegiem i blikiem
    trails = [
        ([(-22, 21), (-23, 32), (-21, 44), (-23, 58), (-22, 72)], 4.2, (-22, 74, 4.4)),
        ([(-30, 21), (-31, 28), (-30, 34)], 3.0, (-30, 36, 3.0)),
        ([(19, 22), (20, 30), (18, 38)], 3.6, (18, 40, 3.6)),
        ([(28, 21), (29, 26)], 2.6, None),
        ([(-2, 33), (-1, 38)], 2.4, None),
        ([(-6, 63), (-6, 72), (-5, 82)], 4.0, (-5, 85, 4.4)),
        ([(4, 64), (5, 70)], 3.2, (5, 72, 3.4)),
        ([(13, 63), (13, 76), (14, 92)], 3.6, (14, 95, 4.0)),
    ]
    bl = np.zeros(sh, np.float32)
    for pts, w, drop in trails:
        q = Q(pts)
        # gęsto próbkowana ścieżka, szerokość maleje w dół, u źródła rozlana plama
        segs = []
        for k in range(len(q) - 1):
            for j in range(8):
                f = j / 8
                segs.append((q[k][0] + (q[k + 1][0] - q[k][0]) * f, q[k][1] + (q[k + 1][1] - q[k][1]) * f))
        segs.append(q[-1])
        mm = np.zeros(sh, np.uint8)
        for i, (x, y) in enumerate(segs):
            f = i / max(1, len(segs) - 1)
            r = w * s * 0.5 * (1.35 - 0.6 * f)
            cv2.circle(mm, (int((x + spr.ax) * 16), int((y + spr.ay) * 16)), max(1, int(r * 16)), 255, -1, cv2.LINE_AA, 4)
        if drop:
            dx_, dy_, r = drop
            cv2.ellipse(mm, (int((cx + dx_ * s + spr.ax) * 16), int((cy + (dy_ - 1) * s + spr.ay) * 16)),
                        (int(r * s * 0.62 * 16), int(r * s * 0.85 * 16)), 0, 0, 360, 255, -1, cv2.LINE_AA, 4)
        bl = np.maximum(bl, to_f(mm))
    # krew wsiąka w szczelinę zębów (cienka smuga zamiast kałuży)
    bl = np.maximum(bl, polyline_mask(sh, Q([(-16, 63), (-6, 64), (5, 64), (15, 63)]), 2.4 * s, spr.ax, spr.ay))
    bl = cv2.GaussianBlur(bl, (0, 0), 0.6 * s)
    spr.over(grow(bl, 1.1 * s) * 0.9, P["scab-deep"])
    spr.over(bl, P["scab"])
    spr.over(np.clip(bl * (1 - shift(bl, -1.4 * s, 0)), 0, 1) * 0.0 + np.clip(shrink(bl, 1.0 * s) * (1 - shift(bl, 1.6 * s, 0.5 * s)), 0, 1) * 0.8,
             P["blood"])


def skull_eyes(s=SK_S, cy=SK_Y):
    return [(-21 * s, cy + 10 * s), (21 * s, cy + 10 * s)]


# ---------------------------------------------------------------- karta
def build_front_dark(s, q):
    def inner(s, q, am, iw, ih):
        yy, xx = np.mgrid[0:s.h, 0:s.w].astype(np.float32)
        d = np.sqrt(((xx - s.ax) / (iw * 1.1)) ** 2 + ((yy - s.ay + 10 * q) / (ih * 0.9)) ** 2)
        u = np.clip(d, 0, 1)[..., None]
        s.over(am, P["scab-dark"] * (1 - u) * 0.95 + P["void-deep"] * u)
        ang = np.arctan2(yy - s.ay, xx - s.ax)
        rays = (np.sin(ang * 9) > 0.35).astype(np.float32) * np.clip(1 - d, 0, 1) * 0.3
        s.over(am * rays, P["scab"])
        n = cv2.resize(noise_tex()[100:356, 60:316], (s.w, s.h), interpolation=cv2.INTER_CUBIC)
        s.over(am * smooth(0.55, 0.9, n) * 0.5, P["void-deep"])
        tmp = Sprite(s.w, s.h, s.ax, s.ay)
        hourglass(tmp, 0, -6 * q, 238 * q, 64 * q, frame_c="flesh-dark", glass_c="bone-shade", sand_c="scab", lw=3 * q)
        s.over(tmp.a * am * 0.9, tmp.rgb / np.maximum(tmp.a[..., None], 1e-4))
        sk = Sprite(s.w, s.h, s.ax, s.ay)
        skull_dark(sk, 0, SK_Y * q, SK_S * q)
        s.over(sk.a * np.maximum(am, (yy - s.ay > 0)), sk.rgb / np.maximum(sk.a[..., None], 1e-4))
        # winieta wewnętrzna – czaszka z ciemności
        v = np.clip((d - 0.55) / 0.45, 0, 1) * am
        s.over(v * 0.7, P["void-deep"])
    A.card_frame(s, q, inner)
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
    s.over(z, P["bone-shade"])


def build_eyes(s, q):
    """Warstwa add: żar w oczodołach (kształt oczodołu × radialny), rdzeń bone-shade."""
    yy, xx = np.mgrid[0:s.h, 0:s.w].astype(np.float32)
    socks = np.zeros(s.a.shape, np.float32)
    k = SK_S * q
    for sg in (-1, 1):
        socks = np.maximum(socks, poly_mask(s.a.shape, [(sg * x * k, SK_Y * q + y * k) for x, y in SOCK], s.ax, s.ay))
    socks = cv2.GaussianBlur(socks, (0, 0), 2 * q)
    for ex, ey in skull_eyes():
        r = np.sqrt(((xx - s.ax - ex * q) / (16 * q)) ** 2 + ((yy - s.ay - ey * q) / (12 * q)) ** 2)
        s.over(np.clip(1 - r, 0, 1) ** 1.5 * socks, P["blood"])
        s.over(np.clip(1 - r * 2.2, 0, 1) ** 1.6 * socks, P["bone-shade"])
        s.over(np.clip(1 - r * 4.5, 0, 1) ** 2 * 0.8, P["bone"])
        # aureola poza oczodołem (rozlany żar)
        s.over(np.clip(1 - r / 2.2, 0, 1) ** 2.2 * 0.55 * (1 - socks), P["scab"])


# ---------------------------------------------------------------- łańcuchy
def link_mask(shape, c, ang, link, th, flat, ss):
    m = np.zeros(shape, np.uint8)
    ax = (int(link * 0.55 * 16 * ss), int(link * (0.12 if flat else 0.32) * 16 * ss))
    cv2.ellipse(m, (int(c[0] * 16 * ss), int(c[1] * 16 * ss)), ax, ang, 0, 360, 255, int(th * ss), cv2.LINE_AA, 4)
    return to_f(m)


def draw_link(sp, c, ang, link, th, flat, ss, arc=(0, 360)):
    def mk(t, a0, a1):
        m = np.zeros(sp.a.shape, np.uint8)
        ax = (int(link * 0.55 * 16 * ss), int(link * (0.12 if flat else 0.32) * 16 * ss))
        cv2.ellipse(m, (int(c[0] * 16 * ss), int(c[1] * 16 * ss)), ax, ang, a0, a1, 255, max(1, int(t * ss)), cv2.LINE_AA, 4)
        return to_f(m)
    sp.over(mk(th + 5, *arc), P["ink"])
    sp.over(mk(th, *arc), P["ash-light"])
    if not flat:
        a0, a1 = max(arc[0], 200), min(arc[1], 290)
        if a1 > a0:
            sp.over(mk(max(2, th // 3), a0, a1), P["bone-shade"])
        a0, a1 = max(arc[0], 20), min(arc[1], 110)
        if a1 > a0:
            sp.over(mk(max(2, th // 3), a0, a1) * 0.8, P["iron-shadow"])
    # rdza
    sp.over(mk(th * 0.5, *arc) * 0.35, P["scab-dark"])


def chain_sprite(L=554, link=28, th=7, ss=2):
    w, h = L + 46, 48
    sp = Sprite(w * ss, h * ss)
    step = link * 0.78
    n = int(L / step) + 1
    x0 = (w - (n - 1) * step) / 2
    for i in range(n):
        draw_link(sp, (x0 + i * step, h / 2), 0, link, th, i % 2 == 1, ss)
    return down(sp, w, h)


def link_part(flat, ss=2):
    w = 46
    sp = Sprite(w * ss, w * ss)
    draw_link(sp, (w / 2, w / 2), 0, 28, 7, flat, ss)
    return down(sp, w, w)


def shard_part(i, ss=2):
    w = 34
    sp = Sprite(w * ss, w * ss)
    arcs = [(30, 160), (190, 300), (100, 230), (250, 400)]
    draw_link(sp, (w / 2 + (3 if i % 2 else -3), w / 2), 15 * i, 24, 7, False, ss, arc=arcs[i])
    return down(sp, w, w)


def down(sp, w, h):
    out = Sprite(w, h)
    out.rgb = cv2.resize(sp.rgb, (w, h), interpolation=cv2.INTER_AREA)
    out.a = cv2.resize(sp.a, (w, h), interpolation=cv2.INTER_AREA)
    return out


# ---------------------------------------------------------------- efekty
def rays_part(Rpx=480, scale=2):
    """Wachlarz promieni jak w wariancie A (rays scab + blood), w skali 1/2 (display_scale 2)."""
    n = Rpx
    sp = Sprite(n, n)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    dx, dy = (xx - n / 2 + 0.5) * scale, (yy - n / 2 + 0.5) * scale
    r = np.sqrt(dx * dx + dy * dy) + 1e-3
    for (cnt, r0, r1, rot, col, k, width, var, seed) in ((16, 90, 460, 0.0, "scab", 0.85, 0.55, 0.35, 3),
                                                       (16, 90, 400, 11.25, "blood", 0.75, 0.28, 0.45, 4)):
        ang = np.arctan2(dy, dx) - math.radians(rot)
        f = (ang / (2 * math.pi) * cnt) % 1.0
        idx = np.floor((ang / (2 * math.pi) * cnt) % cnt).astype(np.int32)
        rng = np.random.default_rng(seed)
        lens = 1 - var * rng.random(cnt).astype(np.float32)
        ray = smooth(0.0, 0.08, (width / 2) - np.abs(f - 0.5))
        rl = r1 * lens[np.clip(idx, 0, cnt - 1)]
        fall = np.clip(1 - (r - r0) / np.maximum(rl - r0, 1), 0, 1) ** 1.3 * smooth(r0 * 0.5, r0, r)
        sp.over(ray * fall * k, P[col])
    return sp


def glow_part(n=256, power=1.6):
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    r = np.sqrt((xx - n / 2 + 0.5) ** 2 + (yy - n / 2 + 0.5) ** 2) / (n / 2)
    return white(np.clip(1 - r, 0, 1) ** power)


def ring_part(n=512, R=240, th=22):
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    r = np.sqrt((xx - n / 2 + 0.5) ** 2 + (yy - n / 2 + 0.5) ** 2)
    return white(np.clip(1 - np.abs(r - R) / th, 0, 1) ** 0.8)


def crack_parts(seed, n=760):
    rng = np.random.default_rng(seed)
    paths = crack_paths(rng, n / 2, n / 2, 9, 200, 330)
    m_ink, m_hi = np.zeros((n, n), np.uint8), np.zeros((n, n), np.uint8)
    for pts in paths:
        arr = np.round(np.array(pts) * 16).astype(np.int32)
        cv2.polylines(m_ink, [arr], False, 255, 5, cv2.LINE_AA, 4)
        cv2.polylines(m_hi, [arr + np.array([-16, -16])], False, 255, 1, cv2.LINE_AA, 4)
    sp = Sprite(n, n)
    sp.over(to_f(m_ink), P["void-deep"])
    sp.over(to_f(m_hi) * 0.9, P["flesh-dark"])
    g = cv2.GaussianBlur(to_f(m_ink), (0, 0), 8)
    g = np.clip(g / max(1e-4, g.max()) * 1.6, 0, 1)
    return sp, white(g)


def smoke_part(n=256):
    nt = noise_tex()
    a = nt[37:293, 91:347]
    b = nt[211:467, 13:269]
    m = smooth(0.18, 0.62, a * b * 1.6)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    e = np.clip(1 - np.sqrt(((xx - n / 2) / (n / 2)) ** 2 + ((yy - n / 2) / (n / 2)) ** 2), 0, 1)
    m = cv2.GaussianBlur(m * e ** 0.7, (0, 0), 2)
    return white(m)


def ember_part(n=24):
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    r = np.sqrt((xx - n / 2 + 0.5) ** 2 + (yy - n / 2 + 0.5) ** 2) / (n / 2)
    sp = Sprite(n, n)
    sp.over(np.clip(1 - r, 0, 1) ** 2.2 * 0.75, P["blood"])
    sp.over(np.clip(1 - r * 3.2, 0, 1) ** 0.8, P["bone-shade"])
    return sp


def quad_part(w, h, pts, ss=4):
    m = poly_mask((h * ss, w * ss), [(x * ss, y * ss) for x, y in pts])
    return white(cv2.resize(m, (w, h), interpolation=cv2.INTER_AREA))


def drop_part(ss=4):
    w, h = 14, 30
    s = Sprite(w * ss, h * ss, 7 * ss, 22 * ss)
    m = poly_mask(s.a.shape, ell_pts(0, 0, 5 * ss, 6.5 * ss), s.ax, s.ay)
    m = np.maximum(m, poly_mask(s.a.shape, [(-3.2 * ss, -2 * ss), (3.2 * ss, -2 * ss), (0.6 * ss, -21 * ss), (-0.6 * ss, -21 * ss)], s.ax, s.ay))
    s.over(grow(m, 1.5 * ss), P["scab-deep"])
    s.over(m, P["blood"])
    s.over(poly_mask(s.a.shape, ell_pts(-1.8 * ss, -1.5 * ss, 1.3 * ss, 1.8 * ss), s.ax, s.ay) * 0.7, P["bone-shade"])
    out = Sprite(w, h, 7, 22)
    out.rgb = cv2.resize(s.rgb, (w, h), interpolation=cv2.INTER_AREA)
    out.a = cv2.resize(s.a, (w, h), interpolation=cv2.INTER_AREA)
    return out


def drip_part(ss=4):
    w, h = 24, 48
    s = Sprite(w * ss, h * ss, 12 * ss, 0)
    r = 7
    m = poly_mask(s.a.shape, [(-10 * ss, 0), (10 * ss, 0), (r * 0.55 * ss, (h - r - 3) * ss), (-r * 0.55 * ss, (h - r - 3) * ss)], s.ax, s.ay)
    m = np.maximum(m, poly_mask(s.a.shape, ell_pts(0, (h - r * 1.2) * ss, r * 0.85 * ss, r * ss), s.ax, s.ay))
    s.over(grow(m, 1.5 * ss), P["scab-deep"])
    s.over(m, P["blood"])
    s.over(np.clip(m - shift(m, 2 * ss, 0), 0, 1) * 0.5, P["scab"])
    out = Sprite(w, h, 12, 0)
    out.rgb = cv2.resize(s.rgb, (w, h), interpolation=cv2.INTER_AREA)
    out.a = cv2.resize(s.a, (w, h), interpolation=cv2.INTER_AREA)
    return out


# ---------------------------------------------------------------- kompozycja statyczna (Ogranicz ruch)
def place_on(cv, spr, x, y, sx=1.0, sy=1.0, rot=0.0, op=1.0, add=False, color=None):
    """Nakłada sprite (premultiplied) na płótno Sprite w (x, y) płótna; color = tint białej maski."""
    th = math.radians(rot)
    c, s = math.cos(th), math.sin(th)
    Am = np.array([[c * sx, -s * sy], [s * sx, c * sy]])
    t = np.array([x, y]) - Am @ np.array([spr.ax, spr.ay])
    M = np.hstack([Am, t[:, None]]).astype(np.float32)
    out = cv2.warpAffine(spr.rgba(), M, (cv.w, cv.h), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)
    rgb, a = out[..., :3] * op, out[..., 3] * op
    if color is not None:
        rgb = P[color] * a[..., None]
    if add:
        cv.rgb = np.minimum(cv.rgb + rgb, 1)
        cv.a = np.clip(cv.a + a * 0.5, 0, 1)
        cv.rgb = np.minimum(cv.rgb, cv.a[..., None])
    else:
        cv.rgb = rgb + cv.rgb * (1 - a[..., None])
        cv.a = a + cv.a * (1 - a)
    cv._rgba = None


def static_part(lang, S, cx=480, cy=650):
    """Płótno 960×1000, zaczep = C (punkt C kontraktu)."""
    cv = Sprite(960, 1000, cx, cy)
    card = (cx, cy - 174)
    place_on(cv, S["glow"], card[0], card[1], 420 / 128, 420 / 128, op=0.55, color="scab")
    place_on(cv, S["rays"], card[0], card[1], 2, 2, rot=14 * 1.5)
    place_on(cv, S["glow"], card[0], card[1], 260 / 128, 260 / 128, op=0.35, add=True, color="blood")
    place_on(cv, S["card_glow"], card[0], card[1], op=0.3, add=True, color="blood")
    place_on(cv, S["front"], card[0], card[1])
    place_on(cv, S["eyes"], card[0], card[1], op=0.7, add=True)
    big, small, sub = S["big_" + lang], S["small_" + lang], S["plaque_" + lang]
    place_on(cv, big, cx, cy + 152, rot=-5)
    place_on(cv, small, cx, cy + 38, rot=-5)
    place_on(cv, sub, cx, cy + 276)
    for i in range(3):
        place_on(cv, S["chev"], cx + sub.chev_dx + i * 22 + 4, cy + 276, op=0.5 + 0.25 * i)
    return cv


# ---------------------------------------------------------------- arkusz
def sheet(path):
    bgc = (P["void"] * 0.6 + P["void-2"] * 0.4)
    items = [(k, e) for k, e in PARTS.items()]
    # porównanie czaszki: stara (wariant A) vs nowa, ×2
    old = A.FRONT
    new = PARTS["card_front"]["_spr"]
    cells = []

    def tile(spr, scale=1.0, label="", white_c=None, add_on=None):
        img = spr.rgba().copy()
        a = img[..., 3:4]
        rgb = img[..., :3]
        if white_c is not None:
            rgb = P[white_c] * a
        if add_on is not None:
            base = add_on.rgba()
            rgb = np.minimum(base[..., :3] * (1 - 0) + rgb, 1)
            a = np.maximum(base[..., 3:4], a)
        w, h = int(spr.w * scale), int(spr.h * scale)
        rgb = cv2.resize(rgb, (w, h), interpolation=cv2.INTER_CUBIC if scale > 1 else cv2.INTER_AREA)
        a = cv2.resize(a[..., 0], (w, h), interpolation=cv2.INTER_CUBIC if scale > 1 else cv2.INTER_AREA)[..., None]
        out = np.clip(rgb + bgc * (1 - np.clip(a, 0, 1)), 0, 1)
        return out, label

    cells.append(tile(old, 2, "PRZED: awers wariantu A x2"))
    cells.append(tile(new, 2, "PO: card_front (mroczniej) x2"))
    cells.append(tile(new, 2, "PO + card_eyes (add) x2", add_on=None))
    # ostatnia z nałożonym żarem
    eyes = PARTS["card_eyes"]["_spr"]
    comb = Sprite(new.w, new.h)
    comb.rgb = np.minimum(new.rgb + eyes.rgb, 1)
    comb.a = new.a
    cells[-1] = tile(comb, 2, "PO + card_eyes (add) x2")
    for k, e in items:
        if k in ("card_front",):
            continue
        spr = e["_spr"]
        sc = 1.0
        if max(spr.w, spr.h) > 600:
            sc = 600 / max(spr.w, spr.h)
        if max(spr.w, spr.h) < 60:
            sc = 3.0
        wc = e.get("tint", "").split("/")[0].strip() if e.get("tint") else None
        cells.append(tile(spr, sc, "%s %dx%d%s" % (k, spr.w, spr.h, " (" + e["tint"] + ")" if wc else ""), white_c=wc or None))
    # rozkład w wierszach
    from PIL import ImageDraw, ImageFont
    Wsh = 2600
    rows, row, x, rh = [], [], 0, 0
    for img, lab in cells:
        w, h = img.shape[1], img.shape[0] + 22
        if x + w + 16 > Wsh and row:
            rows.append((row, rh))
            row, x, rh = [], 0, 0
        row.append((img, lab, x))
        x += w + 16
        rh = max(rh, h)
    rows.append((row, rh))
    Htot = sum(r[1] + 16 for r in rows) + 16
    canvas = np.zeros((Htot, Wsh, 3), np.float32) + P["ink"]
    labels = []
    y = 16
    for row, rh in rows:
        for img, lab, x in row:
            canvas[y + 22:y + 22 + img.shape[0], x + 8:x + 8 + img.shape[1]] = img
            labels.append((x + 8, y + 2, lab))
        y += rh + 16
    im = Image.fromarray((canvas * 255 + 0.5).astype(np.uint8))
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype("/usr/share/fonts/opentype/inter/InterDisplay-ExtraBoldItalic.otf", 15)
    for x, y, lab in labels:
        d.text((x, y), lab, fill=(232, 220, 196), font=f)
    im.save(path)
    print("arkusz", path, im.size)


# ---------------------------------------------------------------- main
def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(os.path.dirname(META), exist_ok=True)
    S = {}
    cw, ch = CW + 30, CH + 50
    S["back"] = ss_sprite(A.build_back, cw, ch, ss=3)
    save("card_back", S["back"], "rewers karty (kratka, medalion z klepsydrą, rama bordo); spadek i drżenie")
    S["front"] = ss_sprite(build_front_dark, cw, ch, ss=3)
    save("card_front", S["front"], "awers karty XIII: mroczna czaszka (pęknięcia, krew z oczodołów i spod zębów, żar w głębi) na klepsydrze")
    S["eyes"] = ss_sprite(build_eyes, cw, ch, ss=3)
    save("card_eyes", S["eyes"], "żar oczu (ten sam kadr co awers, ta sama transformacja); alfa = pulse 0.55 + 0.3·sin(2π(t−1.3)/0.75)",
         blend="add", extra={"eyes": [[round(x, 1), round(y, 1)] for x, y in skull_eyes()]})
    m = np.zeros((ch + 100, cw + 100), np.float32)
    m[50:50 + ch, 50:50 + cw] = S["back"].a
    g = cv2.GaussianBlur(m, (0, 0), 18)
    g = g / g.max() * (1 - np.clip(m, 0, 1))
    S["card_glow"] = white(np.clip(g * 1.4, 0, 1))
    save("card_glow", S["card_glow"], "miękka poświata wokół karty (biała maska, tylko na zewnątrz)", blend="add", tint="blood")
    S["chain"] = chain_sprite()
    save("chain", S["chain"], "łańcuch napięty wzdłuż X (ogniwa naprzemiennie owal / bokiem); 2 sztuki po przekątnych karty, ±50.9°")
    S["link_a"] = link_part(False)
    save("link_a", S["link_a"], "ogniwo owalne – powielanie i lot po pęknięciu")
    S["link_b"] = link_part(True)
    save("link_b", S["link_b"], "ogniwo bokiem – powielanie i lot po pęknięciu")
    for i in range(4):
        S["shard_%d" % i] = shard_part(i)
        save("shard_%d" % i, S["shard_%d" % i], "odłamek pękniętego ogniwa")
    for lang in ("pl", "en"):
        sm, bg_, sub = TEXT[lang]
        small = title_sprite(sm, 58, face=("bone-shade", "flesh", "flesh-dark"), inner=("blood", 5), outer=("ink", 4), extrude=("scab-deep", 7))
        big = title_sprite(bg_, 150, face=("bone", "bone-shade", "blood"), inner=("blood", 9), outer=("ink", 6), extrude=("scab-deep", 16))
        plq = plaque_sprite(sub, 28)
        plq.chev_dx = float(plq.chev_x - 30)
        S["small_" + lang], S["big_" + lang], S["plaque_" + lang] = small, big, plq
        save("title_small_" + lang, small, "„%s” – wjazd z lewej (−280 px) po uderzeniu dużego słowa" % sm, lang=lang)
        save("title_big_" + lang, big, "„%s” – nalot z 2.7× i punch (T 1.10 s)" % bg_, lang=lang)
        save("title_echo_" + lang, white(big.a, ax=big.ax, ay=big.ay), "kontur-echo „%s” (biała maska)" % bg_, tint="blood", lang=lang)
        save("title_face_" + lang, white(big.face, ax=big.ax, ay=big.ay), "lico liter „%s” – maska przelotu światła (add bone)" % bg_,
             blend="add", tint="bone", lang=lang)
        save("plaque_" + lang, plq, "tabliczka „%s” bez strzałek; strzałki od x = SUB.x + chevron_dx" % sub, lang=lang,
             extra={"chevron_dx": round(plq.chev_dx, 1)})
    S["chev"] = chevron_sprite(16)
    save("chevron", S["chev"], "strzałka ku wajsze (×3, biegną w prawo)")
    S["rays"] = rays_part()
    save("fx_rays", S["rays"], "wachlarz 16+16 promieni (scab szerokie, blood wąskie), promień 460 px ekranu; obrót 14°/s", display_scale=2)
    S["glow"] = glow_part()
    save("fx_glow", S["glow"], "miękka poświata radialna (biała maska); skala = R / 128", blend="add", tint="blood / scab / bone / bone-shade")
    save("fx_ring", ring_part(), "pierścień fali (biała maska, promień 240, grubość ~22); skala = R / 240", tint="flesh-dark / blood / scab")
    for i, seed in enumerate((11, 23, 37)):
        sp, gl = crack_parts(seed)
        save("fx_crack_%d" % i, sp, "pęknięcia ekranu, wariant %d (rosną skalą 0.15 → 1 od środka)" % i)
        save("fx_crack_glow_%d" % i, gl, "żar w pęknięciach, wariant %d (biała maska)" % i, blend="add", tint="blood")
    save("fx_smoke", smoke_part(), "kłąb dymu (biała maska); 2 kłęby rozciągnięte na kompozycję", tint="scab-deep / void-deep")
    save("p_ember", ember_part(), "iskra żaru (rdzeń bone-shade, aureola krwi)", blend="add")
    save("p_ash", quad_part(14, 10, [(1, 5), (6, 1), (13, 4), (8, 9)]), "płatek popiołu (biała maska)", tint="ash-light / flesh-dark")
    save("p_chip", quad_part(14, 14, [(1, 7), (7, 1), (13, 5), (10, 13), (4, 12)]), "odłamek tynku (biała maska)", tint="flesh-dark")
    save("p_drop", drop_part(), "kropla krwi ze smugą (obrót do kierunku ruchu, rozciąganie Y wg prędkości); zaczep = środek kropli")
    save("drip", drip_part(), "sopel krwi z krawędzi napisu (zaczep = góra; skala Y rośnie 0.15 → 1)")
    for lang in ("pl", "en"):
        save("static_" + lang, static_part(lang, S), "Ogranicz ruch: cała kompozycja w spoczynku; zaczep = punkt C", lang=lang)
    meta = {"_contract": {"C": "(field_right / 2, 470)", "card": [0, -174], "small": [0, 38], "big": [0, 152], "sub": [0, 276],
                          "title_rot": -5, "crack": [0, -134], "ready_s": 1.40, "snd_at": 1.10, "exit_s": 0.60,
                          "readme": "art/anim_v3/reels_bonus_src/komunikat/README.md#v6"}}
    for k, e in PARTS.items():
        meta[k] = {kk: vv for kk, vv in e.items() if kk != "_spr"}
    with open(META, "w", encoding="utf-8") as fh:
        json.dump(meta, fh, ensure_ascii=False, indent=1)
        fh.write("\n")
    tot = sum(os.path.getsize(os.path.join(OUT, e["file"])) for e in PARTS.values())
    print("%d części, %.2f MB -> %s" % (len(PARTS), tot / 1e6, os.path.relpath(OUT, REPO)))
    if "--sheet" in sys.argv:
        sheet(sys.argv[sys.argv.index("--sheet") + 1])


if __name__ == "__main__":
    main()
