#!/usr/bin/env python3
"""Rendery three.js -> malarstwo zwyklego panelu (te same tony i dither co side_panel/v6) + tasmy.
pack.py <raw> <katalog roboczy>  (tylko klatka frame_0 w raw = sam podglad obudowy)"""
import json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

RAW, WORK = sys.argv[1], sys.argv[2]
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../../../.."))
UI = REPO + "/assets/ui/side_panel/"
OUT = REPO + "/assets/sprites/v3/roj/bonus_volt_a_"
W, H, S = 519, 1080, 4
hexc = lambda s: tuple(int(s[k:k + 2], 16) for k in (0, 2, 4))
VOLT, VDARK, CORE = np.array(hexc("559fe8"), float), np.array(hexc("275290"), float), np.array(hexc("e6eefa"), float)
# tony zwyklego panelu; dwa ostatnie to tokeny steel-dark i steel (tylko blik)
RAMP = {
    "steel": ["141317", "201f24", "2c2b37", "353441", "4b4a5a", "5d5e70", "74778a", "a9adb8"],
    "pipe": ["141317", "1b1a1d", "242329", "2c2b37", "353441", "4b4a5a", "5d5e70", "74778a"],
    "wire": ["141317", "1b1a1d", "2c2b37", "353441", "4b4a5a", "5d5e70", "74778a"],
    "ceram": ["1b1a1d", "2a262d", "3c363f", "534a53", "6c5d63", "83706f", "a18a88", "c4adab"],
    "red": ["1b1a1d", "2c161b", "44161c", "5e171c", "7c1a1e", "a01c1f", "c8282a"],
    "dial": ["141317", "1b1a1d", "201f24", "242329"],
}
RAMP = {k: np.array([hexc(c) for c in v], float) for k, v in RAMP.items()}


def load(p):
    return np.array(Image.open(p).convert("RGBA")).astype(float)


def full(d, suf=""):
    return np.vstack([load(f"{UI}{d}/side-panel-top{suf}.png"), load(f"{UI}{d}/side-panel-bottom{suf}.png")])


