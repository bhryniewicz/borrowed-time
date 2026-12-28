#!/usr/bin/env python3
"""Zmiana bohatera, Hazardzista (28.12.2026): malowana zamieć kart i dwie kości – klatki bez three.js, numpy + cv2.

    python3 gambler_karty.py DIR [--frames=0,8,20] [--bg=nowa.png]   → DIR/f_00.npz … (i podgląd DIR/pv_00.png)
    python3 gambler_karty.py DIR --pack                              → taśmy w assets/anim/char_enter_3d/

Od klatki 0 kadr w całości zakrywa fioletowa mgła z zielonym światłem (jak na ilustracji), karty lecą wirem i zbijają się
w ścianę; przy HIT kości uderzają, karty rozlatują się na boki, mgła rzednie od postaci na zewnątrz – dopiero wtedy ją
widać. Karty to plamy farby (mała siatka, długa migawka), na koniec całość przechodzi przez pędzle. Układ danych jak w
pack.py (taśma, maska R/G, _path), bez `_id`; stara ilustracja znika od razu, więc R maski = 0."""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

from malowanie import P

N, COLS, W, H = 49, 7, 960, 540
GW, GH, F = 480, 270, 420.0                # siatka farby i ogniskowa
HIT = 25                                   # hit_frame we wpisach manifestu
SUB, SHUTTER = 8, 1.5                      # próbki i długość migawki (klatki)
FIG = np.array([302.0, 135.0])             # środek postaci – stąd rzednie mgła
NIGHT = np.array([(0, 12, 10, 16), (60, 34, 28, 42), (110, 54, 45, 66), (170, 80, 68, 94), (255, 116, 101, 128)], np.float32)
GREEN = np.array([66, 104, 68], np.float32)
BONE, DARK, RED = np.array([184, 160, 162.]), np.array([40, 32, 46.]), np.array([132, 28, 36.])


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def rot(ax, ay, az):
    (a, b, c), (d, e, g) = np.cos([ax, ay, az]), np.sin([ax, ay, az])
    return (np.array([[c, -g, 0], [g, c, 0], [0, 0, 1]]) @ np.array([[b, 0, e], [0, 1, 0], [-e, 0, b]])
            @ np.array([[1, 0, 0], [0, a, -d], [0, d, a]]))


# --- plamy: rewersy, awersy i ściany kości (RGBA premultiplied, 0–255 / 0–1) ---

def blob(h, w, shapes, soft):
    m = np.zeros((h * 4, w * 4), np.uint8)
    for kind, *v in shapes:
        v = [(np.array(p) * 4).astype(int) for p in v]
        if kind == "o":
            cv2.ellipse(m, tuple(int(i) for i in v[0]), tuple(int(i) for i in v[1]), 0, 0, 360, 255, -1)
        else:
            cv2.fillPoly(m, [np.array(v)], 255)
    return P.blur(cv2.resize(m, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32) / 255, soft)


def suit(kind, x, y, s):
    if kind == 0:    # karo
        return [("p", (x, y - s * 1.3), (x + s * .85, y), (x, y + s * 1.3), (x - s * .85, y))]
    d = 1 if kind == 1 else -1                                        # serce / pik
    out = [("o", (x - s * .5, y - d * s * .35), (s * .58, s * .58)), ("o", (x + s * .5, y - d * s * .35), (s * .58, s * .58)),
           ("p", (x - s * 1.02, y - d * s * .1), (x + s * 1.02, y - d * s * .1), (x, y + d * s * 1.25))]
    return out if kind == 1 else out + [("p", (x, y), (x + s * .4, y + s * 1.4), (x - s * .4, y + s * 1.4))]


def plate(h, w, base, seed, edge, pad=3):
    """Podkład: nierówna farba z pociągnięciami, brudny brzeg, miękko obcięte rogi."""
    n = P.smear(P.noise(h, w, 9, seed), np.full((h, w), .5, np.float32), np.full((h, w), .86, np.float32), 9)
    y, x = np.mgrid[0:h, 0:w]
    d = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y)) + P.noise(h, w, 12, seed + 1) * 1.6
    rgb = base * (1 + .22 * n / (n.std() + 1e-6) * .6)[..., None] * (edge + (1 - edge) * ss(2, 17, d))[..., None]
    a = np.zeros((h, w), np.float32)
    a[pad:-pad, pad:-pad] = 1
    a = ss(.35, .75, P.blur(a, 4.0))
    return rgb.astype(np.float32), a


