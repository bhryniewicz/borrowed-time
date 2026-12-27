#!/usr/bin/env python3
"""Panel bojowy b „generator”: malowanie przebiegów three.js (jak ../roj_25_12/bonus_volt_c/pack.py: twarde stopnie tonów,
ziarno, kontur, cienie) + miedź, mosiądz, blachy, szkło i zielone światło ektoplazmy. Ektoplazma, wskazówki, bezpieczniki
i ładunek rusza gra (scripts/ui/battle_panel_b.gd, shaders/ecto_flow.gdshader) – tu tylko ich maski i kawałki.
python3 pack.py <surowe> <wyjscie> [podglad.png]"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[4]
RAW, OUT = Path(sys.argv[1]), Path(sys.argv[2])
W, H, S, CUT, END = 519, 1132, 2, 812, 1080
STEEL, DARK, CABLE, RED, GLOW, CORE, CERAM, RECESS, _, COPPER, BRASS, IRON, FACE = range(1, 14)
A = lambda *x: np.array(x, float)  # noqa: E731
RAMP = {
    STEEL: A((13, 12, 15), (22, 21, 26), (32, 31, 37), (44, 43, 53), (58, 57, 70), (78, 77, 94), (100, 102, 122), (130, 133, 152), (176, 180, 194)),
    DARK: A((11, 10, 12), (17, 16, 19), (24, 23, 27), (32, 31, 37), (41, 40, 49), (53, 52, 65), (70, 69, 85), (92, 93, 112), (120, 122, 142)),
    IRON: A((12, 11, 13), (18, 17, 20), (24, 23, 27), (30, 29, 34), (37, 36, 43), (46, 45, 55), (58, 56, 68), (75, 73, 88), (95, 94, 110)),
    COPPER: A((16, 11, 13), (32, 21, 23), (51, 32, 33), (74, 45, 43), (100, 62, 56), (130, 84, 72), (162, 111, 94), (196, 150, 130), (234, 204, 188)),
    BRASS: A((17, 13, 13), (35, 27, 24), (57, 44, 35), (83, 65, 49), (112, 88, 64), (142, 115, 84), (174, 146, 110), (206, 181, 147), (238, 220, 194)),
    CERAM: A((20, 16, 18), (40, 32, 34), (66, 54, 56), (96, 80, 82), (128, 108, 109), (160, 138, 137), (190, 167, 165), (216, 194, 192), (243, 216, 216)),
    RED: A((20, 12, 15), (43, 18, 24), (70, 20, 26), (104, 22, 25), (134, 23, 24), (166, 25, 25), (196, 48, 46), (222, 96, 90), (240, 160, 152)),
}
TONE = {STEEL: (1.6, 5.0, 2.4), DARK: (1.2, 4.0, 1.0), IRON: (.7, 3.1, .5), COPPER: (1.0, 5.0, 2.3), BRASS: (1.1, 5.0, 2.3), CERAM: (1.2, 4.6, 1.8), RED: (.6, 4.8, 1.8)}
GREEN = A((10, 14, 13), (18, 34, 28), (32, 66, 48), (54, 104, 70), (86, 148, 98), (128, 190, 134), (196, 232, 192))
VOLT = A((14, 17, 26), (22, 36, 62), (39, 82, 144), (62, 120, 188), (85, 159, 232), (160, 205, 246), (232, 244, 255))
D = json.loads((RAW / "data.json").read_text())


def noise(sc, seed, h=H, w=W, wrap=False):
    n = nd.gaussian_filter(np.random.default_rng(seed).standard_normal((h, w)), sc, mode="wrap" if wrap else "reflect")
    return n / n.std()


GRAIN = noise(.8, 1) * .42 + noise(2.6, 2) * .36 + noise(9, 3) * .34
STROKE = noise((.8, 5), 8) * .3 + noise((5, .8), 9) * .22  # pociągnięcia pędzla
CHIP, PATINA = noise(1.6, 4), noise(5, 6) * .7 + noise(1.3, 7) * .5


def ramp(cols, t, hard=.8):
    t = np.clip(t, 0, len(cols) - 1.001)
    i = t.astype(int)
    f = np.clip((t - i - hard / 2) / (1 - hard), 0, 1)[..., None]
    return cols[i] * (1 - f) + cols[i + 1] * f


def load(n, k):
    return np.asarray(Image.open(RAW / f"{n}_{k}.png").convert("RGBA")).astype(np.float32)


def down(a):
    h, w = a.shape[0] // S, a.shape[1] // S
    return a.reshape(h, S, w, S, *a.shape[2:]).mean((1, 3))


def blur(a, s):
    return nd.gaussian_filter(a, s)


def surface(n):
    """Przebiegi -> ton, materiał, maski w skali 1."""
    N, I, Z = load(n, "n"), load(n, "i"), load(n, "z")
    on = N[..., 3] > 0
    mat = np.where(on, np.rint(I[..., 0] / 16).astype(int), 0)
    obj = np.where(on, I[..., 1].astype(int), 0)
    v = N[..., :3] / 127.5 - 1
    z = Z[..., 0] / 255 * 200 * on
    lit = np.clip(-.52 * v[..., 0] + .66 * v[..., 1] + .54 * v[..., 2], 0, 1)
    spec = np.clip(-.36 * v[..., 0] + .46 * v[..., 1] + .81 * v[..., 2], 0, 1) ** 24
    occ = np.clip((nd.uniform_filter(z, 13) - z) / 12, 0, 1)
    cast = np.zeros_like(z)
    for k in range(2, 17, 2):
        cast = np.maximum(cast, np.clip((np.roll(np.roll(z, k, 0), int(k * .6), 1) - z - k * .9) / 4, 0, 1))
    t = np.zeros_like(z)
    for m, (a, b, c) in TONE.items():
        q = mat == m
        t[q] = (a + b * lit ** 1.3 + c * spec)[q]
    t *= (1 - .5 * occ) * (1 - .55 * cast)
    e = np.zeros_like(on)
    for ax in (0, 1):
        dz = np.abs(np.diff(z, axis=ax))
        d = (dz > 4.5) | (np.diff(obj, axis=ax) != 0) & (dz > 1.3)
        lo, hi = [slice(None)] * 2, [slice(None)] * 2
        lo[ax], hi[ax] = slice(0, -1), slice(1, None)
        e[tuple(lo)] |= d
        e[tuple(hi)] |= d
    t[e] *= .32
    t = np.where((mat == RECESS) | (mat == GLOW), .5, t)
    mix = np.stack([down((mat == m).astype(np.float32)) for m in range(14)], -1)
    h_, w_ = on.shape[0] // S, on.shape[1] // S
    vv = v.reshape(h_, S, w_, S, 3).mean((1, 3))
    return {"t": down(t), "a": down(on.astype(np.float32)), "mat": mix.argmax(-1), "obj": obj[::S, ::S], "n": vv, "z": down(z),
            "e": down(e.astype(np.float32))}


def albedo(q, grain=True):
    """Kolor bez światła ektoplazmy."""
    h, w = q["t"].shape
    t = q["t"] / np.maximum(q["a"], .01)
    if grain:
        t = t + (GRAIN + STROKE)[:h, :w] * np.where(t > 1.4, .52, .22)
    t = np.rint(t * 2) / 2
    img = np.zeros((h, w, 3))
    for m, r in RAMP.items():
        k = q["mat"] == m
        img[k] = ramp(r, t)[k]
    if grain:
        cop = np.isin(q["mat"], (COPPER, BRASS)) & (t < 5.2)
        k = np.clip((PATINA[:h, :w] - 1.05) * 1.6, 0, .62)[..., None] * cop[..., None]  # patyna: chłodne, szare łaty
        img = img * (1 - k) + ramp(RAMP[DARK], t + .6) * k
        rust = np.isin(q["mat"], (IRON, DARK, STEEL)) & (CHIP[:h, :w] > 2.1) & (t > 2.4)
        img[rust] = ramp(RAMP[COPPER], t - .2)[rust]
    img[np.isin(q["mat"], (RECESS, GLOW, 0))] = (11, 11, 14)
    f = q["mat"] == FACE
    img[f] = (150, 126, 122)
    return img


def relight(img, q, E, col, gain, amb=.02):
    """Światło z pola emisji E: kierunek z gradientu rozmytej emisji, więc bryły świecą od strony szkła."""
    out = np.zeros(E.shape)
    for s, k in ((7, .9), (20, 1.5), (52, 1.7)):
        f = blur(E, s)
        gy, gx = np.gradient(blur(E, s * 1.1))
        m = np.hypot(gx, gy) + 1e-6
        side = np.clip((q["n"][..., 0] * gx - q["n"][..., 1] * gy) / m * .75 + q["n"][..., 2] * .42, 0, 1)
        out += f * k * side
    hq = np.rint(np.clip(out * gain + GRAIN[:out.shape[0]] * .012, 0, 1.2) * 18) / 18
    hq *= 1 - .6 * q["e"]
    c = col / col.max()
    lum = img.mean(-1, keepdims=True)
    k = np.clip(hq * .75, 0, .6)[..., None]
    flat = img * (1 - k) + lum * 1.05 * k  # w zielonym świetle metal traci własny kolor
    base = flat * (1 + hq[..., None] * c * 1.5) + hq[..., None] * (col * .30) * (.35 + q["t"][..., None] / 7)
    return base, hq


def u8(a):
    return np.clip(np.rint(a), 0, 255).astype(np.uint8)


def save(im, name, colors=0):
    if isinstance(im, np.ndarray):
        im = Image.fromarray(im)
    if colors:
        im = im.quantize(colors, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
    p = OUT / f"battle_b_{name}.png"
    im.save(p, optimize=True)
    print(p.name, im.size, p.stat().st_size // 1024, "KB")


def cells(img):
    """Kamienie pól 1:1 z dzisiejszego automatu – bębny kręcą się na tych samych kształtach."""
    src = np.asarray(Image.open(ROOT / "assets/ui/side_panel/battle/frame.png").convert("RGB")).astype(float)
    sl = json.loads((ROOT / "assets/ui/side_panel/v6/side-panel-slots.json").read_text())
    for i in range(9):
        x, y, w, h = sl[f"reel_{i}"]
        x, y, w, h = x - 2, y - 2, w + 4, h + 4
        yy, xx = np.mgrid[0:h, 0:w]
        c = np.minimum(xx, w - 1 - xx) + np.minimum(yy, h - 1 - yy) >= 9
        img[y:y + h, x:x + w][c] = src[y:y + h, x:x + w][c]


def lever(img):
    b = np.asarray(Image.open(ROOT / "assets/ui/side_panel/v6/side-panel-top-wall.png").convert("RGB")).astype(float)
    yy, xx = np.mgrid[488:588, 420:502]
    m = ((xx < 452) | ((xx < 484) & (yy > 503) & (yy < 582)) | ((yy > 522) & (yy < 560))) & (xx > 421) & (yy > 491) & (yy < 592)
    p = b[488:588, 420:502]
    ring = nd.binary_dilation(m, iterations=2) & ~m
    q = img[488:588, 420:502]
    q[ring] *= .3
    lum = p.mean(-1) / 14.5
    q[m] = (p * .55 + ramp(RAMP[COPPER], lum) * .45)[m]


def gauge(img, cx, cy, kind, glow):
    """Tarcza manometru: podziałka, pole zagrożenia albo ładunku, znak."""
    K, R = 6, 35
    im = Image.new("RGBA", (R * 2 * K, R * 2 * K))
    d = ImageDraw.Draw(im)
    ink, c = (34, 24, 26, 255), R * K

    def at(a, r):
        a = math.radians(a)
        return c + math.sin(a) * r * K, c - math.cos(a) * r * K
    lo, hi = -130, 130
    if kind == "charge":
        d.arc([c - 28 * K, c - 28 * K, c + 28 * K, c + 28 * K], -90 + 35, -90 + hi, (62, 112, 74, 255), 5 * K)
    d.arc([c - 28 * K, c - 28 * K, c + 28 * K, c + 28 * K], -90 + lo, -90 + lo + 46, (150, 30, 30, 255), 5 * K)
    for k in range(21):
        a = lo + (hi - lo) * k / 20
        big = k % 5 == 0
        d.line([at(a, 30), at(a, 22 if big else 26)], ink, int(K * (2.2 if big else 1.1)))
    if kind == "charge":  # dusza: kropla z oczami
        d.pieslice([c - 6 * K, c + 9 * K, c + 6 * K, c + 21 * K], 180, 360, ink)
        d.polygon([(c - 6 * K, c + 15 * K), (c + 6 * K, c + 15 * K), (c + 6 * K, c + 25 * K), (c + 3 * K, c + 22 * K), (c, c + 25 * K), (c - 3 * K, c + 22 * K), (c - 6 * K, c + 25 * K)], ink)
        for x in (-2.6, 2.6):
            d.ellipse([c + (x - 1.4) * K, c + 13.5 * K, c + (x + 1.4) * K, c + 17 * K], (170, 146, 140, 255))
    else:  # klepsydra
        d.polygon([(c - 6 * K, c + 11 * K), (c + 6 * K, c + 11 * K), (c - 6 * K, c + 25 * K), (c + 6 * K, c + 25 * K)], ink)
        for y in (10, 25):
            d.rectangle([c - 7.5 * K, c + (y - 1) * K, c + 7.5 * K, c + (y + 1) * K], ink)
    f = np.asarray(im.resize((R * 2, R * 2), Image.LANCZOS)).astype(float)
    yy, xx = np.mgrid[0:2 * R, 0:2 * R]
    r = np.hypot(xx - R + .5, yy - R + .5) / R
    p = img[cy - R:cy + R, cx - R:cx + R]
    stain = noise(6, 60 + cx, 2 * R, 2 * R) * 7 + noise(1, 61 + cx, 2 * R, 2 * R) * 4
    face = (A(196, 172, 164) if glow else A(138, 114, 111)) * (1 - .5 * np.clip(r, 0, 1) ** 3)[..., None] + stain[..., None]
    face = np.rint(face / 7) * 7
    al = f[..., 3:] / 255
    face = face * (1 - al) + f[..., :3] * al * (1.0 if glow else .85)
    face *= np.where((yy - xx * .35) < R * .30, .78, 1)[..., None]  # cień obręczy
    m = np.clip((1 - r) * R, 0, 1)[..., None]
    img[cy - R:cy + R, cx - R:cx + R] = p * (1 - m) + face * m


def glass_maps():
    G, I = load("s0", "g"), load("s0", "h")
    g = G[..., 3] > 0
    o = np.where(g, I[..., 1].astype(int), 0)[::S, ::S]
    v = down(np.where(g[..., None], G[..., :3] / 127.5 - 1, 0))
    a = down(g.astype(np.float32))
    n = v / np.maximum(a, .01)[..., None]
    return o * (a > .5), n, a


def ecto_mask(o, n, a):
    """R – grubość płynu, G – numer obszaru × 20, B – wysokość w obszarze (0 dno, 1 góra), A – maska."""
    m = np.zeros((H, W, 4), np.uint8)
    yy = np.mgrid[0:H, 0:W][0]
    for r in D["reg"]:
        k = o == r["o"]
        ys = np.where(k.any(1))[0]
        lo, hi = ys.min(), ys.max()
        m[k, 1] = r["o"] * 20
        m[k, 2] = u8(255 * (hi - yy) / max(1, hi - lo))[k]
    m[..., 0] = u8(np.clip(n[..., 2], 0, 1) ** .7 * 255)
    m[..., 3] = u8(a * 255)
    return m


def glass_over(o, n, a):
    """Bliki nad płynem i ikonami."""
    rim = np.clip(1 - n[..., 2], 0, 1) ** 2.4
    st = np.exp(-((n[..., 0] + .6) / .075) ** 2) * (n[..., 1] < .5)
    st2 = np.exp(-((n[..., 0] + .42) / .03) ** 2) * .55
    st3 = np.exp(-((n[..., 0] - .74) / .06) ** 2) * .5
    top = np.exp(-((n[..., 1] - .55) / .1) ** 2) * np.exp(-((n[..., 0] + .4) / .16) ** 2) * (o == 1)
    k = np.clip(rim * .34 + st * .5 + st2 * .3 + st3 * .4 + top * .5, 0, .74) * (a > .3)
    k = np.rint((k + GRAIN * .012 * (k > .02)) * 14) / 14
    rgb = np.where((rim > .55)[..., None], A(128, 170, 146), A(214, 232, 222))
    return u8(np.dstack([rgb, np.clip(k, 0, 1) * 255]))


def gauge_glare(im):
    yy, xx = np.mgrid[0:H, 0:W]
    for cx in (66, 453):
        r, a = np.hypot(xx - cx, yy - 652), np.degrees(np.arctan2(yy - 652, xx - cx))
        k = np.clip(1 - np.abs(r - 27) / 3.4, 0, 1) * np.clip(1 - np.abs(a + 128) / 36, 0, 1) * .62
        im[..., 3] = np.maximum(im[..., 3], u8(np.rint(k * 10) / 10 * 255))
        im[k > 0, :3] = (243, 226, 220)
    return im


def stake():
    """Płytka stawki 105×39: zwykła, wskazana, wybrana (emalia w ramce z mosiądzu)."""
    out = []
    for m, rim, core in ((COPPER, 3.2, (24, 22, 27)), (BRASS, 4.2, (38, 34, 41)), (BRASS, 5.6, (92, 22, 25))):
        yy, xx = np.mgrid[0:39, 0:105]
        d = np.minimum.reduce([xx, 104 - xx, yy, 38 - yy, (xx + yy - 5) * .8, (104 - xx + yy - 5) * .8, (xx + 38 - yy - 5) * .8, (142 - xx - yy - 5) * .8])
        g = GRAIN[300:339, 200:305]
        t = np.where((yy < 4) | (xx < 4) & (yy < 35), rim + 1.5, rim - 1) + g * .4
        im = ramp(RAMP[m], np.rint(t * 2) / 2)
        body = A(*core) * (1.12 - yy / 39 * .3)[..., None] + g[..., None] * 2.4
        im = np.where((d >= 4)[..., None], body, im)
        im[(d < 1) | (d >= 3) & (d < 4)] = (13, 12, 15)
        for x in (7, 97):
            for y in (7, 31):
                im[y:y + 2, x:x + 2] = ramp(RAMP[m], np.full((2, 2), rim + 1.4))
        out.append(Image.fromarray(u8(np.dstack([im, (d >= 0) * 255])), "RGBA"))
    return strip(out)


def arc_fx(n, x0, y0, x1, y1):
    q = load(n, "a")
    arc = np.clip(down(q[..., 0] * q[..., 3] / 65025), 0, 1)
    glow = np.rint(np.clip(blur(arc, 4) * 1.5 + blur(arc, 13) * 1.5, 0, .6) * 16) / 16
    k = np.clip(arc * 1.5, 0, 1)
    al = k + glow * (1 - k)
    rgb = ramp(VOLT, 3.2 + arc * 3.4) * k[..., None] + VOLT[3] * (glow * (1 - k))[..., None]
    rgb /= np.maximum(al, .001)[..., None]
    return Image.fromarray(u8(np.dstack([rgb, al * 255]))[y0:y1, x0:x1], "RGBA")


def strip(ims):
    w, h = ims[0].size
    o = Image.new("RGBA", (w * len(ims), h))
    for i, im in enumerate(ims):
        o.paste(im, (i * w, 0))
    return o


def fuse(kind):
    """Szklany bezpiecznik 14×26: zgaszony, czerwony (zostało), zielony (odesłane)."""
    K = 8
    im = Image.new("RGB", (14 * K, 26 * K))
    yy, xx = np.mgrid[0:26 * K, 0:14 * K] / K
    a = np.zeros((26 * K, 14 * K, 4))
    body = (np.abs(xx - 7) < 5) & (yy > 4) & (yy < 22)
    prof = np.clip(1 - ((xx - 7) / 5) ** 2, 0, 1)
    cols = {"off": RAMP[DARK], "red": RAMP[RED], "green": GREEN}[kind]
    t = {"off": 1 + prof * 1.4, "red": 1.6 + prof * 4.2, "green": .8 + prof * 3.6}[kind]
    wire = np.abs(xx - 7 - np.sin(yy * 1.55) * 1.5) < .62
    t = np.where(wire, t + 1.6, t)
    a[body, :3], a[body, 3] = ramp(cols, t)[body], 255
    hl = body & (np.abs(xx - 4.1) < .6) & (yy < 19)
    a[hl, :3] = a[hl, :3] * .5 + A(236, 226, 224) * .5
    for y0, y1 in ((1, 6), (20, 25)):
        c = (np.abs(xx - 7) < 5.8) & (yy > y0) & (yy < y1)
        a[c, :3], a[c, 3] = ramp(RAMP[BRASS], 1 + 4.6 * np.clip(1 - np.abs(xx - 5) / 7, 0, 1) - .8 * ((yy - y0) > 3.6))[c], 255
    im = Image.fromarray(u8(a), "RGBA").resize((14, 26), Image.BOX)
    al = np.asarray(im)[..., 3] > 90
    edge = nd.binary_dilation(al) & ~al
    p = np.asarray(im).copy()
    p[edge] = (13, 12, 15, 255)
    p[~al & ~edge] = 0
    return Image.fromarray(p, "RGBA")


def needle():
    K = 8
    im = Image.new("RGBA", (11 * K, 40 * K))
    d = ImageDraw.Draw(im)
    for g, c in ((1.1, (20, 14, 16, 255)), (0, (134, 23, 24, 255))):
        d.polygon([((5.5 - .5 - g) * K, (1.5 - g) * K), ((5.5 + .5 + g) * K, (1.5 - g) * K), ((7.3 + g * .7) * K, 28 * K), ((7 + g * .7) * K, (36 + g) * K), ((4 - g * .7) * K, (36 + g) * K), ((3.7 - g * .7) * K, 28 * K)], fill=c)
    d.ellipse([(5.5 - 4.6) * K, (28 - 4.6) * K, (5.5 + 4.6) * K, (28 + 4.6) * K], fill=(20, 14, 16, 255))
    d.ellipse([(5.5 - 3.6) * K, (28 - 3.6) * K, (5.5 + 3.6) * K, (28 + 3.6) * K], fill=(153, 118, 76, 255))
    d.ellipse([(5.5 - 2.4) * K, (28 - 2.6) * K, (5.5 + .4) * K, (28 + .2) * K], fill=(212, 184, 142, 255))
    return im.resize((11, 40), Image.BOX)


def wisps():
    """Smużki dusz w zbiorniku: 4 klatki falowania, 34×46."""
    out = []
    for f in range(4):
        yy, xx = np.mgrid[0:46 * 4, 0:34 * 4] / 4
        ph = f / 4 * 2 * math.pi
        sway = np.sin(yy * .24 - ph) * (yy / 46) * 4.6
        w = np.where(yy < 15, np.sqrt(np.clip(100 - (yy - 13) ** 2, 0, 200)), 10 * (1 - np.clip((yy - 15) / 31, 0, 1) ** 1.3))
        d = np.abs(xx - 17 - sway) / np.maximum(w, .1)
        k = np.clip(1.15 - d, 0, 1) * (yy > 3) * np.clip(1.25 - yy / 40, 0, 1)
        ragged = noise((3, 1.2), 70 + f, 184, 136) * .10
        t = 3.1 + 2.9 * np.clip(k + ragged, 0, 1)
        for sx in (-3.7, 3.7):
            eye = ((xx - 17 - sway - sx) / 1.9) ** 2 + ((yy - 12) / 3) ** 2 < 1
            t[eye] = .6
        t[((xx - 17 - sway) / 1.8) ** 2 + ((yy - 20) / 3.4) ** 2 < 1] = 1
        al = np.rint(np.clip(k * 2.2, 0, 1) * 6) / 6
        im = Image.fromarray(u8(np.dstack([ramp(GREEN, np.rint(t * 2) / 2), al * 255])), "RGBA")
        out.append(im.resize((34, 46), Image.BOX))
    return strip(out)


def ecto_noise():
    """Kafel 256×256: R – smugi, G – drobne włókna, B – bąble."""
    y, x = np.mgrid[0:256, 0:256]
    a, b = noise(14, 21, 256, 256, True), noise(14, 22, 256, 256, True)
    src = noise((9, 5), 23, 256, 256, True)
    s = nd.map_coordinates(src, [y + a * 13, x + b * 13], order=1, mode="wrap")
    fine = nd.map_coordinates(noise((4, 2), 24, 256, 256, True), [y + a * 9, x + b * 9], order=1, mode="wrap")
    fil = 1 - np.clip(np.abs(fine) * 1.7, 0, 1)
    rng, bub = np.random.default_rng(9), np.zeros((256, 256))
    for _ in range(34):
        cx, cy, r = rng.uniform(0, 256), rng.uniform(0, 256), rng.uniform(1.6, 4.2)
        dx, dy = (x - cx + 128) % 256 - 128, (y - cy + 128) % 256 - 128
        d = np.hypot(dx, dy)
        bub = np.maximum(bub, np.where(d < r, .35 + .65 * (np.abs(d - r + .8) < .8) + .5 * (np.hypot(dx + r * .35, dy + r * .4) < .8), 0))
    s = (s - s.min()) / (s.max() - s.min())
    return Image.fromarray(u8(np.dstack([s, fil, np.clip(bub, 0, 1)]) * 255), "RGB")


def niche(img, lit, mask):
    """Zapalony słój: 116×188, środek = środek słoja; jaśniejsze szkło, metal w zieleni, poświata na sąsiadach."""
    x, y0 = 259, CUT + 10
    e = np.zeros((H, W))
    k = mask[..., 1] == 9 * 20
    e[k] = 1
    gl = np.rint(np.clip(blur(e, 6) * .55 + blur(e, 15) * .75, 0, .62) * 14) / 14
    rgb = np.broadcast_to(GREEN[4], (H, W, 3)).copy()
    yy = np.mgrid[0:H, 0:W][0]
    prof = mask[..., 0] / 255
    rgb[k] = ramp(GREEN, 2.0 + 2.7 * prof + (yy - 862) / 72 * .9 + GRAIN * .25)[k]
    al = np.where(k, .86, gl)
    f = np.clip((58 - np.abs(np.arange(W) - x)) / 14, 0, 1)[None]
    fy = np.clip(np.minimum(yy - y0, y0 + 188 - yy) / 12, 0, 1)
    al = al * np.where(k, 1, f * fy)
    return u8(np.dstack([rgb, al * 255]))[y0:y0 + 188, x - 58:x + 58]


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    q = surface("s0")
    o, n, ga = glass_maps()
    mask = ecto_mask(o, n, ga)
    base = albedo(q)
    base[1082:1084] = (13, 12, 15)
    E = (o > 0) * (.35 + .65 * np.clip(n[..., 2], 0, 1)) * ga
    # zgaszony: chłodne, przygaszone światło sali; szkło prawie czarne z osadem na dnie
    vign = 1 - .30 * np.clip(np.abs(np.arange(W) - 259) / 259, 0, 1)[None, :, None] ** 2
    off = base * .86 * vign
    dim = off.copy()
    k = (o > 0)[..., None] * (q["mat"] == RECESS)[..., None]
    dim = np.where(k, A(12, 17, 17) + n[..., 2:3] * A(8, 13, 11), dim)
    on, hq = relight(dim, q, E, GREEN[4], 1.0)
    inner = (o > 0) & (q["mat"] == RECESS)  # puste szkło zostaje ciemne – świeci dopiero płyn
    on[inner] = (dim * .5 + on * .20)[inner]
    on[(o > 0) & ~inner] *= .72
    for im in (dim, on):
        cells(im)
        lever(im)
        gauge(im, 66, 652, "charge", im is on)
        gauge(im, 453, 652, "time", im is on)
    ambient, _ = relight(dim, q, E * .10, GREEN[4], 1.0)  # bez ładunku tli się tylko resztka
    keep = np.zeros((H, W), bool)
    keep[236:575, 106:412] = True
    amb = np.where(keep[..., None], dim, dim * .94 + ambient * .06)
    save(u8(amb[:CUT]), "frame")
    diff = np.abs(on - amb).max(-1)
    al = np.clip((diff - 2) / 8, 0, 1)
    al[keep] = 0
    light = u8(np.dstack([on, al * 255]))
    save(light[:CUT], "light")
    # ołtarz: rozdzielacz i słoje zawsze z lekką poświatą (słoje mają własny płyn)
    altar = amb * .45 + on * .55
    save(u8(altar[CUT:END]), "altar")
    save(u8((dim * .8)[1084:1132]), "fill")
    gl = gauge_glare(glass_over(o, n, ga))
    for nm, a, b in (("", 0, CUT), ("_low", CUT, END)):
        save(mask[a:b], "ecto" + nm)
        save(gl[a:b], "glass" + nm)
    save(stake(), "stake")
    # wygrana: szczeliny i cewki w kolorze prądu
    G = np.zeros((H, W))
    G[(q["mat"] == GLOW)] = 1
    coil = np.zeros((H, W))
    coil[60:92, 30:96] = coil[60:92, 423:489] = 1
    coil *= (q["mat"] == STEEL)
    win, _ = relight(on, q, G * 3.2 + coil * .55, VOLT[4], .85)
    g = np.clip(blur(G, .6) * 1.6, 0, 1)[..., None]
    win = win * (1 - g) + ramp(VOLT, 3.6 + G * .7) * g
    d = np.clip((np.abs(win - on).max(-1) - 4) / 14, 0, 1)
    d[keep & (G == 0)] = 0
    save(u8(np.dstack([win, d * 255]))[:CUT], "win", 255)
    save(niche(altar, on, mask), "niche")
    save(strip([arc_fx(f"a{i}", 40, 44, 479, 236) for i in range(6)]), "arc", 255)
    save(strip([arc_fx(f"k{i}", 46, 40, 142, 200) for i in range(6)]), "spark", 255)
    save(strip([fuse(x) for x in ("off", "red", "green")]), "fuse")
    save(needle(), "needle")
    save(wisps(), "wisp")
    save(ecto_noise(), "noise")
    ws = []
    for i in range(6):
        w = surface(f"w{i}")
        im = np.dstack([albedo(w, False) * .92 + (GRAIN * 3)[..., None], w["a"] * 255])
        edge = nd.grey_dilation(w["a"], 3)
        a = np.maximum(w["a"], edge)
        rgb = im[..., :3] * w["a"][..., None] + A(13, 12, 15) * (1 - w["a"])[..., None]
        ws.append(Image.fromarray(u8(np.dstack([rgb, a * 255]))[498:558, 24:84], "RGBA"))
    save(strip(ws), "wheel")
    if len(sys.argv) > 3:
        full = np.hstack([amb[:END], on[:END]])
        Image.fromarray(u8(full)).save(sys.argv[3])


main()