BASE = full("v6", "-wall")
rs = np.random.RandomState(7)
# plamista faktura farby (jak na kamieniu panelu) + drobne ziarno
NOISE = nd.zoom(rs.randn(H // 5 + 2, W // 5 + 2), 5, order=1)[:H, :W] * .55 + nd.gaussian_filter(rs.randn(H, W), .7) * .7
NAMES = None


def wall():
    """Mur dolu z cegiel zwyklego panelu: dwa rzedy (821..941) powtorzone w gore, okres 120 px jak w reel_bonus_lower."""
    a = load(UI + "bonus/lower_wall.png")[..., 3]
    src = BASE.copy()
    src[820:830, 104:418] = BASE[940:950, 104:418]                                      # pod gzymsem: gora cegiel z rzedu nizej (te same spoiny)
    for y in range(820, 693, -1):
        src[y, 104:418] = src[y + 120, 104:418]
    w = src[694:1050].copy(); w[..., 3] = a; w[:128, 103:418, 3] = 255
    # cien pod gzymsem zegara
    for k, m in enumerate((.45, .5, .58, .66, .74, .82, .9, .95)):
        w[k, :, :3] *= m
    return w


def bare():
    """Panel bez iglic: slup za nimi z wyzszego kawalka tego samego slupa."""
    b = BASE.copy()
    for x0, x1 in ((50, 119), (401, 470)):
        for y in range(38, 150):
            q = (y - 8) % 56; q = 8 + (q if q < 28 else 55 - q)
            b[y, x0:x1] = BASE[q, x0:x1]
        b[138:150, x0 + 4:x1 - 4, :3] *= np.linspace(1, .55, 12)[:, None, None]          # cien nad blokiem
    return b


def spire_mask():
    m = np.zeros((H, W), bool); yy, xx = np.mgrid[:H, :W]
    for c in (84, 435.5):
        m |= (np.abs(xx - c) < 2.5 + (yy - 42) * .30) & (yy >= 42) & (yy < 110)
        m |= (np.abs(xx - c) < 23) & (yy >= 104) & (yy < 128)
        m |= (np.abs(xx - c) < 32.5) & (yy >= 126) & (yy < 150)
    return m


def down(a):
    return a.reshape(H, S, W, S, *a.shape[2:]).mean((1, 3))


def solids(name):
    """-> (rgb, maska) metalu w 1x + maska materialow"""
    idm = load(f"{RAW}/{name}_id.png"); lit = load(f"{RAW}/{name}_lit.png")[..., :3].mean(-1) / 255
    ids = np.where(idm[..., 3] > 127, np.round(idm[..., 0] / 20), 0).astype(int)
    cov = np.stack([down((ids == k).astype(float)) for k in range(len(NAMES))], -1)
    cover = 1 - cov[..., 0]
    top = cov[..., 1:].argmax(-1) + 1
    mask = cover >= .5
    rgb = np.zeros((H, W, 3))
    for k, n in enumerate(NAMES):
        if not n: continue
        m = mask & (top == k)
        if not m.any(): continue
        v = down(lit * (ids == k)) / np.maximum(cov[..., k], .05)
        r = RAMP[n]
        v = np.clip(v, 0, 1) ** 1.25 * len(r) * 1.02 - .4 + NOISE * (.34 if n != "ceram" else .22)
        v += {"ceram": -1., "steel": .45}.get(n, 0.)
        far = nd.maximum_filter(np.where(mask, top, 0), 3) != nd.minimum_filter(np.where(mask, top, k), 3)
        v = np.where(far, v - .8, v)                                                       # styk materialow = tusz
        rgb[m] = r[np.clip(np.round(v), 0, len(r) - 1).astype(int)][m]
    return rgb, mask


def put(base, rgb, mask, hide=None):
    """Bryla na scianie: miekki cien w prawo-dol, kontur tuszem, potem farba."""
    b = base.copy()
    sh = nd.gaussian_filter(nd.shift(mask.astype(float), (7, 5), order=0), 3.2)
    sh = np.round(np.clip(sh + NOISE * .05, 0, 1) * 5) / 5
    b[..., :3] *= (1 - .55 * sh)[..., None]
    ring = nd.binary_dilation(mask) & ~mask
    ring2 = nd.binary_dilation(mask, iterations=2) & ~mask & ~ring
    b[ring, :3] = hexc("0f0e11"); b[ring2, :3] *= .6
    b[mask, :3] = rgb[mask]
    if hide is not None:
        b[hide] = base[hide]
    return b


def spark(name, light=True):
    """Warstwa pradu RGBA: rdzen, rant volt, poswiata volt-dark, swiatlo na metalu i kamieniu."""
    bolt = down(load(f"{RAW}/{name}_bolt.png")[..., 0]) / 255
    a = np.zeros((H, W)); c = np.tile(VDARK, (H, W, 1))
    if light and os.path.exists(f"{RAW}/{name}_volt.png"):
        v = down(load(f"{RAW}/{name}_volt.png")[..., 0]) / 255
        a = np.clip(v, 0, 1) ** 1.1 * .62
        c = VDARK + (VOLT - VDARK) * np.clip(v * 1.5 - .25, 0, 1)[..., None]
    g = np.clip(nd.gaussian_filter(bolt, 13) * 5.5, 0, .30)                                 # swiatlo na murze
    g2 = np.clip(nd.gaussian_filter(bolt, 3.2) * 1.9, 0, .72)
    q = np.maximum(g, g2)
    q = np.round((q + NOISE * .018) * 14) / 14
    a = np.where(q > a, q, np.round(a * 12) / 12); c = np.where((g2 > .5)[..., None], VDARK * .5 + VOLT * .5, c)
    rim = nd.maximum_filter(bolt, footprint=np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]])) > .30
    a = np.where(rim, 1., a); c = np.where(rim[..., None], VOLT, c)
    core = bolt > .52
    c = np.where(core[..., None], CORE, c); a = np.where(core, 1., a)
    return np.dstack([c, np.clip(a, 0, 1) * 255])


def over(b, top):
    a = top[..., 3:] / 255; out = b.copy()
    out[..., :3] = b[..., :3] * (1 - a) + top[..., :3] * a
    out[..., 3:] = np.maximum(b[..., 3:], top[..., 3:]); return out


def img(a):
    return Image.fromarray(np.clip(np.round(a), 0, 255).astype(np.uint8), "RGBA")


def save(a, name):
    a = a.copy(); a[a[..., 3] < 1] = 0
    img(a).save(OUT + name + ".png", optimize=True)


def housing(name, base):
    rgb, m = solids(name)
    return put(base, rgb, m)


