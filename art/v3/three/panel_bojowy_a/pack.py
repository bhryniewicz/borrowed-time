#!/usr/bin/env python3
"""Panel bojowy a: przebiegi three.js → farba (drabina tonów zwykłej obudowy, kontur, ziarno), prąd volt, ektoplazma.
python3 pack.py <surowe> <robocze> <wyjscie> [--szybko]   (światło jak w ../roj_25_12/bonus_volt_c/pack.py)"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[4]
UI = ROOT / "assets/ui/side_panel"
RAW, WORK, OUT = map(Path, sys.argv[1:4])
D = json.loads((RAW / "data.json").read_text())
FAST = "--szybko" in sys.argv
W, H, S, CX, CY, CUT = 519, 1080, 2, 259, 405, 812
STEEL, DARK, CABLE, RED, GLOW, CORE, CERAM, RECESS, GLASS, COPPER, BRASS, ENAMEL, ECTO = range(1, 14)
C = lambda *h: np.array([[int(x[i:i + 2], 16) for i in (0, 2, 4)] for x in h], float)
STONE = np.array([(13, 12, 15), (20, 19, 23), (27, 26, 29), (32, 31, 36), (36, 35, 42), (44, 43, 55), (53, 52, 65), (75, 74, 90),
                  (92, 94, 115), (116, 119, 138), (169, 173, 184)], float)
REDS = np.array([(20, 12, 15), (43, 18, 24), (70, 20, 26), (110, 23, 25), (140, 23, 24), (172, 23, 23), (205, 60, 56)], float)
VOLT = np.array([(14, 17, 26), (22, 36, 62), (39, 82, 144), (62, 120, 188), (85, 159, 232), (160, 205, 246), (232, 244, 255)], float)
# mosiądz i miedź przygaszone: w grze złoto mają tylko monety
BRONZE = C("100d0f", "1b1618", "282022", "352b2b", "443734", "57463f", "6d5849", "866d59", "a2866d", "bfa58a", "dcc9b0")
COPP = C("110c0e", "20161a", "331f22", "4a2a2a", "633833", "7f4a3e", "9c604e", "b87a64", "d09a84", "e4bda9", "f0d6c6")
BONE = C("1b1a1d", "35302f", "524947", "71655f", "93857a", "b3a596", "cbbfae", "ddd2c2", "eae2d4", "f3ece0", "f8f3ea")
ECT = C("0d1712", "12261b", "1a3d29", "25593a", "357a4d", "4d9b62", "72bd7f", "a3dba6", "d8f4d2")
LADDER = {STEEL: STONE, DARK: STONE, CABLE: STONE, CERAM: STONE, CORE: STONE, RECESS: STONE, GLOW: STONE, ECTO: STONE, 0: STONE,
          RED: REDS, COPPER: COPP, BRASS: BRONZE, ENAMEL: BONE}
TONES = {STEEL: (2.3, 5.9, 2.8), DARK: (1.4, 4.2, .8), CABLE: (.6, 5.4, 2.4), CERAM: (2.4, 6.4, 2.6), RED: (.5, 4.8, 1.6),
         COPPER: (1.0, 5.6, 2.6), BRASS: (1.5, 5.6, 3.0), ENAMEL: (2.2, 3.7, .8), CORE: (.7, 3.2, 3.0)}


def noise(sc, seed, shape=(H, W), wrap=False):
    n = nd.gaussian_filter(np.random.default_rng(seed).standard_normal(shape), sc, mode="wrap" if wrap else "reflect")
    return n / n.std()


GRAIN = noise(.8, 1) * .5 + noise(2.6, 2) * .35 + noise(9, 3) * .3
CHIP = noise(1.6, 4)
STAIN = noise(14, 6)


def ramp(cols, t, hard=.82):
    t = np.clip(t, 0, len(cols) - 1.001)
    i = t.astype(int)
    f = np.clip((t - i - hard / 2) / (1 - hard), 0, 1)[..., None]
    return cols[i] * (1 - f) + cols[i + 1] * f


def load(n, k, box):
    x0, y0, x1, y1 = box
    return np.asarray(Image.open(RAW / f"{n}_{k}.png").convert("RGBA").crop((x0 * S, y0 * S, x1 * S, y1 * S))).astype(np.float32)


def down(a):
    return a.reshape(a.shape[0] // S, S, a.shape[1] // S, S, *a.shape[2:]).mean((1, 3))


def img_of(p):
    return np.asarray(Image.open(p).convert("RGB")).astype(float)


def bare():
    """Mur i filary zwykłej obudowy bez proporców, iglic, skrytek i pól (te przykrywa tarcza)."""
    b = np.vstack([img_of(UI / "v6/side-panel-top-wall.png"), img_of(UI / "v6/side-panel-bottom-wall.png")])
    src = b.copy()
    red = (b[..., 0] - b[..., 2] > 8) & (b[..., 0] - b[..., 1] > 12)
    red = nd.binary_dilation(nd.binary_closing(red, iterations=4), iterations=2)
    for x0, x1, y0, y1, sy in [(40, 112, 192, 434, 440), (408, 480, 192, 434, 440), (38, 104, 632, 850, 440), (416, 482, 632, 850, 440)]:
        for y in range(y0, y1):
            q = (y - y0) % 260
            sx = np.arange(x0, x1) if x0 < 200 else W - 1 - np.arange(x0, x1)
            m = red[y, x0:x1]
            b[y, x0:x1][m] = src[sy + (q if q < 130 else 259 - q), np.clip(sx, 58, 101)][m]
    for y in range(38, 124):
        q = (y - 38) % 60
        for x0, x1 in [(58, 110), (409, 461)]:
            b[y, x0:x1] = src[36 - (q if q < 30 else 59 - q), x0:x1]
    fill = img_of(UI / "v6/side-panel-fill-wall.png")
    for y in range(CUT, H):
        b[y] = fill[(y - 956) % 120]
    return b


V6 = img_of(UI / "v6/side-panel-top-wall.png")
BARE = bare()
FILL = img_of(UI / "v6/side-panel-fill-wall.png")
yy, xx = np.mgrid[0:H, 0:W]
LEVER = ((xx < 452) | ((xx < 484) & (yy > 503) & (yy < 582)) | ((yy > 522) & (yy < 560) & (xx < 502))) & (xx > 421) & (yy > 491) & (yy < 594)
MAN = {a["id"]: a for a in json.loads((ROOT / "data/assets.json").read_text())["assets"]}
CELLS = MAN["reel_cells"]


def cells(img):
    """Kamienie pól 1:1 ze zwykłej obudowy – podświetlenia i pokazy ReelGrid pasują bez zmian."""
    cw, ch = CELLS["cell_size"]
    sheet = np.asarray(Image.open(ROOT / CELLS["file"]).convert("RGBA"))[..., 3]
    for i, (x, y) in enumerate(CELLS["origins"]):
        m = nd.binary_dilation(np.pad(sheet[:ch, i * cw:(i + 1) * cw] > 127, 3), iterations=1)
        rim = nd.gaussian_filter(nd.binary_dilation(m, iterations=2).astype(float), .8)[..., None]
        s = (slice(y - 3, y + ch + 3), slice(x - 3, x + cw + 3))
        img[s] = img[s] * (1 - rim) + STONE[0] * rim
        img[s][m] = V6[s][m] * .97
    return img


NUM = ["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"]


def numerals():
    """Rzymskie cyfry malowane na emalii (kryjące 0..1), rysowane x4."""
    k = 4
    im = Image.new("L", (W * k, H * k))
    for n, s in enumerate(NUM):
        g = Image.new("L", (160, 160))
        d = ImageDraw.Draw(g)
        ws = [3.2 if c == "I" else 8.6 for c in s]
        tot = sum(ws) + 1.1 * (len(s) - 1)
        q = min(1, 21 / tot)
        x, y0, y1 = 80 - tot * q * k / 2, 80 - 6.2 * k, 80 + 6.2 * k
        for c, w in zip(s, ws):
            w *= q * k
            thick, thin = 1.9 * k * max(q, .75), .9 * k
            if c == "I":
                d.rectangle((x + w / 2 - thick / 2, y0, x + w / 2 + thick / 2, y1), fill=255)
            else:
                lo = x + w / 2 if c == "V" else x + w - thick / 2
                d.line((x + thick / 2, y0, lo, y1), fill=255, width=round(thick))
                d.line((x + w - thin / 2, y0, x + w / 2 if c == "V" else x + thin / 2, y1), fill=255, width=round(thin))
            x += w + 1.1 * q * k
        for y in (y0, y1):
            d.line((80 - tot * q * k / 2, y, 80 + tot * q * k / 2, y), fill=255, width=round(.8 * k))
        a = n * np.pi / 6
        g = g.rotate(-n * 30, Image.BICUBIC)
        im.paste(255, (round((CX + np.sin(a) * 234) * k) - 80, round((CY - np.cos(a) * 234) * k) - 80), g)
    return np.asarray(im.resize((W, H), Image.BOX)).astype(float) / 255


def gauges():
    """Podziałka manometrów ładunku: łuk 240°, kreski, grubsza końcówka „pusty”."""
    k = 4
    im = Image.new("L", (W * k, 80 * k))
    d = ImageDraw.Draw(im)
    for x in (50, W - 50):
        c = np.array([x, 40.]) * k
        d.arc([*(c - 22 * k), *(c + 22 * k)], 150, 390, 150, round(.7 * k))
        d.arc([*(c - 20.5 * k), *(c + 20.5 * k)], 150, 195, 230, round(3 * k))
        for i in range(13):
            a = np.radians(150 + i * 20)
            u = np.array([np.cos(a), np.sin(a)]) * k
            d.line([*(c + u * (15.5 if i % 3 == 0 else 18)), *(c + u * 22)], fill=255, width=round((1.5 if i % 3 == 0 else .9) * k))
    o = np.zeros((H, W))
    o[970:1050] = np.asarray(im.resize((W, 80), Image.BOX)).astype(float) / 255
    return o


NUMS = numerals()
GAUGE = gauges()


def shade(n, box=(0, 0, W, H), with_g=None):
    """Bryły → ton, maski i emisje (0..1). `with_g` – przebieg szkła (stały)."""
    N, I, Z = (load(n, k, box) for k in "niz")
    G = load(with_g, "g", box) if with_g else np.zeros_like(N)
    on = N[..., 3] > 0
    mat = np.where(on, np.rint(I[..., 0] / 16).astype(int), 0)
    obj = np.where(on, I[..., 1].astype(int), 0)
    v = N[..., :3] / 127.5 - 1
    z = Z[..., 0] / 255 * 200 * on
    lit = np.clip(-.52 * v[..., 0] + .66 * v[..., 1] + .54 * v[..., 2], 0, 1)
    spec = np.clip(-.36 * v[..., 0] + .46 * v[..., 1] + .81 * v[..., 2], 0, 1) ** 26
    occ = np.clip((nd.uniform_filter(z, 13) - z) / 12, 0, 1) * .75 + np.clip((nd.uniform_filter(z, 41) - z) / 26, 0, 1) * .45
    cast = np.zeros_like(z)
    for k in range(2, 17, 2):
        sh = nd.shift(z, (k, int(k * .6)), order=0, mode="nearest") - z
        cast = np.maximum(cast, np.clip((sh - k * .9) / 4, 0, 1))
    t = np.zeros_like(z)
    for m, (a, b, c) in TONES.items():
        q = mat == m
        t[q] = (a + b * lit ** 1.25 + c * spec)[q]
    t *= 1 - .5 * np.clip(occ, 0, 1)
    t *= 1 - .52 * cast
    e = np.zeros_like(on)
    for ax in (0, 1):
        dz = np.abs(np.diff(z, axis=ax))
        q = (dz > 4.2) | ((np.diff(obj, axis=ax) != 0) & (dz > 1.4))
        s0, s1 = [slice(None)] * 2, [slice(None)] * 2
        s0[ax], s1[ax] = slice(0, -1), slice(1, None)
        e[tuple(s0)] |= q
        e[tuple(s1)] |= q
    flat = (mat == GLOW) | (mat == ECTO)
    t[e & ~flat] *= .3
    t = np.where(mat == RECESS, .9 * (1 - .75 * np.clip(occ + cast, 0, 1)), t)
    t = np.where(flat, .7, t)
    solid = on & ~flat & (mat != RECESS)
    g = G[..., 3] > 0
    gv = np.where(g[..., None], G[..., :3] / 127.5 - 1, 0)
    side = np.where(np.abs(gv[..., 1]) > np.abs(gv[..., 0]) + .3, gv[..., 1], gv[..., 0])  # rura pozioma / pionowa
    horiz = g & (I[..., 1] == 5)
    side = np.where(horiz, -gv[..., 1], gv[..., 0])
    front = (mat == STEEL) | (mat == BRASS)
    rim = np.clip(1 - gv[..., 2], 0, 1) ** 2.2 * g
    st = np.exp(-((side + .58) / .085) ** 2) + np.exp(-((side - .72) / .07) ** 2) * .45 + np.exp(-((side + .3) / .03) ** 2) * .3
    glass = (rim * 2.6 + st * 3.4 * g) * ~front
    o = dict(t=down(t * on), a=down(on.astype(float)), solid=down(solid.astype(float)), z=down(z), glass=down(glass),
             volt=down((flat & (obj == 2)).astype(float)), ecto=down((g & (mat == ECTO)).astype(float)), side=down(side * g),
             horiz=down(horiz.astype(float)) > .5, tank=down((g & ~horiz).astype(float)) > .5,
             core=down((mat == CORE).astype(float)))
    for m in (RED, COPPER, BRASS, ENAMEL, STEEL):
        o[m] = down((mat == m).astype(float)) > .5
    o["dial"] = down((obj == 7).astype(float))
    return o


def paint(q, bg, box=(0, 0, W, H)):
    """Farba bez świecenia: maszyna bez ładunku."""
    x0, y0, x1, y1 = box
    c = (slice(y0, y1), slice(x0, x1))
    a = q["a"][..., None]
    sh = nd.gaussian_filter(np.roll(np.roll(q["solid"], 6, 0), 3, 1), 3.6)
    ring = nd.grey_dilation(q["solid"], 3)
    img = bg * (1 - .68 * sh[..., None]) * (1 - .72 * (ring * (1 - q["a"]))[..., None])
    t = q["t"] / np.maximum(q["a"], .01)
    t = t + GRAIN[c] * np.where(t > 1.5, .55, .2) + STAIN[c] * np.where(q[BRASS] | q[COPPER], .3, .1)
    t = np.rint(t * 2) / 2
    col = ramp(STONE, t)
    for m in (RED, COPPER, BRASS, ENAMEL):
        col[q[m]] = ramp(LADDER[m], t)[q[m]]
    edge = (q[STEEL]) & (t > 6.6) & (CHIP[c] > 1.35)
    col[edge] = np.array([127, 98, 98])
    worn = q[BRASS] & (t < 5) & (CHIP[c] > 1.9)
    col[worn] *= .55
    n = np.clip((NUMS[c] + GAUGE[c]) * 1.15, 0, 1)[..., None] * q[ENAMEL][..., None]
    col = col * (1 - n) + C("241a1c")[0] * n
    img = img * (1 - a) + col * a
    gm = np.clip(q["glass"] / 10, 0, 1)[..., None]
    img = img * (1 - gm) + np.array([150, 170, 190]) * gm
    # szyba nad zębatkami: dwa skośne, miękkie odblaski (poza tabliczkami i belkami)
    X, Y = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
    r = np.hypot(X - CX, Y - CY)
    win = (r < 216) & ((np.abs(X - CX) > 168) | (np.abs(Y - CY) > 178)) & (q["z"] < 26)
    d = (X - CX) * .82 + (Y - CY) * .57
    st = np.exp(-((np.abs(d + 105) - 6) / 13.) ** 4) * .085 + np.exp(-((d + 72) / 5.) ** 4) * .06 + np.exp(-((d - 128) / 12.) ** 4) * .055
    img = img + (np.array([165, 185, 215]) - img) * (nd.gaussian_filter(win.astype(float), .7) * st)[..., None]
    return img


def lever_back(img):
    m = nd.gaussian_filter(LEVER.astype(float), .5)[..., None]
    sh = nd.gaussian_filter(np.roll(LEVER.astype(float), 5, 0), 6)[..., None] * .7
    img = img * (1 - sh)
    big = np.vstack([V6, BARE[956:]])
    return img * (1 - m) + big * np.array([1.02, 1.04, 1.1]) * m


def light(img, src, E, col, strength=1.0, wide=(5, 16)):
    """Światło źródła E na farbie: tint + poświata, w stopniach."""
    hal = sum(nd.gaussian_filter(E, s) * k for s, k in zip(wide, (.85, 1.2))) * strength
    hq = np.clip(np.rint(np.clip(hal + GRAIN[:E.shape[0], :E.shape[1]] * .015, 0, 1.1) * 16) / 16, 0, 1.1)[..., None]
    n = col / col.max()
    return img * (1 + hq * n * 1.9) + hq * col * .42


def over(A, B, k=90.0):
    """Nakładka RGBA: na obrazie A daje B; alfa skaluje siłę światła."""
    d = B - A
    a = np.clip(np.abs(d).max(-1) / k, 0, 1)
    # kolor musi się mieścić w 0..255
    need = np.where(d > 0, d / np.maximum(255 - A, 1), -d / np.maximum(A, 1)).max(-1)
    a = np.clip(np.maximum(a, need), 0, 1)
    a[np.abs(d).max(-1) < 1.2] = 0
    rgb = A + d / np.maximum(a, .004)[..., None]
    return Image.fromarray(np.dstack([rgb, a * 255]).clip(0, 255).round().astype(np.uint8), "RGBA")


def u8(a):
    return Image.fromarray(np.clip(np.rint(a), 0, 255).astype(np.uint8))


def save(im, name, colors=0):
    p = OUT / f"battle_a_{name}.png"
    (im.quantize(colors, method=Image.Quantize.FASTOCTREE) if colors else im).save(p, optimize=True)
    print(p.name, im.size, p.stat().st_size // 1024, "KB", flush=True)


def main():
    WORK.mkdir(parents=True, exist_ok=True)
    q = shade("f0", with_g="f0")
    img = paint(q, BARE)
    img = lever_back(cells(img))
    u8(img).save(WORK / "still.png")
    np.savez(WORK / "still.npz", img=img)
    if FAST:
        return
    import pack_out
    pack_out.run(sys.modules["__main__"], q, img)


if __name__ == "__main__":
    main()
