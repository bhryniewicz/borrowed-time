#!/usr/bin/env python3
"""python3 pack.py <katalog surowych> → assets/sprites/v3/roj/ui_wave_reward_{slip,in,coin,stamp}.png

Render ×6 → kratka (1 komórka = 2 px) → tony z tokenów. Druk kwitu, odcisk, żar lampki i iskry rysowane tutaj.
W taśmie `in` kwit to ten sam rysunek co `slip`, przesuwany o całe komórki i przycinany w szczelinie."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
S = 6
C = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
IRON, WOOD, BRASS, PAPER, SLIT, LACQUER, RUBBER, GLASS, LEATHER, GOLD, ROPE = range(1, 12)


def mix(a, b, t):
    a, b = (C[v] if isinstance(v, str) else v for v in (a, b))
    return a * (1 - t) + b * t


PAP = [mix("scab-deep", "gold-dark", .25), mix("flesh-dark", "gold-dark", .5), mix("flesh-dark", "gold-dark", .25), mix("flesh", "gold-dark", .3),
       mix("flesh", "gold", .22), mix(mix("flesh", "bone-shade", .5), "gold", .18), mix("bone-shade", "gold", .16), mix("bone", "gold", .12)]
RAMP = {
    IRON: [C["void-deep"], C["iron-shadow"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .55)],
    BRASS: [C["void-deep"], C["scab-deep"], mix("scab-deep", "gold-dark", .4), mix("scab-deep", "gold-dark", .7), C["gold-dark"], mix("gold-dark", "gold", .5), C["gold"], mix("gold", "bone", .5)],
    GOLD: [C["scab-deep"], mix("scab-deep", "gold-dark", .6), C["gold-dark"], C["gold-dark"], mix("gold-dark", "gold", .6), C["gold"], C["gold"], mix("gold", "bone", .65)],
    PAPER: PAP, SLIT: [C["void-deep"]] * 4 + [C["iron-shadow"]] * 2 + [C["void"]] * 2,
    LACQUER: [C["void-deep"], C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .5), C["scab"], mix("scab", "blood", .5), C["blood"], C["alarm"]],
    RUBBER: [C["scab-deep"], C["scab-dark"], C["scab"], C["scab"], C["blood"], C["blood"], C["alarm"], C["alarm"]],
    LEATHER: [C["void-deep"], C["scab-deep"], mix("scab-deep", "flesh-dark", .18), mix("scab-dark", "flesh-dark", .3), mix("scab-dark", "flesh-dark", .5),
              mix("scab-dark", "flesh-dark", .72), mix("flesh-dark", "gold-dark", .3), mix("flesh", "gold-dark", .3)],
    ROPE: [C["scab-deep"], C["scab-dark"], mix("scab", "scab-dark", .4), C["scab"], C["scab"], C["blood"], C["blood"], C["alarm"]],
}
GAIN = {PAPER: .92, LEATHER: 1.02, IRON: .95}

# znak firmy (własny): rogata kłódka-tarcza z dziurką od klucza
LOGO = np.array([[c == "X" for c in s] for s in """
.X.............X.
XX.............XX
XX.............XX
XXX...........XXX
.XXXXXXXXXXXXXXX.
...XXXXXXXXXXX...
...XXXX...XXXX...
...XXXX...XXXX...
...XXXXX.XXXXX...
....XXXX.XXXX....
....XXX...XXX....
.....XXXXXXX.....
.......XXX.......""".split()])
CLOCK = np.array([[c == "X" for c in s] for s in "XXXXXXX .X...X. .XXXXX. ..XXX.. ...X... ..X.X.. .X.X.X. .XXXXX. XXXXXXX".split()])
COIN = np.array([[c == "X" for c in s] for s in "..XXXXX.. .X.....X. X.X...X.X X.XXXXX.X X.X.X.X.X X.XXXXX.X X..XXX..X .X.....X. ..XXXXX..".split()])

# pola kwitu w komórkach (x0, y0, x1, y1 włącznie) – w pikselach ×2
F = {"naglowek": (32, 7, 169, 19), "kwota_opis": (24, 27, 112, 40), "kwota": (118, 27, 169, 40), "premia_opis": (24, 44, 112, 57), "premia": (118, 44, 169, 57),
     "suma": (11, 66, 88, 88), "stempel": (96, 61, 169, 92)}


def shift(a, dx, dy, fill=0):
    H, W = a.shape
    o = np.full_like(a, fill)
    o[max(dy, 0):H + min(dy, 0), max(dx, 0):W + min(dx, 0)] = a[max(-dy, 0):H + min(-dy, 0), max(-dx, 0):W + min(-dx, 0)]
    return o


def noise(seed, nx, ny, H, W):
    g = np.random.default_rng(seed).random((ny + 1, nx + 1)).astype(np.float32)
    return np.asarray(Image.fromarray(g).resize((W, H), Image.BICUBIC))


def load(raw, k):
    ii = np.asarray(Image.open(raw / f"{k}_id.png").convert("RGBA")).astype(int)
    H, W = ii.shape[0] // S, ii.shape[1] // S
    blk = lambda a: a.reshape(H, S, W, S).swapaxes(1, 2).reshape(H, W, S * S)
    code = blk(np.where(ii[..., 3] > 128, ii[..., 0] * 256 + ii[..., 1], 0))
    best = np.zeros((H, W), int)
    for y in range(H):
        for x in range(W):
            v, c = np.unique(code[y, x], return_counts=True)
            if v[0] == 0:
                if c[0] > S * S * .55:
                    continue
                v, c = v[1:], c[1:]
            best[y, x] = v[c.argmax()]
    m = code == best[..., None]
    ch = lambda n: (blk(np.asarray(Image.open(raw / f"{k}_{n}.png").convert("RGBA"))[..., 0].astype(float) / 255) * m).sum(-1) / np.maximum(m.sum(-1), 1)
    return best >> 8, best & 255, ch("dep"), ch("key")


def paint(raw, k, ref=None, glow=0.0):
    """Bryły → (H, W, 4). `ref` = dane klatki odniesienia: nieruchome części biorą z niej światło, żeby nie migotały."""
    mat, part, z, key = load(raw, k)
    if ref is not None:
        key = np.where((mat == ref[0]) & (part == ref[1]) & (np.abs(key - ref[3]) < .08), ref[3], key)
    H, W = mat.shape
    on = mat > 0
    line, rim = np.zeros((H, W), bool), np.zeros((H, W), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq, mq = shift(part, dx, dy), shift(z, dx, dy), shift(mat, dx, dy)
        line |= on & (mq > 0) & (q != part) & (zq - z > .014)
        if dx > 0 or dy > 0:
            rim |= on & ((mq == 0) | ((q != part) & (z - zq > .004)))
    grain = (noise(3, W // 2, H // 2, H, W) - .5) + (noise(5, W // 7, H // 7, H, W) - .5) * 1.2
    im = np.zeros((H, W, 3))
    for m, ramp in RAMP.items():
        t = np.clip(key * GAIN.get(m, 1.05), 0, 1) ** 1.15 * 7.6 + {IRON: .55, BRASS: .45, LEATHER: .6, PAPER: .55}.get(m, 0) * grain
        t = np.where(rim & (key > .3) & (m != PAPER), t + 1.2, t)
        im[mat == m] = np.array(ramp)[np.clip(t.astype(int), 0, 7)][mat == m]
    g = mat == GLASS
    if g.any():
        yy, xx = np.mgrid[0:H, 0:W]
        cx, cy = xx[g].mean(), yy[g].mean()
        r = np.hypot(xx - cx, yy - cy)
        off = [C["scab-dark"], C["scab"], C["scab"]]
        hot = [mix("alarm", "bone", .55), C["alarm"], C["blood"]]
        for i, lim in enumerate((99, 4.6, 2.6)):
            q = g & (r <= lim)
            im[q] = mix(off[min(i, 2)], hot[2 - i], glow)
        if glow:                                          # żar na mosiądzu i ścianie obok
            q = on & ~g & (r < 13)
            im[q] = im[q] * (1 - .3 * glow) + C["alarm"] * .3 * glow * np.clip(im[q].max(-1) / 120, .2, 1)[:, None]
        im[g & (np.hypot(xx - cx + 2, yy - cy + 2) < .9)] = C["bone"]
    im[line] = C["void-deep"]
    out = np.zeros((H, W, 4))
    out[on] = np.c_[im[on], np.full(on.sum(), 255)]
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on, dx, dy, False)
    out[ring & ~on] = [*C["void-deep"], 255]
    return out


def imprint(im, x0, y0, wet, seed=21, mask=None):
    """Odcisk 74×32: podwójna ramka, znak firmy, puste pole napisu 62×12 od (6, 16)."""
    m = np.zeros((32, 74), bool)
    m[0:2], m[-2:], m[:, 0:2], m[:, -2:] = True, True, True, True
    for y in (0, 31):
        for x in (0, 73):
            m[y, x] = False
    m[3, 4:-4] = m[-4, 4:-4] = m[4:-4, 3] = m[4:-4, -4] = True
    m[0:15, 26:48] = False
    m[1:14, 28:45] = LOGO
    for x in (12, 52):                                    # belki po bokach znaku
        m[8, x:x + 10] = m[10, x + 2:x + 8] = True
    n = noise(seed, 37, 16, 32, 74) * .6 + noise(seed + 1, 14, 6, 32, 74) * .4
    m &= n > .27
    m[1:14, 28:45] = LOGO & (n[1:14, 28:45] > .16)      # znak ma zostać czytelny
    col = mix("scab", "blood", .55) if wet == 0 else mix("blood", "alarm", wet)
    sub = im[y0:y0 + 32, x0:x0 + 74]
    sub[m] = [*col, 255]
    d = m & (n > .6)
    sub[d] = [*(mix("scab", "blood", wet) if wet else C["scab"]), 255]
    if wet > .5:
        sub[m & (n > .47) & (n < .5)] = [*C["bone"], 255]


def slip(raw):
    mat, part, z, key = load(raw, "paper_0")
    H, W = mat.shape
    yy, xx = np.mgrid[0:H, 0:W]
    k0 = np.clip(.5 + (key - np.median(key)) * 2.4, 0, 1)  # łagodne fale arkusza, wzmocnione do paru tonów
    grain = (noise(3, 90, 50, H, W) - .5) * .9 + (noise(5, 22, 12, H, W) - .5) * 1.5
    edge = np.minimum.reduce([xx, W - 1 - xx, yy, H - 1 - yy]) + (noise(8, 45, 25, H, W) - .5) * 5
    t = 4.55 + k0 * 2.0 + grain * .8 - np.clip(4 - edge, 0, 4) * .42
    im = np.array(PAP)[np.clip(t.astype(int), 0, 7)]
    # kształt: góra ucięta zębami szczeliny, boki i dół postrzępione
    rng = np.random.default_rng(4)
    top = np.abs((np.arange(W) % 6) - 3)
    low = np.repeat(rng.choice([0, 0, 1, 1, 2], W // 5 + 1), 5)[:W]
    lf, rg = (np.repeat(rng.choice([0, 0, 0, 1], H // 4 + 1), 4)[:H] for _ in range(2))
    on = (yy >= top[xx]) & (yy < H - low[xx]) & (xx >= lf[yy]) & (xx < W - rg[yy])
    dark, red = mix("scab-deep", "void", .3), C["scab"]
    light = np.clip(np.floor(t) / 6, .65, 1.05)[..., None]

    def ink(m, c, a=1.0):
        im[m] = im[m] * (1 - a) + np.asarray(c) * light[m] * a
    box = lambda a, b, c, d: (xx >= a) & (xx <= c) & (yy >= b) & (yy <= d)
    frame = lambda a, b, c, d: box(a, b, c, d) & ~box(a + 1, b + 1, c - 1, d - 1)

    def glyph(g, x, y, c, a=1.0):
        m = np.zeros((H, W), bool); m[y:y + g.shape[0], x:x + g.shape[1]] = g; ink(m, c, a)

    def blank(f, c, double=False):
        a, b, e, d = F[f]
        ink(box(a, b, e, d), C["bone"], .3)
        ink(frame(a, b, e, d), c, .95)
        ink(((yy == b + 1) & (xx > a) & (xx < e)) | ((xx == a + 1) & (yy > b) & (yy < d)), PAP[2], .55)
        if double:
            ink(frame(a - 2, b - 2, e + 2, d + 2), c, .95)
            for x in (a - 2, e + 1):
                for y in (b - 2, d + 1):
                    ink(box(x, y, x + 1, y + 1), C["blood"])
    glyph(LOGO, 10, 7, red)
    ink(box(10, 22, 169, 22), dark, .8); ink((yy == 24) & (xx >= 10) & (xx <= 169) & (xx % 3 < 2), dark, .5)
    glyph(COIN, 11, 29, dark, .85); glyph(CLOCK, 12, 46, dark, .85)
    for n in ("kwota", "premia"):
        a, b, e, d = F[n + "_opis"]
        ink((yy == d) & (xx >= a) & (xx <= e + 4) & (xx % 3 == 0), dark, .75)     # kropki prowadzące do kwoty
        blank(n, dark)
    blank("suma", red, True)
    # miejsce na stempel: kreskowana ramka z bladym znakiem
    a, b, e, d = F["stempel"]
    ink(frame(a, b, e, d) & ((xx + yy) % 6 < 4), red, .6)
    glyph(LOGO, 124, 62, red, .22)
    for i, w in enumerate((60, 44)):                      # drobny druk u dołu
        ink((yy == 93 + i * 2) & (xx >= 11) & (xx < 11 + w) & (np.random.default_rng(9 + i).random(W)[xx] > .25), dark, .42)
    out = np.zeros((H, W, 4))
    out[on] = np.c_[im[on], np.full(on.sum(), 255)]
    e = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        e |= ~shift(on, dx, dy, False)
    out[on & e, :3] = mix("scab-deep", "gold-dark", .3)
    return out


def tape(fr, name):
    H, W = fr[0].shape[:2]
    im = Image.new("RGBA", (W * 2 * len(fr), H * 2))
    for i, f in enumerate(fr):
        im.paste(Image.fromarray(np.clip(f + .5, 0, 255).astype(np.uint8)).resize((W * 2, H * 2), 0), (i * W * 2, 0))
    im.save(OUT / f"ui_wave_reward_{name}.png", optimize=True)
    print(name, im.size, "klatka", (W * 2, H * 2), "×", len(fr))


def over(dst, src, x, y, y_min=0):
    for j in range(src.shape[0]):
        if y_min <= y + j < dst.shape[0]:
            row = dst[y + j, x:x + src.shape[1]]
            q = src[j, :, 3] > 0
            row[q] = src[j][q]


FW, FH, MOUTH, REST = 204, 153, 34, 50                  # klatka `in`, komórka wylotu szczeliny, góra kwitu w spoczynku
LEN = [7, 34, 66, 98, None, None]                       # ile komórek kwitu wystaje; None = odcięty
DROP = {4: REST + 2 - 100, 5: REST - 100}


def feed(raw, sl):
    ref, fr = load(raw, "slot_0"), []
    for i in range(6):
        c = np.zeros((FH, FW, 4))
        s = paint(raw, f"slot_{i}", ref, [.55, 1, .75, 1, .6, 0][i])
        c[:48] = s
        top = MOUTH + LEN[i] - 100 if LEN[i] else DROP[i] + 100
        for dy, dx in zip(*np.nonzero(LOGO)):           # znak firmy na tarczy skrzynki
            c[11 + dy, 94 + dx, :3] = C["gold"] if dx < 10 else mix("gold-dark", "gold", .4)
        q = c.copy()
        over(q, sl, 12, top, MOUTH)
        if LEN[i]:                                      # cień wargi na papierze przy wylocie
            for j, a in enumerate((.72, .5, .32, .18, .1)):
                row = q[MOUTH + j, 12:192]
                m = row[:, 3] > 0
                row[m, :3] = row[m, :3] * (1 - a) + C["void-deep"] * a
        fr.append(q)
    return fr


def spark(im, cx, cy, i):
    for a, d in ((-2.6, 13), (-2.1, 17), (-1.57, 15), (-1.0, 17), (-.5, 13)):
        x, y = cx + np.cos(a) * d * 1.05, cy + np.sin(a) * d * .8
        for r in range(2):
            px, py = int(round(x + np.cos(a) * r * 1.4)), int(round(y + np.sin(a) * r * 1.4))
            if 0 <= px < im.shape[1] and 0 <= py < im.shape[0]:
                im[py, px] = [*(C["bone"] if r else C["gold"]), 255]


def coins(raw):
    ref, fr = load(raw, "coin_0"), []
    for i in range(8):
        im = paint(raw, f"coin_{i}", ref)
        y0 = 53 if i % 4 != 3 else 54                   # znak firmy wytłoczony na mieszku
        for dy, dx in zip(*np.nonzero(LOGO)):
            y, x = y0 + dy, 32 + dx
            im[y, x, :3] = C["gold"] if (dy < 5 and dx < 10) else mix("gold-dark", "gold", .35)
            if not (dy + 1 < 13 and LOGO[dy + 1, dx]):
                im[y + 1, x, :3] = C["scab-deep"]
        if i % 4 == 3:
            spark(im, 40, 31, i)
        fr.append(im)
    return fr


IX, IY = 11, 62                                         # odcisk w klatce stempla


def stamp(raw):
    fr = []
    for i in range(5):
        im = np.zeros((100, 96, 4))
        if i >= 2:
            imprint(im, IX, IY, [0, 0, 1, .6, 0][i])
        if i == 4:
            fr.append(im); continue
        if i in (0, 2, 3):                              # cień wiszącego stempla
            d = {0: 5, 2: 1, 3: 9}[i]
            sh = np.zeros((100, 96), bool); sh[IY + d:IY + 33 - d // 2, IX + d + 3:min(96, IX + 78 - d)] = True
            q = sh & (im[..., 3] == 0)
            im[q] = [*C["void-deep"], {0: 90, 2: 80, 3: 45}[i]]
        t = paint(raw, f"stamp_{i}")
        q = t[..., 3] > 0
        im[q] = t[q]
        if i == 1:                                      # uderzenie: krople i pył po bokach
            rng = np.random.default_rng(7)
            for j in range(26):
                s = j % 2 * 2 - 1
                x, y = 48 + s * (42 + int(rng.integers(0, 6))), 64 + int(rng.integers(0, 34))
                if im[y, x, 3] == 0 and 0 < x < 95:
                    im[y, x] = [*(C["bone"] if j % 3 else C["alarm"]), 255]
        fr.append(im)
    return fr


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    sl = slip(raw)
    tape([sl], "slip"); tape(feed(raw, sl), "in"); tape(coins(raw), "coin"); tape(stamp(raw), "stamp")
