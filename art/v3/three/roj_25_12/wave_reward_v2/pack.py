#!/usr/bin/env python3
"""python3 pack.py <katalog surowych> → assets/sprites/v3/roj/wave_reward_v2_{slip,in,stamp}.png

Papier, pasek, kreski, przerywane pole i rozdarcia liczy ten sam kod co dzisiejsze druki gry (firm_sheet /
gen_work_form – tylko import). Listwa i pieczątka z three.js, tony z tokenów. 1 komórka = 1 px w grze."""
import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[5]
sys.path.insert(0, str(ROOT / "art/v3"))
import firm_sheet as fs  # noqa: E402
import gen_level_orders as lo  # noqa: E402

OUT = ROOT / "assets/sprites/v3/roj"
S = 6
C = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
IRON, WOOD, BRASS, SLIT, RUBBER, GLASS = 1, 2, 3, 5, 7, 8
SEED = 163
W, H = 188, 56                                          # = dzisiejsza karteczka PhasePaySlip z „+50 +1”
F = {"kwota": (10, 10, 108, 12), "premia": (24, 24, 94, 12), "suma": (10, 41, 108, 12), "stempel": (120, 12, 62, 38)}  # x, y, w, h
WATCH = "...XXX... ....X...X ..XXXXX.. .XX...XX. .X..X..X. XX..X..XX X...XX..X XX.....XX .X.....X. .XX...XX. ..XXXXX..".split()
ODCISK = (121, 15, 60, 32)
RX, RY = 12, 14                                         # kwit w klatce `in`
IX, IY = 12, 64                                         # odcisk w klatce `stamp`


def mix(a, b, t):
    a, b = (C[v] if isinstance(v, str) else v for v in (a, b))
    return a * (1 - t) + b * t


RAMP = {
    IRON: [C["void-deep"], C["iron-shadow"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .55)],
    BRASS: [C["void-deep"], C["scab-deep"], mix("scab-deep", "gold-dark", .4), mix("scab-deep", "gold-dark", .7), C["gold-dark"], mix("gold-dark", "gold", .4), mix("gold-dark", "gold", .7), C["gold"]],
    WOOD: [C["void-deep"], C["scab-deep"], mix("scab-deep", "scab-dark", .6), C["scab-dark"], mix("scab-dark", "scab", .35), mix(mix("scab-dark", "scab", .5), "flesh-dark", .3), mix("scab", "flesh-dark", .6), C["flesh"]],
    SLIT: [C["void-deep"]] * 5 + [C["iron-shadow"]] * 3,
    RUBBER: [C["scab-dark"], C["scab"], C["scab"], C["blood"], C["blood"], C["blood"], C["alarm"], C["alarm"]],
}


def shift(a, dx, dy, fill=0):
    h, w = a.shape
    o = np.full_like(a, fill)
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def load(raw, k):
    ii = np.asarray(Image.open(raw / f"{k}_id.png").convert("RGBA")).astype(int)
    h, w = ii.shape[0] // S, ii.shape[1] // S
    blk = lambda a: a.reshape(h, S, w, S).swapaxes(1, 2).reshape(h, w, S * S)
    code = blk(np.where(ii[..., 3] > 128, ii[..., 0] * 256 + ii[..., 1], 0))
    best = np.zeros((h, w), int)
    for y, x in np.ndindex(h, w):
        v, c = np.unique(code[y, x], return_counts=True)
        if v[0] == 0:
            if c[0] > S * S * .55:
                continue
            v, c = v[1:], c[1:]
        best[y, x] = v[c.argmax()]
    m = code == best[..., None]
    key = (blk(np.asarray(Image.open(raw / f"{k}_key.png").convert("RGBA"))[..., 0] / 255.) * m).sum(-1) / np.maximum(m.sum(-1), 1)
    return best >> 8, best & 255, key