def over(rgb, m, col, k):
    return rgb + (col - rgb) * (m * k)[..., None]


def textures():
    fronts, backs = [], []
    for s in range(8):
        kind = s % 3
        rgb, a = plate(136, 96, BONE, 20 + s * 3, .5)
        col = DARK if kind == 2 else RED
        rgb = over(rgb, blob(136, 96, suit(kind, 48, 67, 19), 1.8), col, .9)
        rgb = over(rgb, blob(136, 96, suit(kind, 18, 24, 7) + suit(kind, 78, 112, 7), 1.5), col, .75)
        fronts.append(np.dstack([np.clip(rgb, 0, 255) * a[..., None], a]).astype(np.float32))
    for s in range(4):
        rgb, a = plate(136, 96, np.array([74, 62, 88.]), 60 + s * 3, 1.45)
        rgb = over(rgb, blob(136, 96, [("o", (48, 68), (24, 36))], 5), DARK, .75)
        rgb = over(rgb, blob(136, 96, suit(0, 48, 68, 15), 3), RED, .85)
        backs.append(np.dstack([np.clip(rgb, 0, 255) * a[..., None], a]).astype(np.float32))
    dice, spots = [], {1: [(0, 0)], 2: [(-1, -1), (1, 1)], 3: [(-1, -1), (0, 0), (1, 1)]}
    spots[4] = [(i, j) for i in (-1, 1) for j in (-1, 1)]
    spots[5], spots[6] = spots[4] + [(0, 0)], spots[4] + [(-1, 0), (1, 0)]
    for k in range(1, 7):
        rgb, a = plate(80, 80, BONE * 1.08, 90 + k, .62, pad=1)
        pips = [("o", (40 + i * 20, 40 + j * 20), (9.5 if k > 1 else 14,) * 2) for i, j in spots[k]]
        rgb = over(rgb, blob(80, 80, pips, 1.6), RED if k == 1 else DARK, .92)
        dice.append(np.dstack([np.clip(rgb, 0, 255) * a[..., None], a]).astype(np.float32))
    return fronts, backs, dice


# --- ruch ---

def cards():
    r, out = np.random.default_rng(11), []
    for i in range(52):
        u, v = ((i + .5) * .7548776662) % 1, ((i + .5) * .5698402910) % 1
        rest = np.array([(u - .5) * 610, (v - .5) * 380, 150 * (1 - i / 52) ** 1.2 - 10])
        out.append(dict(rest=rest, t=r.uniform(-9, 13), dur=r.uniform(9, 14), side=1 if r.random() < .75 else -1,
                        far=r.uniform(330, 520), arc=r.uniform(.5, 1.25), a0=r.uniform(-.28, .28, 2), az=r.uniform(-1.0, 1.0),
                        spin=r.uniform(-1, 1, 3) * (2.6, 3.4, 2.4), out=r.uniform(.75, 1.35), lag=r.uniform(0, 2.5),
                        tex=int(r.integers(0, 8)), back=int(r.integers(0, 4))))
    return out


def card_at(c, f):
    """Położenie i obrót karty: lot po łuku wiru → miejsce w ścianie → wybuch od środka."""
    a = np.clip((f - c["t"]) / c["dur"], 0, 1)
    k = (1 - a) ** 2.0
    p = c["rest"].copy()
    ang = c["arc"] * k * c["side"] + .008 * (f - 10)                  # cała ściana powoli krąży
    out = np.array([c["side"], .35 * c["side"], 0]) * c["far"] * k
    p = p + out
    p[:2] = np.array([[np.cos(ang), -np.sin(ang)], [np.sin(ang), np.cos(ang)]]) @ p[:2]
    p[2] -= 120 * np.sin(np.pi * min(a, 1)) * (1 - a)
    e = c["spin"] * k * 1.7 + np.array([*c["a0"] * .8, c["az"]])
    b = max(0.0, f - HIT - c["lag"] * .5)
    if b > 0:
        d = c["rest"][:2] - (FIG - (GW / 2, GH / 2)) * (1, 1)
        n = np.hypot(*d) + 25
        s = b + .035 * b * b
        p[:2] += d / n * s * 17 * c["out"]
        p[2] -= s * 7.5 * c["out"]
        e = e + c["spin"] * b * .085
    return p, rot(*e)


