#!/usr/bin/env python3
"""Ikony czterech kryształów – runda 2 (Grafik, 22.12.2026 – ROBOCZE): kamienie liczone jako bryły 3D.

Każdy kamień to bryła wypukła (płaszczyzny fasetek) albo kaboszon. Promień wchodzi w kamień, załamuje się, odbija od
tylnych fasetek i wraca do światła – stąd prawdziwe błyski szlifu. Render ×6, zmniejszenie do 128×128 (piksel 1:1),
jasność → rampa tokenów palety, obrys void. W kadrze 32 px ikona wypada dokładnie 1:4 (mipmapy).
Poprzednie wersje: art/v3/src/crystals_stare/ (runda 1 w podkatalogu).
Użycie: python3 art/v3/gen_crystal_icons.py [katalog na wszystkie warianty]
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
N, SS, RING = 128, 6, 3
S = N * SS
OUT = {
    "quartz": "assets/sprites/v3/resources/crystalQuartz.png",
    "garnet": "assets/sprites/v3/cellar/icon_crystal_garnet.png",
    "onyx": "assets/sprites/v3/resources/crystalOnyx.png",
    "opal": "assets/sprites/v3/resources/crystalOpal.png",
}
PICK = {"quartz": "a", "garnet": "b", "onyx": "b", "opal": "b"}  # wariant w grze
TOK = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
       for t in json.load(open(ROOT / "assets/palette/tokens.json"))["color"]["tokens"] if len(t["value"]) == 7}
# rampy: (jasność 0…1, od której zaczyna się odcień, token)
RED = [(0, "scab-deep"), (.12, "scab-dark"), (.27, "scab"), (.47, "blood"), (.68, "alarm"), (.90, "bone-shade"), (.96, "bone")]
PALE = [(0, "panel"), (.12, "ash-light"), (.25, "flesh-dark"), (.39, "flesh"), (.56, "bone-shade"), (.76, "bone")]
DARK = [(0, "void-deep"), (.12, "iron-shadow"), (.20, "void-2"), (.30, "wall-seam"), (.40, "panel"), (.53, "ash-light"),
        (.68, "flesh-dark"), (.78, "flesh"), (.87, "bone-shade"), (.94, "bone")]
MILK = [(0, "ash-light"), (.14, "flesh-dark"), (.34, "flesh"), (.56, "bone-shade"), (.78, "bone")]
FIRE = [(0, "scab"), (.45, "blood"), (.72, "alarm")]
BAYER = np.array([[0, 2], [3, 1]]) / 4 - .375

yy, xx = np.mgrid[0:S, 0:S]
PX, PY = (xx + .5) / S * 2 - 1, 1 - (yy + .5) / S * 2


def unit(v):
    v = np.asarray(v, float)
    return v / np.linalg.norm(v, axis=-1, keepdims=True)


KEY, KICK = unit((-.50, .66, .56)), unit((.55, -.72, .30))


def rot(ax=0.0, ay=0.0, az=0.0):
    ax, ay, az = np.radians((ax, ay, az))
    x = np.array([[1, 0, 0], [0, np.cos(ax), -np.sin(ax)], [0, np.sin(ax), np.cos(ax)]])
    y = np.array([[np.cos(ay), 0, np.sin(ay)], [0, 1, 0], [-np.sin(ay), 0, np.cos(ay)]])
    z = np.array([[np.cos(az), -np.sin(az), 0], [np.sin(az), np.cos(az), 0], [0, 0, 1]])
    return z @ y @ x


def env(d):
    """Otoczenie: duże okno światła z lewej-góry, mocny punkt, słabe światło od dołu, ciemno za kamieniem."""
    c, k = d @ KEY, d @ KICK
    return .10 + .16 * np.clip(d[..., 1], 0, 1) + 1.0 * np.exp(5 * (c - 1)) + 2.2 * np.exp(45 * (c - 1)) \
        + .45 * np.exp(5 * (k - 1)) + .25 * np.exp(14 * (d[..., 0] * .8 + d[..., 1] * .5 - 1)) \
        - .06 * np.clip(-d[..., 2], 0, 1)


class Body:
    """Bryła wypukła: n·x ≤ d. Wynik: maska, ściana, światło wewnątrz, światło powierzchni, normalna."""

    def __init__(self, planes, r=np.eye(3), at=(0, 0, 0)):
        self.n = np.array([unit(p[0]) for p in planes]) @ r.T
        self.d = np.array([p[1] for p in planes]) + self.n @ np.array(at, float)

    def render(self, ior=1.7, absorb=.5, bounces=5):
        n, d = self.n, self.d
        front, back = n[:, 2] > 1e-6, n[:, 2] < -1e-6
        z = np.stack([(d[i] - n[i, 0] * PX - n[i, 1] * PY) / n[i, 2] for i in np.where(front)[0]])
        zb = np.max([(d[i] - n[i, 0] * PX - n[i, 1] * PY) / n[i, 2] for i in np.where(back)[0]], 0)
        face = np.where(front)[0][z.argmin(0)]
        zf = z.min(0)
        on = zf > zb
        for i in np.where(~front & ~back)[0]:
            on &= n[i, 0] * PX + n[i, 1] * PY < d[i]
        p = np.stack([PX[on], PY[on], zf[on]], 1)
        nn = n[face[on]]
        cosi = nn[:, 2]
        eye = np.array([0, 0, -1.0])
        refl = eye + 2 * cosi[:, None] * nn
        fres = .07 + .93 * (1 - cosi) ** 5
        surf = fres * env(refl) + np.exp(26 * (refl @ KEY - 1)) * .5
        eta = 1 / ior
        k = np.sqrt(1 - eta ** 2 * (1 - cosi ** 2))
        ray = eta * eye + (eta * cosi - k)[:, None] * nn
        w, inner = 1 - fres, np.zeros(len(p))
        for _ in range(bounces):
            dn = ray @ n.T
            t = np.where(dn > 1e-6, (d - p @ n.T) / np.maximum(dn, 1e-6), 9e9)
            j, t = t.argmin(1), np.maximum(t.min(1), 0)
            p = p + ray * t[:, None]
            w = w * np.exp(-absorb * t)
            nj, c = n[j], dn[np.arange(len(j)), j]
            s2 = ior ** 2 * (1 - c ** 2)
            tir = s2 >= 1
            out = ior * ray - (ior * c - np.sqrt(np.clip(1 - s2, 0, 1)))[:, None] * nj
            rr = np.where(tir, 1, .07 + .93 * (1 - np.sqrt(np.clip(1 - s2, 0, 1))) ** 5)
            inner += w * (1 - rr) * env(out)
            w, ray = w * rr, ray - 2 * c[:, None] * nj
        inner += w * .12

        def full(v, fill=0.0):
            o = np.full((S, S) + v.shape[1:], fill)
            o[on] = v
            return o
        diff = np.clip(nn @ KEY, 0, 1) + .25 * np.clip(nn @ KICK, 0, 1)
        return on, np.where(on, face, -1), full(inner), full(surf), full(diff), full(nn), np.where(on, zf, -9)


def edges(face, r=2):
    """Miękka maska krawędzi fasetek (tylko między ścianami tej samej bryły)."""
    e = np.zeros((S, S), bool)
    for dy, dx in ((0, r), (r, 0)):
        a, b = face, np.roll(face, (dy, dx), (0, 1))
        e |= (a != b) & (a >= 0) & (b >= 0)
    im = Image.fromarray((e * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(1.6))
    return np.asarray(im) / 255


def noise(seed, cells):
    """Gładki szum 0…1 (siatka losowa, interpolacja dwusześcienna)."""
    g = np.random.default_rng(seed).random((cells, cells)).astype(np.float32)
    return np.clip(np.asarray(Image.fromarray(g).resize((S, S), Image.BICUBIC)), 0, 1)


def small(v):
    return np.asarray(Image.fromarray(v.astype(np.float32)).resize((N, N), Image.BOX))


def shade(lum, ramp, dither=.0):
    """Jasność (N×N) → tokeny; dithering 2×2 tylko w wąskim pasie przy progu."""
    b = np.tile(BAYER, (N // 2, N // 2)) * dither
    out = np.zeros((N, N, 3), np.uint8)
    for start, tok in ramp:
        out[(lum + b >= start) | (start == 0)] = TOK[tok]
    return out


def tidy(px, on):
    """Samotny piksel przejmuje najczęstszą barwę sąsiadów."""
    src = px.copy()
    for y, x in zip(*np.where(on)):
        ys, xs = slice(max(0, y - 1), y + 2), slice(max(0, x - 1), x + 2)
        near = src[ys, xs][on[ys, xs]]
        same = (near == src[y, x]).all(1)
        if same.sum() <= 1 and len(near) > 1:
            u, c = np.unique(near[~same], axis=0, return_counts=True)
            px[y, x] = u[c.argmax()]
    return px


def finish(px, on, ring=RING):
    a = np.zeros((N, N, 4), np.uint8)
    a[on] = np.dstack([tidy(px, on), np.full((N, N), 255, np.uint8)])[on]
    # obrys okrągłym pędzlem – równa grubość także po skosie
    k = np.hypot(*np.mgrid[-ring:ring + 1, -ring:ring + 1]) <= ring + .3
    pad = np.pad(on, ring)
    grown = np.zeros((N, N), bool)
    for dy, dx in zip(*np.where(k)):
        grown |= pad[dy:dy + N, dx:dx + N]
    a[grown & ~on] = TOK["void"] + (255,)
    return Image.fromarray(a)


def norm(v, on, lo=2, hi=98):
    a, b = np.percentile(v[on], (lo, hi))
    return np.clip((v - a) / (b - a), 0, 1.05)


# --- Granat ---------------------------------------------------------------------------------------------------------
def cut_gem(planes, r, at, absorb, mix=(.62, .30, .55), gamma=1.0, lift=0.0, vein=.20):
    on, face, inner, surf, diff, _, _ = Body(planes, r, at).render(1.76, absorb)
    lum = lift + mix[0] * norm(inner, on) ** gamma + mix[1] * diff + mix[2] * surf
    lum = lum + edges(face) * (vein * diff + .04)
    o = small(on.astype(float)) > .5
    return finish(shade(small(np.clip(lum, 0, 1.05)), RED, .03), o)


def top_cut(rx, ry, sides=8, table=.52, crown=.30, pav=.62, k=1.0):
    """Owalny szlif widziany z góry (oś z): tafla, gwiazdy, fasety główne i rondysty, pod spodem pawilon."""
    pl = [((0, 0, 1), crown)]
    for i in range(sides * 2):
        a = np.pi * i / sides
        c, s = np.cos(a) / rx, np.sin(a) / ry
        main = i % 2 == 0
        f = 1 / np.hypot(c, s)  # skala: płaszczyzna styczna do elipsy
        pl.append(((c, s, 0), f if main else f * .985))
        for r0, h0, r1, h1, use in ((1.0, .05, table, crown, main), (.80, .180, table * .93, crown, not main),
                                    (1.0, .05, .72, .225, not main), (1.0, -.05, .12, -pav, main),
                                    (1.0, -.05, .30, -pav * .80, not main)):
            if use:  # płaszczyzna przez promienie r0 (wys. h0) i r1 (wys. h1)
                m = (r0 - r1) / (h1 - h0)
                nv = np.array([c, s, m]) if h1 > h0 else np.array([c, s, m])
                pl.append((nv, (r0 + m * h0) / np.linalg.norm(nv)))
    return pl


def garnet_a():
    return cut_gem(top_cut(.92, .80), rot(-7, 5, -14), (0, 0, 0), .22, (.62, .50, .50), .75, .06, .30)


def garnet_b():
    """Naturalny kryształ granatu: dwunastościan rombowy ze ściętymi krawędziami."""
    pl = []
    for i in range(3):
        for s in (-1, 1):
            for t in (-1, 1):
                v = [0.0, 0.0, 0.0]
                v[i], v[(i + 1) % 3] = s, t
                pl.append((v, .76))
    for s in (-1, 1):
        for t in (-1, 1):
            for u in (-1, 1):
                for j in range(3):
                    v = [s, t, u]
                    v[j] *= 2
                    pl.append((v, .815))
    return cut_gem(pl, rot(22, 28, 6), (0, 0, 0), .42, (.52, .58, .60), .9, .04, .34)


# --- Kwarc ----------------------------------------------------------------------------------------------------------
def prism(w, length, tip, twist=0.0, tips=None):
    """Słupek sześciokątny wzdłuż +y: podstawa w y=0, ostrze z nierównych ścian (jak w prawdziwym kwarcu)."""
    pl = [((0, -1, 0), 0.0)]
    tips = tips or (0, .10, .02, .12, .0, .08)
    for i in range(6):
        a = np.radians(60 * i + twist)
        c, s = np.cos(a), np.sin(a)
        pl.append(((c, 0, s), w * (1 + (.06 if i % 2 else 0))))
        m = np.hypot(tip, w)
        pl.append(((c * tip, w, s * tip), (w * (length + tip) - w * tips[i] * tip) / m))
    return pl


def cluster(parts):
    lum, on, order = np.zeros((S, S)), np.zeros((S, S), bool), np.zeros((S, S), int)
    for idx, (planes, r, at, dim) in enumerate(parts):
        o, face, inner, surf, diff, _, _ = Body(planes, r, at).render(1.55, .22)
        v = .10 + .50 * norm(inner, o) ** .8 + .50 * diff + .60 * surf
        e = edges(face)
        v = v + e * (.30 * diff + .04)
        along = np.clip((PY - at[1]) / .5, 0, 1)
        v = v * (.70 + .30 * along) * dim  # u nasady mętniej i ciemniej
        # cień przylegania na słupkach z tyłu
        sh = np.asarray(Image.fromarray((o * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(14))) / 255
        lum = lum * (1 - .75 * np.where(o, 0, sh))
        lum[o], on[o], order[o] = v[o], True, idx + 1
    s_on, s_lum = small(on.astype(float)) > .5, small(np.clip(lum, 0, 1.05))
    px = shade(s_lum, PALE, .03)
    # cienki kontur między słupkami
    od = np.asarray(Image.fromarray(order.astype(np.uint8)).resize((N, N), Image.NEAREST))
    gap = np.zeros((N, N), bool)
    for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
        b = np.roll(od, (dy, dx), (0, 1))
        gap |= (b > od) & (od > 0)
    px[gap & s_on] = TOK["void-2"]
    return finish(px, s_on)


def quartz_a():
    b = -.82
    return cluster([
        (prism(.15, .74, .28, 10), rot(12, 0, 34), (-.16, b, -.3), .86),
        (prism(.15, .70, .28, 25), rot(12, 0, -36), (.18, b, -.3), .74),
        (prism(.20, 1.02, .34, 20), rot(8, 0, 14), (-.13, b, -.2), .92),
        (prism(.17, .92, .30, 0), rot(8, 0, -17), (.20, b, -.1), .80),
        (prism(.255, 1.30, .42, 12), rot(8, 0, -2), (.02, b, .1), 1.0),
        (prism(.14, .42, .24, 5), rot(16, 0, 24), (-.30, b, .4), 1.0),
        (prism(.15, .50, .25, 30), rot(16, 0, -20), (.32, b, .4), .92),
        (prism(.12, .30, .20, 18), rot(20, 0, 3), (-.03, b, .6), 1.0),
    ])


def quartz_b():
    b = -.80
    return cluster([
        (prism(.17, .80, .30, 10), rot(10, 0, -40), (.02, b, -.3), .80),
        (prism(.19, .86, .34, 22), rot(10, 0, 32), (.02, b, -.2), .92),
        (prism(.33, 1.22, .50, 14), rot(12, 0, -9), (-.06, b, .1), 1.0),
        (prism(.17, .46, .28, 5), rot(16, 0, 22), (-.22, b, .4), 1.0),
        (prism(.16, .40, .26, 28), rot(16, 0, -28), (.24, b, .4), .92),
    ])


# --- Onyks ----------------------------------------------------------------------------------------------------------
def bands(t, bright):
    """Warstwy onyksu: jasność podstawy wzdłuż t (0 = czerń)."""
    v = np.zeros_like(t)
    for at, w, k in bright:
        v = np.maximum(v, k * np.clip((w - np.abs(t - at)) / .012, 0, 1))
    return v


def onyx_a():
    """Ośmiokątny szlif schodkowy: czarna tafla, jasne warstwy przechodzące przez wszystkie stopnie."""
    pl = [((0, 0, 1), .26), ((0, 0, -1), .26)]
    for i in range(8):
        a = np.radians(45 * i)
        c, s = np.cos(a), np.sin(a)
        far = (.90, .86, .72, .86)[i % 4]
        pl.append(((c, s, 0), far))
        for r0, h0, r1, h1 in ((0, .02, .13, .16), (.13, .16, .30, .26)):
            m = (r1 - r0) / (h1 - h0)
            pl.append(((c, s, m), (far - r0 + m * h0) / np.hypot(1, m)))
    r = rot(-13, 11, -7)
    on, face, _, surf, diff, nn, z = Body(pl, r).render(1.55, 9, 1)
    q = np.stack([PX, PY, np.where(on, z, 0)], -1) @ r
    t = q[..., 1] * .92 - q[..., 0] * .42 + q[..., 2] * .5 + .07 * (noise(4, 5) - .5) + .02 * (noise(9, 14) - .5)
    v = bands(t, ((.02, .085, 1.0), (-.13, .018, .66), (-.27, .040, .84), (.27, .024, .62), (.40, .012, .5),
                  (-.46, .02, .5)))
    table = nn @ r[:, 2] > .99
    lit = np.where(table, .86, .30 + .72 * diff)
    u, w = q[..., 0], q[..., 1]
    g = w * .8 - u * .9
    gloss = np.where(table, .30 * np.clip((g - .26) / .22, 0, 1) * (np.abs(g - .66) > .04), 0)
    lum = v * lit + (1 - v) * (.05 + .46 * diff ** 1.6 * ~table) + gloss * (1 - .5 * v) + .8 * surf * ~table
    lum = lum + edges(face) * (.12 + .42 * diff)
    o = small(on.astype(float)) > .5
    return finish(shade(small(np.clip(lum, 0, 1.05)), DARK, .03), o)


def dome(rx, ry, tilt, flat=1.0, shape=None):
    """Kaboszon: elipsoida (albo kształt `shape(u,v)` = odległość 0…1) → maska, normalna, u, v, r."""
    a = np.radians(tilt)
    u, v = (PX * np.cos(a) + PY * np.sin(a)) / rx, (-PX * np.sin(a) + PY * np.cos(a)) / ry
    r = np.hypot(u, v) if shape is None else shape(u, v)
    on = r < 1
    h = np.sqrt(np.clip(1 - np.clip(r, 0, 1) ** 2.6, 0, 1)) * flat
    gy, gx = np.gradient(h, 2 / S)
    n = unit(np.stack([-gx, gy, np.ones_like(h)], -1))
    return on, n, u, v, r


def gloss_of(n):
    refl = np.array([0, 0, -1.0]) + 2 * n[..., 2:3] * n
    return np.exp(22 * (refl @ KEY - 1)), np.exp(9 * (refl @ KICK - 1)), refl


def onyx_b():
    on, n, u, v, r = dome(.90, .68, 14, .62)
    d = np.clip(n @ KEY, 0, 1)
    spec, kick, refl = gloss_of(n)
    t = v * .75 + .10 * np.sin(u * 2.2 + .6) + u * .12 + .22 * (r ** 2 - .4) * np.sign(v) * .4 + .06 * (noise(3, 5) - .5)
    b = bands(t, ((.05, .11, 1.0), (-.125, .022, .7), (-.30, .055, .9), (.30, .035, .7), (.47, .015, .6), (-.50, .025, .6)))
    lum = b * (.42 + .62 * d) + (1 - b) * (.03 + .32 * d ** 2) + .42 * kick * (r > .6)
    lum += .30 * np.clip((r - .86) / .10, 0, 1) * np.clip(n[..., 0] * .6 - n[..., 1] * .8, 0, 1)  # światło odbite na brzegu
    lum = np.where(spec > .62, 1.05, lum + .45 * spec)
    o = small(on.astype(float)) > .5
    return finish(shade(small(np.clip(lum, 0, 1.05)), DARK, .04), o)


# --- Opal -----------------------------------------------------------------------------------------------------------
def crescent(r, th, at, span, r0, w, wave=0.0):
    """Sierp wzdłuż brzegu kamienia: 1 w środku, 0 na krawędzi; zwęża się ku końcom."""
    da = (th - np.radians(at) + np.pi) % (2 * np.pi) - np.pi
    k = np.sqrt(np.clip(1 - (da / np.radians(span)) ** 2, 0, 1))
    return np.where(k > 0, 1 - np.abs(r - r0 - wave * np.sin(da * 3.1 + 1)) / np.maximum(w * k, 1e-3), -9)


def opal(on, n, u, v, r, seed):
    """Mleczny, przeświecający kaboszon z ogniem w głębi: światło wpada z lewej-góry i zbiera się przy przeciwnym
    brzegu – mleko przechodzi miękkimi falami w żar, na granicy cienki ślad zieleni."""
    d = np.clip(n @ KEY, 0, 1)
    spec, kick, _ = gloss_of(n)
    th = np.arctan2(PY, PX)
    soft = noise(seed, 5) - .5
    lum = .24 + .58 * d + .10 * soft - .26 * np.clip((r - .80) / .20, 0, 1) ** 1.5
    o = small(on.astype(float)) > .5
    hot = small(spec) > .50
    glint = small(crescent(r, th, 142, 40, .80, .035)) > 0
    lum = small(np.minimum(lum, .775) + .16 * spec)
    dith = np.tile(BAYER, (N // 2, N // 2))
    px = shade(np.where(hot | glint, 1, lum), MILK, .04)
    # ogień: odległość wzdłuż światła + dwie miękkie fale (warstwy kamienia)
    ax, across = PX * .62 - PY * .78, PX * .78 + PY * .62
    wave = .075 * np.sin(across * 5.2 + 1.1) + .040 * np.sin(across * 10.5 + ax * 4) + .14 * soft
    f = ax + wave + .16 * r ** 2
    # jaśniejsze smugi w żarze i przygaszenie przy samym brzegu
    band = .5 + .5 * np.sin(ax * 21 + across * 2.5 + 9 * wave)
    heat = small(f + .10 * band - .55 * np.clip((r - .84) / .16, 0, 1) ** 1.3) + dith * .045
    seam = small(f)
    for lim, tok in ((.20, "flesh"), (.33, "flesh-dark"), (.41, "scab"), (.50, "blood"), (.66, "alarm")):
        px[(seam > lim - .06) & (heat > lim) & o] = TOK[tok]
    px[(small(r) > .86) & (seam > .45) & o] = TOK["scab"]
    px[(small(r) > .94) & (seam > .45) & o] = TOK["scab-dark"]
    rim = small(np.maximum(crescent(r, th, -52, 46, .885, .030), -1))
    px[(rim > 0) & o] = TOK["alarm"]
    px[(rim > .45) & o] = TOK["bone-shade"]
    trace = small(np.exp(-((f - .285) / .016) ** 2) * (r < .74) * np.clip((.17 - np.abs(across - .16)) * 14, 0, 1))
    vein = small(np.exp(-((f - .15) / (.030 * np.clip(1 - ((across + .10) / .42) ** 2, .01, 1))) ** 2) * (r < .80))
    for lim, tok in ((.12, "flesh"), (.40, "blood"), (.80, "alarm")):  # druga, cienka warstwa ognia w mleku
        px[(vein > lim) & (np.abs(small(across) + .10) < .42) & o] = TOK[tok]
    px[(trace > .35) & o] = TOK["grace-dark"]
    px[(trace > .75) & o] = TOK["grace"]
    return finish(px, o)


def opal_a():
    return opal(*dome(.86, .86, 0, .70), 11)


def opal_b():
    def drop(u, v):  # łza: u góry zwężona
        k = 1 - .60 * np.clip((v + .35) / 1.35, 0, 1) ** 1.7
        return np.hypot(u / k, v)
    return opal(*dome(.80, .92, -14, .66, drop), 23)


def main():
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else None
    ok = {v + (255,) for v in TOK.values()}
    for name in OUT:
        for var in ("ab" if out else PICK[name]):
            im = globals()[f"{name}_{var}"]()
            assert {c for _, c in im.getcolors(9999) if c[3]} <= ok, f"{name}: kolor spoza palety"
            print(name, var, im.getbbox())
            im.save(out / f"{name}_{var}.png" if out else ROOT / OUT[name], optimize=True)


if __name__ == "__main__":
    main()