def paint(raw, k, ref=None, glow=0.):
    mat, part, key = load(raw, k)
    if ref is not None:                                  # nieruchome części nie migoczą
        key = np.where((mat == ref[0]) & (part == ref[1]), ref[2], key)
    on = mat > 0
    im = np.zeros((*mat.shape, 3))
    up = on & (shift(part, 0, 1) != part)                # górna krawędź bryły łapie światło
    for m, ramp in RAMP.items():
        t = np.clip(key * 1.05, 0, 1) ** 1.15 * 7.6 + np.where(up & (key > .3) & (m != SLIT), 1.1, 0)
        im[mat == m] = np.array(ramp)[np.clip(t.astype(int), 0, 7)][mat == m]
    g = mat == GLASS
    if g.any():
        im[g] = mix("scab-dark", "alarm", .25 + .75 * glow)
        y, x = np.argwhere(g)[0]
        im[y + 1, x] = C["bone"]
    low = on & (part != shift(part, 0, -1)) & (shift(part, 0, -1) > 0) & (mat != SLIT) & (mat != GLASS)
    im[low] = im[low] * .45 + C["void-deep"] * .55       # styk brył
    out = np.zeros((*mat.shape, 4))
    out[on] = np.c_[im[on], np.full(on.sum(), 255)]
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on, dx, dy, False)
    out[ring & ~on] = [*C["void-deep"], 255]
    return out


def slip():
    """Skrawek prawdziwego arkusza firmy (papier spod nagłówka), nadruk i rozdarcia w małej skali."""
    big = fs.paper(W + 120, 400, SEED, xm=4)
    img = big.crop((40, 90, 40 + W, 90 + H)).convert("RGBA")

    def draw(d):
        p = fs.PRINT
        for x in (4, 7):
            d.line([(x, 0), (x, H)], fill=p + (120,), width=1)
        d.rectangle([10, 3, W - 6, 6], fill=p + (240,))  # bordowy pasek nagłówka i kreska
        d.line([(10, 8), (W - 6, 8)], fill=p + (190,), width=1)
        d.line([(10, 22), (116, 22)], fill=p + (120,), width=1)
        d.line([(10, 37), (116, 37)], fill=p + (240,), width=1)  # podwójna kreska nad sumą
        d.line([(10, 39), (116, 39)], fill=p + (170,), width=1)
        for j, row in enumerate(WATCH):                  # stoper przy premii za zapas czasu
            for i, c in enumerate(row):
                if c == "X":
                    d.point((11 + i, 24 + j), fill=p + (255,))
        x, y, w, h = F["stempel"]                        # przerywane pole pieczątki
        for i in range(w):
            if i % 7 < 4 or i > w - 3:
                d.point([(x + i, y), (x + i, y + h - 1)], fill=p + (235,))
        for i in range(h):
            if i % 7 < 4 or i > h - 3:
                d.point([(x, y + i), (x + w - 1, y + i)], fill=p + (235,))
    img = fs.printed(img, SEED + 9, draw)
    a = np.asarray(img).astype(float)
    n = lambda s, r: lo.noise(W, H, r, s)
    yy, xx = np.mgrid[0:H, 0:W] + .5
    top = .5 + 1.3 * n(3, 9)[20] + .7 * n(4, 2)[9]      # rozdarta góra i dół: rdzeń papieru wystaje spod druku
    bot = .4 + 1.5 * n(5, 11)[30] + .7 * n(6, 2)[12]
    side = .4 + .8 * n(7, 3)[:, 5]
    ends = np.minimum(yy - top[None], H - bot[None] - yy)
    ply = np.minimum(ends, np.minimum(xx - side[:, None], W - side[::-1, None] - xx))
    core = np.clip(ends - 1.1 + .5, 0, 1)[..., None]
    rgb = a[..., :3] * (1 - .22 * np.exp(-np.clip(ply, 0, None) / 1.6))[..., None]
    rgb = rgb * core + np.array([246, 238, 230.]) * (1 - core)
    return np.dstack([rgb.clip(0, 255), 255 * np.clip(ply + .5, 0, 1)])