DICE = [dict(at=np.array([52, 0, -50.]), frm=np.array([420, -260, -230.]), rest=(.62, .72, .3), spin=(5.2, -6.1, 3.0), r=44,
             go=np.array([9.5, -10., -9.])),
        dict(at=np.array([-46, 46, -45.]), frm=np.array([330, -300, -200.]), rest=(-.6, .5, -.5), spin=(-6.0, 4.6, -3.6), r=33,
             go=np.array([-13., 7., -7.]))]


def die_at(d, f, late):
    a = np.clip((f - 9 - late) / (HIT - 9 - late), 0, 1)
    k = (1 - a) ** 1.5
    p = d["at"] + (d["frm"] - d["at"]) * k
    p[1] -= 46 * abs(np.sin(a * np.pi * 1.5)) * (1 - a)
    b = max(0.0, f - HIT - 1)
    return p + d["go"] * (b + .05 * b * b), rot(*(np.array(d["rest"]) + np.array(d["spin"]) * (k - b * .035)))


def stamp(img, tex, quad, light, tint):
    """Wkleja plamę w czworokąt; `light` – jasność, `tint` – (kolor mgły, ile)."""
    x0, y0 = np.floor(quad.min(0)).astype(int) - 1
    x1, y1 = np.ceil(quad.max(0)).astype(int) + 2
    x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, GW), min(y1, GH)
    if x1 - x0 < 2 or y1 - y0 < 2:
        return
    h, w = tex.shape[:2]
    m = cv2.getPerspectiveTransform(np.float32([(0, 0), (w, 0), (w, h), (0, h)]), np.float32(quad - (x0, y0)))
    t = cv2.warpPerspective(tex, m, (x1 - x0, y1 - y0), flags=cv2.INTER_AREA)
    a = t[..., 3:]
    roi = img[y0:y1, x0:x1]
    # cień pod plamą – odkleja kartę od ściany
    roi[..., :3] *= 1 - .5 * cv2.GaussianBlur(t[..., 3], (0, 0), 4)[..., None]
    roi[..., :3] = roi[..., :3] * (1 - a) + t[..., :3] * light * (1 - tint[1]) + tint[0] * tint[1] * a
    roi[..., 3:] = roi[..., 3:] * (1 - a) + a


def project(pts):
    z = np.maximum(F + pts[..., 2:], 40)
    return pts[..., :2] * F / z + (GW / 2, GH / 2)


_t = {}


def solids(f):
    """Karty i kości z migawki: kolor premultiplied + krycie."""
    if not _t:
        _t["c"], _t["t"] = cards(), textures()
    fronts, backs, faces = _t["t"]
    acc = np.zeros((GH, GW, 4), np.float32)
    fog = np.array([52, 45, 62], np.float32)
    corner = np.array([(-1, -1, 0), (1, -1, 0), (1, 1, 0), (-1, 1, 0)], float)
    for s in range(SUB):
        t = f + ((s + .5) / SUB - .5) * SHUTTER
        img = np.zeros((GH, GW, 4), np.float32)
        todo = sorted(((card_at(c, t), c) for c in _t["c"]), key=lambda q: -q[0][0][2])
        for (p, r), c in todo:
            if p[2] < -F + 95 or t < c["t"]:
                continue
            q = corner * (43, 61, 1) @ r.T + p
            nz = r[2, 2]
            tex = fronts[c["tex"]] if nz > 0 else backs[c["back"]][:, ::-1]
            n = r[:, 2] * (1 if nz > 0 else -1)
            light = .58 + .46 * np.clip(n @ np.array([-.45, -.6, .66]), 0, 1) - .1 * (p[1] / 150)
            depth = np.clip(.10 + p[2] / 215, .04, .72)
            fade = 1 - ss(HIT + 11, HIT + 19, t)
            stamp(img, tex * fade if fade < 1 else tex, project(q), light, (fog, depth))
        for i, d in enumerate(DICE):
            p, r = die_at(d, t, i * 2)
            if t < 9 or p[2] < -F + 90:
                continue
            fade = 1 - ss(HIT + 12, HIT + 19, t)
            for j, (ax, sg) in enumerate([(0, 1), (0, -1), (1, 1), (1, -1), (2, 1), (2, -1)]):
                e = np.eye(3)
                n, a, b = e[ax] * sg, e[(ax + 1) % 3], e[(ax + 2) % 3]
                c3 = (r @ n) * d["r"] + p
                if (r @ n) @ (c3 + (0, 0, F)) >= 0:
                    continue
                q = np.array([(n + a * x + b * y) * d["r"] for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]) @ r.T + p
                light = .56 + .66 * np.clip((r @ n) @ np.array([-.5, -.7, -.5]), 0, 1)
                stamp(img, faces[j] * fade, project(q), light, (fog, .06))
        acc += img / SUB
    return acc