def lever():
    """Wajcha: stalowy pret panelu + dwa klosze izolatora; galka ta sama czerwien, stalowy kolnierz."""
    rod = load(UI + "v6/side-panel-lever.png"); knob = load(UI + "v6/side-panel-lever-knob.png")
    h, w = rod.shape[:2]; yy, xx = np.mgrid[:h, :w]
    ax, ay = 10.3, 95.7; dx, dy = 28.4, -108.; L = np.hypot(dx, dy); dx /= L; dy /= L
    t = (xx - ax) * dx + (yy - ay) * dy; u = (xx - ax) * -dy + (yy - ay) * dx
    for t0 in (50, 58, 66):
        R = np.where(t < t0 + 2.2, 9.6, 9.6 - (t - t0 - 2.2) * .75)
        m = (t >= t0) & (t < t0 + 7.4) & (np.abs(u) <= R)
        ring = nd.binary_dilation(m) & ~m
        rod[ring] = (*hexc("0f0e11"), 255)
        v = 5.6 - (u / 9.6 + .35) ** 2 * 3.6 - np.where(t < t0 + 1.6, 2.2, 0) + rs.randn(h, w) * .25
        r = RAMP["ceram"]; q = r[np.clip(np.round(v), 0, 7).astype(int)]
        rod[m, :3] = q[m]; rod[m, 3] = 255
    return rod, knob


def glint():
    out = []
    for r in (1, 3, 6, 9, 7, 4, 2, 0):
        g = np.zeros((23, 23, 4))
        yy, xx = np.mgrid[:23, :23] - 11
        d = np.abs(xx) + np.abs(yy)
        cr = ((xx == 0) & (np.abs(yy) <= r)) | ((yy == 0) & (np.abs(xx) <= r)) | ((np.abs(xx) == np.abs(yy)) & (np.abs(xx) <= r // 3))
        if r:
            g[nd.binary_dilation(cr)] = (*VDARK, 90); g[cr] = (*VOLT, 255); g[cr & (d <= r // 2)] = (*CORE, 255)
        out.append(g)
    return np.hstack(out)


NAMES = json.load(open(RAW + "/data.json"))
WALL = wall(); BARE = bare(); LOW = over(np.vstack([np.zeros((694, W, 4)), WALL, np.zeros((30, W, 4))]) * 0 + BARE, np.vstack([np.zeros((694, W, 4)), WALL, np.zeros((30, W, 4))]))
FRAME = housing("frame_0", LOW)
np.save(WORK + "/frame.npy", FRAME.astype(np.uint8))
img(FRAME).save(WORK + "/frame_full.png")
if len(sys.argv) > 3 and sys.argv[3] == "frame":
    sys.exit()
have = lambda p: sorted((f[:-9] for f in os.listdir(RAW) if f.startswith(p) and f.endswith("_bolt.png")), key=lambda s: int(s.split("_")[1]))
save(FRAME[:956], "frame"); save(FRAME[956:], "bottom"); save(WALL, "wall")
fill = load(UI + "v6/side-panel-fill.png")
for x0, x1 in ((6, 30), (489, 513)):                                                        # przewody ida dalej prosto
    fill[:, x0:x1] = FRAME[966:990, x0:x1]
save(fill, "fill")
rod, knob = lever(); save(rod, "lever"); save(knob, "lever_knob"); save(glint(), "glint")
# petla: wycinek z lukami
IB = (44, 0, 476, 176)
save(np.hstack([spark(n)[IB[1]:IB[3], IB[0]:IB[2]] for n in have("idle")]), "idle")
save(np.hstack([spark(n, False)[476:604] for n in have("front")]), "front")
save(np.hstack([spark(n, False)[486:594, 205:313] for n in have("knob")]), "knob_glow")
# przemiana: klatka 0 = zwykly panel, ostatnia = obudowa bonusu; okno bebna i dol (liczniki / mur) przezroczyste
HOLE = np.zeros((H, W), bool); HOLE[228:582, 97:421] = True; HOLE[694:, 104:418] = True
SP = spire_mask(); frames = []
names = have("morph"); N = len(names)
for k, n in enumerate(names):
    if k == 0: f = BASE.copy()
    elif k == N - 1: f = FRAME.copy()
    else:
        f = BARE.copy()
        sink = int(round(112 * (min(1, k / 4.) ** 1.5)))                                    # iglica chowa sie w blok slupa
        if sink < 112:
            m = np.zeros_like(SP); m[sink:150] = SP[:150 - sink]
            src = np.zeros_like(BASE); src[sink:] = BASE[:H - sink]
            jit = 0
            f[m] = src[m]
        f = housing(n, f)
        f = over(f, spark(n))
    f = f.copy(); f[HOLE] = 0; frames.append(f[:956])
save(np.hstack(frames), "morph")
np.save(WORK + "/morph.npy", np.array(frames, np.uint8))