def imprint(wet):
    """Odcisk jak dzisiejsze pieczątki: podwójna krzywa ramka z ubytkami, środek pusty."""
    w, h = ODCISK[2:]
    k = 6
    d = Image.new("L", (w * k, h * k), 0)
    q = ImageDraw.Draw(d)
    for m, t in ((0, 2.2), (3.7, 1.3)):
        q.rectangle([m * k + 2, m * k + 2, (w - m) * k - 3, (h - m) * k - 3], fill=255)
        q.rectangle([(m + t) * k, (m + t) * k, (w - m - t) * k - 1, (h - m - t) * k - 1], fill=0)
    a = np.asarray(d).astype(float) / 255
    n = lambda s, r: lo.noise(w * k, h * k, r, s)
    yy, xx = np.mgrid[0:h * k, 0:w * k]                  # falujące krawędzie gumy
    a = a[np.clip(yy + (n(1, 60) - .5) * 6, 0, h * k - 1).astype(int), np.clip(xx + (n(2, 60) - .5) * 6, 0, w * k - 1).astype(int)]
    hole = np.clip((.6 * n(3, 5) + .4 * n(8, 22) - .29) * 9, 0, 1)
    a = a * hole * (.82 + .3 * n(4, 30)).clip(0, 1)
    a = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS)).astype(float)
    col = mix(np.array([182, 16, 18.]), "alarm", wet * .5)  # czerwień pliku stamp_paid
    return np.dstack([np.broadcast_to(col, (h, w, 3)), (a * 1.1).clip(0, 255)])


def img(a):
    return Image.fromarray(np.clip(a + .5, 0, 255).astype(np.uint8), "RGBA")


def tape(fr, name):
    w, h = fr[0].size
    im = Image.new("RGBA", (w * len(fr), h))
    for i, f in enumerate(fr):
        im.paste(f, (i * w, 0))
    im.save(OUT / f"wave_reward_v2_{name}.png", optimize=True)
    print(name, im.size, "klatka", (w, h), "×", len(fr))


def feed(raw, sl):
    ref, fr, FH, mouth = load(raw, "rail_0"), [], RY + H + 3, 10
    for i, vis in enumerate((9, 24, 41, 55, None, None)):
        c = Image.new("RGBA", (212, FH))
        y = mouth + vis - H if vis else RY + (2 if i == 4 else 0)  # 4: odcięty, opada 2 px; 5: spoczynek
        p = Image.new("RGBA", c.size)
        p.paste(sl, (RX, y))
        a = np.asarray(p).astype(float)
        a[:mouth, :, 3] = 0
        if vis:                                          # cień wargi przy wylocie
            for j, k in enumerate((.6, .42, .28, .16, .08)):
                a[mouth + j, :, :3] *= 1 - k
        rail = Image.new("RGBA", c.size)
        rail.paste(img(paint(raw, f"rail_{i}", ref, [.6, 1, .7, 1, .6, 0][i])), (0, 0))
        c.alpha_composite(rail)
        c.alpha_composite(img(a))
        fr.append(c)
    return fr


def stamp(raw):
    fr = []
    for i in range(5):
        c = Image.new("RGBA", (84, 100))
        if i >= 2:
            c.alpha_composite(img(imprint([0, 0, 1, .5, 0][i])), (IX, IY))
        if i in (0, 2, 3):                               # miękki cień wiszącej pieczątki
            d = {0: 5, 2: 1, 3: 6}[i]
            s = Image.new("L", c.size)
            ImageDraw.Draw(s).rectangle([IX + d, IY + d, IX + 60 - d // 2, IY + 32 - d // 2], fill={0: 95, 2: 110, 3: 60}[i])
            k = Image.new("RGBA", c.size, (*(int(v) for v in C["void-deep"]), 0)); k.putalpha(s.filter(ImageFilter.GaussianBlur(1 + d / 3)))
            c.alpha_composite(k)
        if i < 4:
            c.alpha_composite(img(paint(raw, f"stamp_{i}")))
        if i == 1:                                       # uderzenie: pył papieru i dwie krople tuszu
            r = np.random.default_rng(7)
            for j in range(18):
                x = 42 + (j % 2 * 2 - 1) * (36 + int(r.integers(0, 6))); y = 66 + int(r.integers(0, 32))
                c.putpixel((x, y), (*(int(v) for v in (C["bone"] if j % 4 else C["blood"])), 230))
        fr.append(c)
    return fr


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    sl = img(slip())
    tape([sl], "slip"); tape(feed(raw, sl), "in"); tape(stamp(raw), "stamp")