def fbm(x, y, seed):
    out, amp = 0, 1.0
    for k, cell in enumerate((64, 30, 14, 7)):
        n = _t.setdefault((seed, k), P.noise(1024, 1024, cell, seed + k))
        fold = lambda v: np.float32(np.abs(v % 2046 - 1023))
        out = out + amp * cv2.remap(n, fold(x + 300), fold(y + 300), cv2.INTER_LINEAR)
        amp *= .55
    return out / 1.35


def mist(f):
    """Kłęby mgły (kolor 0–255) i pole do rzednięcia, krążą z kartami."""
    y, x = np.mgrid[0:GH, 0:GW].astype(np.float32)
    dx, dy = x - FIG[0], y - FIG[1]
    r = np.hypot(dx, dy)
    burst = max(0.0, f - HIT)
    ang = -(.045 * f) / (1 + r / 160)                                 # wir szybszy w środku
    k = 1 / (1 + burst * .022)                                        # po uderzeniu mgła rozchodzi się na boki
    u = (dx * np.cos(ang) - dy * np.sin(ang)) * k
    v = (dx * np.sin(ang) + dy * np.cos(ang)) * k
    wx, wy = fbm(u * .8, v * .8, 5), fbm(u * .8 + 400, v * .8, 15)
    n = fbm(u + wx * 20, v + wy * 20 + f * .5, 25)
    l = 88 + 38 * n - 26 * ss(110, 330, r) + 18 * (1 - y / GH)
    col = np.stack([np.interp(l, NIGHT[:, 0], NIGHT[:, i]) for i in (1, 2, 3)], -1)
    g = np.exp(-(r / (74 + 2 * np.sin(f * .3))) ** 2) * .75           # zielone światła jak na ilustracji
    for cx, cy, s in ((105, 92, 40), (172, 142, 34), (448, 60, 30), (60, 215, 44)):
        g = g + np.exp(-((x - cx) ** 2 + (y - cy) ** 2) / (2 * s * s)) * .5
    g = np.clip(g * (1 - ss(2, 11, burst)) * (.75 + .45 * wx) * (.75 + .5 * np.exp(-((f - HIT) / 6) ** 2)), 0, .85)[..., None]
    col = col * (1 - g) + GREEN * (.72 + .28 * n[..., None]) * g
    return col.astype(np.float32), n, r


def frame(job):
    f, out, bg = job
    s = solids(f)
    col, n, r = mist(f)
    t = (f - HIT) / (N - 1 - HIT)
    # rzednie od postaci na zewnątrz; do HIT kadr jest pełny
    gone = 0 if t <= 0 else ss(-.55, .75, t * 3.6 - r / 190 - .55 - .30 * n)
    gone = np.maximum(gone, ss(.72, 1.0, t)) if t > 0 else np.zeros_like(r)
    keep = 1 - gone
    front = np.clip(.10 + .17 * n, 0, .45) * keep                      # smugi mgły także przed kartami
    a = s[..., 3:]
    img = s[..., :3] + col * keep[..., None] * (1 - a)
    cover = keep + a[..., 0] * (1 - keep)
    img = img * (1 - front[..., None]) + col * front[..., None]
    img = img * (1.02 - .42 * ss(120, 330, r))[..., None]              # ciemniej ku brzegom, jak na ilustracji
    cover = np.clip(cover, 0, 1)
    up = lambda q: cv2.resize(q.astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC)
    img, cover = np.clip(up(img), 0, 255), np.clip(up(cover), 0, 1)
    if f <= HIT:
        cover[:] = 1
    if f == N - 1:
        img[:] = cover[:] = 0
    np.savez_compressed(out / f"f_{f:02d}.npz", rgb=img.astype(np.float32), cover=cover)
    if bg:
        g, m = brush(img, cover)
        nw = np.asarray(Image.open(bg).convert("RGB").resize((W, H)), np.float32)
        Image.fromarray(np.clip(g + nw * (m[..., 1:2] / 255.), 0, 255).astype(np.uint8)).save(out / f"pv_{f:02d}.png")
    return f


