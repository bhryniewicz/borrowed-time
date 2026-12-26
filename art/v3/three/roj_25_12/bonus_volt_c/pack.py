#!/usr/bin/env python3
"""Składa bonus_volt_c z przebiegów three.js: farba zwykłej obudowy (ta sama drabina tonów), kontur, prąd volt.
python3 pack.py <surowe> <robocze> <wyjscie> [--szybko]"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[5]
UI = ROOT / "assets/ui/side_panel"
RAW, WORK, OUT = map(Path, sys.argv[1:4])
FAST = "--szybko" in sys.argv
W, H, S = 519, 1080, 2
D = json.loads((RAW / "data.json").read_text())
STEEL, DARK, CABLE, RED, GLOW, CORE, CERAM, RECESS = range(1, 9)
# drabina zwykłej obudowy (zmierzona) + jaśniejsza stal na krawędzie
STONE = [(13, 12, 15), (20, 19, 23), (27, 26, 29), (32, 31, 36), (36, 35, 42), (44, 43, 55), (53, 52, 65), (75, 74, 90),
         (92, 94, 115), (116, 119, 138), (169, 173, 184)]
REDS = [(20, 12, 15), (43, 18, 24), (70, 20, 26), (110, 23, 25), (140, 23, 24), (172, 23, 23), (205, 60, 56)]
VOLT = [(14, 17, 26), (22, 36, 62), (39, 82, 144), (62, 120, 188), (85, 159, 232), (160, 205, 246), (232, 244, 255)]
STONE, REDS, VOLT = (np.array(x, float) for x in (STONE, REDS, VOLT))
rng = np.random.default_rng(5)


def noise(sc, seed):
    n = nd.gaussian_filter(np.random.default_rng(seed).standard_normal((H, W)), sc)
    return n / n.std()


GRAIN = noise(.8, 1) * .5 + noise(2.6, 2) * .35 + noise(9, 3) * .3
CHIP = noise(1.6, 4)


def ramp(cols, t, hard=.82):
    """Ton 0..n-1 -> kolor; prawie twarde stopnie, jak w farbie zwykłej obudowy."""
    t = np.clip(t, 0, len(cols) - 1.001)
    i = t.astype(int)
    f = np.clip((t - i - hard / 2) / (1 - hard), 0, 1)[..., None]
    return cols[i] * (1 - f) + cols[i + 1] * f


def load(n, k):
    return np.asarray(Image.open(RAW / f"{n}_{k}.png").convert("RGBA")).astype(np.float32)


def down(a):
    return a.reshape(H, S, W, S, *a.shape[2:]).mean((1, 3))


def panel(top, bot):
    o = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    o.alpha_composite(Image.open(top).convert("RGBA"))
    o.alpha_composite(Image.open(bot).convert("RGBA"), (0, 956))
    return np.asarray(o.convert("RGB")).astype(float)


BASE = panel(UI / "v6/side-panel-top-wall.png", UI / "v6/side-panel-bottom-wall.png")


def bare():
    """Ta sama obudowa bez proporców i kieszeni: kamień filaru i mur z tego samego obrazu."""
    b = BASE.copy()
    red = (b[..., 0] - b[..., 2] > 8) & (b[..., 0] - b[..., 1] > 12)
    red = nd.binary_dilation(nd.binary_closing(red, iterations=4), iterations=2)
    for x0, x1, y0, y1, sy in [(40, 112, 192, 434, 440), (408, 480, 192, 434, 440), (38, 104, 632, 850, 440), (416, 482, 632, 850, 440)]:
        for y in range(y0, y1):
            q = (y - y0) % 260
            src = sy + (q if q < 130 else 259 - q)
            sx = np.arange(x0, x1) if x0 < 200 else W - 1 - np.arange(x0, x1)
            row = BASE[src, np.clip(sx, 58, 101)]
            m = red[y, x0:x1]
            b[y, x0:x1][m] = row[m]
    for y in range(38, 124):  # iglice: miejsce na izolatory
        q = (y - 38) % 60
        for x0, x1 in [(58, 110), (409, 461)]:
            m = np.ones(x1 - x0, bool)
            r_ = BASE[36 - (q if q < 30 else 59 - q), x0:x1]
            b[y, x0:x1] = r_
    fill = np.asarray(Image.open(UI / "v6/side-panel-fill-wall.png").convert("RGB")).astype(float)
    for y in range(694, 956):
        b[y, 104:417] = fill[(y - 956) % 120, 104:417]
    b[692:698, 104:417] *= np.linspace(.55, .95, 6)[:, None, None]
    return b


BARE = bare()
LEVER = BASE[488:588, 420:502].copy()
lum = LEVER.sum(2)
yy, xx = np.mgrid[488:588, 420:502]
LM = ((xx < 452) | ((xx < 484) & (yy > 503) & (yy < 582)) | ((yy > 522) & (yy < 560))) & (xx > 421) & (yy > 491) & ((yy < 592))


def shade(n, ch, chi):
    """Bryły w tonach obudowy. Zwraca (rgb, maska, emisja volt 0..1)."""
    N, I, Z, G = load(n, "n"), load(n, "i"), load(n, "z"), load(n, "g")
    on = N[..., 3] > 0
    mat = np.where(on, np.rint(I[..., 0] / 16).astype(int), 0)
    obj = np.where(on, I[..., 1].astype(int), 0)
    v = N[..., :3] / 127.5 - 1
    z = Z[..., 0] / 255 * 200 * on
    lit = np.clip(-.52 * v[..., 0] + .66 * v[..., 1] + .54 * v[..., 2], 0, 1)
    spec = np.clip(-.36 * v[..., 0] + .46 * v[..., 1] + .81 * v[..., 2], 0, 1) ** 26
    # okluzja: to, co niżej od otoczenia, ciemnieje; cień rzucony w prawo-dół
    occ = np.clip((nd.uniform_filter(z, 13) - z) / 12, 0, 1)
    cast = np.zeros_like(z)
    for k in range(2, 13, 2):
        sh = np.roll(np.roll(z, k, 0), int(k * .6), 1) - z
        cast = np.maximum(cast, np.clip((sh - k * .9) / 4, 0, 1))
    t = np.zeros_like(z)
    for m, (a, b, c) in {STEEL: (2.3, 5.9, 2.8), DARK: (1.4, 4.2, .8), CABLE: (.6, 5.4, 2.4), CERAM: (2.2, 6.3, 2.4), RED: (.5, 4.8, 1.6)}.items():
        q = mat == m
        t[q] = (a + b * lit ** 1.25 + c * spec)[q]
    t *= 1 - .5 * occ
    t *= 1 - .52 * cast
    # kontur: skok głębokości albo zmiana obiektu
    e = np.zeros_like(on)
    for ax in (0, 1):
        dz = np.abs(np.diff(z, axis=ax)) > 4.5
        do = (np.diff(obj, axis=ax) != 0) & (np.abs(np.diff(z, axis=ax)) > 1.6)
        s0 = [slice(None)] * 2
        s0[ax] = slice(0, -1)
        s1 = [slice(None)] * 2
        s1[ax] = slice(1, None)
        e[tuple(s0)] |= dz | do
        e[tuple(s1)] |= dz | do
    glowish = (mat == GLOW)
    t[e & ~glowish] *= .3
    solid = on & (mat != GLOW) & (mat != RECESS)
    # emisja
    c = np.zeros_like(z)
    for k, q in ch.items():
        c[obj == int(k)] = q
    E = np.zeros_like(z)
    yn = np.zeros_like(z)
    jars = (obj >= 1) & (obj <= 8)
    gx = G[..., 0] / 127.5 - 1
    gy = G[..., 1] / 127.5 - 1
    E = np.where(glowish & jars, (.62 - .5 * np.abs(gx) ** 1.6) * c, E)
    rr2 = gx ** 2 + gy ** 2
    E = np.where(glowish & (obj == 9), (.42 - .33 * np.clip(rr2, 0, 1)) * c, E)
    E = np.where(glowish & (obj == 11), .60 * c, E)
    core = mat == CORE
    E = np.where(core, (.03 + .3 * lit ** 2) * c, E)
    t = np.where(core, 1 + 5 * lit * (1 - .35 * np.clip(c, 0, 1)), t)
    t = np.where(glowish, np.where(obj == 11, .6, 1.0), t)
    t = np.where(mat == RECESS, .6, t)
    # szkło: jaśniejszy brzeg, pionowy blik z lewej, słaby z prawej
    g = G[..., 3] > 0
    gv = G[..., :3] / 127.5 - 1
    rim = np.clip(1 - gv[..., 2], 0, 1) ** 2.2 * g
    st = np.exp(-((gv[..., 0] + .58) / .085) ** 2) * g * (np.abs(gv[..., 1]) < .75)
    st2 = np.exp(-((gv[..., 0] - .72) / .07) ** 2) * g * .45 * (np.abs(gv[..., 1]) < .6)
    # szkło poza kulą zasłonięte bryłami z przodu (obejmy) – te są nieprzezroczyste i jaśniejsze w głębi
    front = (mat == STEEL) | ((mat == DARK) & (z > 38))
    gl = np.where(front & ~(obj == 0), 0, 1)
    glass = (rim * 3.0 + st * 5.2 + st2 * 3.2) * gl
    return dict(t=down(t * on), glass=down(glass), g=down(g.astype(float)), a=down(on.astype(float)), red=down((mat == RED).astype(float)) > .5,
                solid=down(solid.astype(float)), E=down(E), z=down(z), steel=down((mat == STEEL).astype(float)) > .6, e=down((e & solid).astype(float)))


def compose(ch, q, arc, bg, light=1.0):
    a = q["a"][..., None]
    # cień brył na kamieniu
    sh = nd.gaussian_filter(np.roll(np.roll(q["solid"], 5, 0), 3, 1), 3.2)
    ring = nd.grey_dilation(q["solid"], 3)
    img = bg * (1 - .62 * sh[..., None]) * (1 - .72 * (ring * (1 - q["a"]))[..., None])
    t = q["t"] / np.maximum(q["a"], .01)
    t = t + GRAIN * np.where(t > 1.5, .55, .2)
    edge = q["steel"] & (t > 6.6) & (CHIP > 1.35)
    col = ramp(STONE, np.rint(t * 2) / 2 * 1.0)
    col[edge] = np.array([(138, 106, 108)]) * .92
    rr = q["red"]
    col[rr] = ramp(REDS, t)[rr]
    img = img * (1 - a) + col * a
    gm = np.clip(q["glass"] / 9, 0, 1)[..., None]
    # prąd: stopnie volt na szkle i w szczelinach, miękkie światło na metalu
    E = q["E"]
    lin = E * light
    hal = nd.gaussian_filter(lin, 5) * .85 + nd.gaussian_filter(lin, 16) * 1.1
    al = np.clip(arc, 0, 1)
    hal = hal + nd.gaussian_filter(al, 4) * .75 + nd.gaussian_filter(al, 18) * 1.6
    hq = np.clip(np.rint(np.clip(hal + GRAIN * .02, 0, 1.1) * 14) / 14, 0, 1.1)[..., None]
    img = img * (1 + hq * np.array([.25, .95, 1.9])) + hq * np.array([10, 38, 86])
    ev = np.clip(lin * 6.2, 0, 6)
    em = np.clip(lin * 3.2, 0, .93)[..., None]
    img = img * (1 - em) + ramp(VOLT, ev) * em
    img = img * (1 - gm) + np.array([172, 196, 232]) * gm
    k = np.clip(al * 1.35, 0, 1)[..., None]
    img = img * (1 - k) + ramp(VOLT, 3.2 + al * 3.4) * k
    return np.clip(img, 0, 255)


def lever_back(img, bg):
    """Obudowa wajchy zostaje ta sama (stal zwykłego panelu), nad ramą."""
    o = img.copy()
    p = o[488:588, 420:502]
    halo = (img - bg)[488:588, 420:502]
    del halo
    p[LM] = LEVER[LM] * np.array([1.06, 1.1, 1.18])
    return o


def arcs(n):
    a = load(n, "a")
    return np.clip(down(a[..., 0] * a[..., 3] / 255 / 255), 0, 1)


def u8(a):
    return Image.fromarray(np.clip(np.rint(a), 0, 255).astype(np.uint8))


def save(im, name):
    p = OUT / f"bonus_volt_c_{name}.png"
    im.save(p, optimize=True)
    print(p.name, im.size, p.stat().st_size // 1024, "KB")
    return p


def fx_rgba(arc):
    """Same łuki z poświatą, przezroczyste tło (warstwa NAD żywymi symbolami)."""
    glow = np.clip(nd.gaussian_filter(arc, 4) * 1.5 + nd.gaussian_filter(arc, 14) * 1.5, 0, .62)
    glow = np.rint(glow * 16) / 16
    k = np.clip(arc * 1.5, 0, 1)
    al = k + glow * (1 - k)
    rgb = ramp(VOLT, 3.2 + arc * 3.4) * k[..., None] + VOLT[3] * (glow * (1 - k))[..., None]
    rgb /= np.maximum(al, .001)[..., None]
    return Image.fromarray(np.dstack([rgb, al * 255]).clip(0, 255).astype(np.uint8), "RGBA")


def main():
    WORK.mkdir(parents=True, exist_ok=True)
    q = shade("m15", D["charge"]["m15"], None)
    zero = np.zeros((H, W))
    still = lever_back(compose(D["charge"]["m15"], q, zero, BARE), BARE)
    u8(still).save(WORK / "still.png")
    if FAST:
        return
    import pack_out
    pack_out.run(sys.modules["__main__"], q, still)


if __name__ == "__main__":
    main()