def data(rgb, cover):
    g = (1 - cover) * (1 - .35 * P.blur(cover, 14)) if cover.any() else 1 - cover
    m = np.dstack([0 * g, g, 0 * g]) * 255 + .5
    return np.clip(rgb + .5, 0, 255).astype(np.uint8), np.clip(m, 0, 255).astype(np.uint8)


def brush(rgb, cover):
    """Pędzle: strzępione brzegi, plamy Kuwahary, pociągnięcia wzdłuż kształtu, włosie."""
    if not rgb.any():
        return data(rgb, cover)
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    nz = lambda c, s: _t.setdefault((c, s), P.noise(H, W, c, s))
    ax, ay = ((nz(26, i) * .6 + nz(8, i + 1) * .7 + nz(3, i + 2) * .55) * 1.3 for i in (1, 4))
    wob = lambda q: cv2.remap(q.astype(np.float32), x + ax, y + ay, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    art = P.kuwahara(P.blur(wob(rgb), 1.8), 5, 4.0)
    u, v = P.flow(P.blur(art.mean(2), 2.0), 6)
    art = P.blur(P.smear(art, u, v, 5, 1.2), .9)
    lum = P.blur(art.mean(2), 1.0)
    hair = P.smear(nz(9, 41) * .6 + nz(4, 42) * .3, u, v, 7, 1.4)
    flat = P.blur(P.masses(lum, hair * .28 + nz(70, 43) * .12), 1.4)
    art = art * np.clip((lum * .55 + flat * .45 + .5) / (lum + .5), .5, 1.6)[..., None]
    return data(art, np.clip(P.blur(wob(cover), 1.4), 0, 1))


def one(path):
    d = np.load(path)
    rgb, mask = brush(d["rgb"], d["cover"])
    return np.uint8(np.sqrt(rgb / 255.0) * 255 + .5), mask


def pack(src):
    from pack import save
    a, b = (np.zeros((COLS * H, COLS * W, 3), np.uint8) for _ in range(2))
    with ProcessPoolExecutor(3) as ex:
        for i, (art, mask) in enumerate(ex.map(one, [src / f"f_{i:02d}.npz" for i in range(N)])):
            y, x = i // COLS * H, i % COLS * W
            a[y:y + H, x:x + W], b[y:y + H, x:x + W] = art, mask
    save(Image.fromarray(a), "char_enter_3d_gambler.webp", quality=92, method=6)
    save(Image.fromarray(b), "char_enter_3d_gambler_mask.webp", lossless=True, quality=60, method=4, exact=True)
    h = np.zeros((N * 2, 1, 12), "<f4")
    h[..., :9] = np.eye(3).ravel()
    save(Image.fromarray(np.frombuffer(h.tobytes(), np.uint8).reshape(N * 2, -1, 4), "RGBA"), "char_enter_3d_gambler_path.png")


def main():
    out = Path(sys.argv[1])
    opt = dict(a[2:].split("=", 1) for a in sys.argv[2:] if "=" in a)
    if "--pack" in sys.argv:
        return pack(out)
    out.mkdir(parents=True, exist_ok=True)
    fs = [int(v) for v in opt["frames"].split(",")] if "frames" in opt else range(N)
    with ProcessPoolExecutor(3) as ex:
        for f in ex.map(frame, [(f, out, opt.get("bg")) for f in fs]):
            print(f, end=" ", flush=True)
    print()


if __name__ == "__main__":
    main()
