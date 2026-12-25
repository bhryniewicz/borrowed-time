#!/usr/bin/env python3
"""python3 pack.py <katalog renderów> → assets/sprites/v3/roj/wave_calls_v2_*.png (piksel 2 px; pismo 1 px).

Render ×4 schodzi do kratki: materiał i część = większość, ton = średnia; ton na rampę z tokenów palety, kontur
`void-deep`, brzeg od światła. Iskry i kurz uderzenia, stoper i płytki blask żaru rysowane tutaj.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
S = 4
C = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
IRON, STONE, BRASS, FIELD, WAX, CLOTH, PAPER, INK, EMBER, WOOD, HORN, SAND, GLASS, DARK, STEEL, LAMP = range(1, 17)
# w, h, margines boczny, górny, dolny, liczba klatek (jak w scene.js)
KINDS = {"start": (210, 32, 24, 14, 14, 6), "miniboss": (256, 32, 24, 14, 14, 8), "boss": (300, 32, 26, 14, 14, 8),
         "start_strip": (450, 36, 6, 26, 10, 6), "miniboss_strip": (450, 36, 6, 26, 10, 8),
         "boss_strip": (450, 36, 6, 26, 10, 8), "prep": (210, 32, 4, 18, 6, 6)}
DY = {"prep": [16, 6, -2, 1, -1, 0]}                       # przesunięcie zawieszki w górę (jak MOVE w scene.js)
HIT = 2


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


RAMP = {
    IRON: [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .5), C["ash-light"]],
    STEEL: [C["iron-shadow"], C["void-2"], C["panel"], mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .4), mix("ash-light", "flesh-dark", .8), C["flesh-dark"]],
    STONE: [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .6), C["ash-light"]],
    BRASS: [C["void-deep"], C["scab-deep"], mix("scab-deep", "gold-dark", .35), mix("scab-deep", "gold-dark", .65), C["gold-dark"], C["gold-dark"], mix("gold-dark", "gold", .5), C["gold"]],
    FIELD: [C["void-deep"]] * 3 + [C["iron-shadow"]] * 5,
    DARK: [C["void-deep"]] * 5 + [C["iron-shadow"]] * 3,
    WAX: [C["scab-deep"], C["scab-dark"], C["scab"], C["scab"], mix("scab", "blood", .5), C["blood"], C["blood"], C["alarm"]],
    CLOTH: [C["void-deep"], C["scab-deep"], C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .5), C["scab"], C["scab"], mix("scab", "blood", .4)],
    PAPER: [C["flesh-dark"], C["flesh-dark"], C["flesh"], C["flesh"], mix("flesh", "bone-shade", .5), C["bone-shade"], C["bone-shade"], mix("bone-shade", "bone", .5)],
    WOOD: [C["void-deep"], C["scab-deep"], C["scab-deep"], C["scab-dark"], C["scab-dark"], mix("scab-dark", "scab", .5), C["scab"], mix("scab", "flesh-dark", .5)],
    HORN: [C["scab-deep"], C["scab-dark"], mix("scab-dark", "flesh-dark", .4), mix("scab-dark", "flesh-dark", .75), C["flesh-dark"], C["flesh"], C["flesh"], C["bone-shade"]],
    SAND: [C["bone-shade"]] * 4 + [C["bone"]] * 4,
    GLASS: [C["ash-light"], C["ash-light"], mix("ash-light", "flesh-dark", .5), C["flesh-dark"], C["flesh-dark"], C["flesh-dark"], C["flesh"], C["bone"]],
}
HEAT = [C["scab-dark"], C["scab"], mix("scab", "blood", .6), C["blood"], mix("blood", "alarm", .6), C["alarm"], mix("alarm", "bone", .35), mix("alarm", "bone", .75)]
GRAIN = {IRON: .9, STEEL: .7, STONE: 1.7, BRASS: .7, PAPER: .7, WOOD: .8, CLOTH: .9, WAX: .4, HORN: .6}
GAIN = {PAPER: .95, FIELD: 1, STEEL: .95}


def shift(a, dx, dy, fill=0):
    H, W = a.shape
    o = np.full_like(a, fill)
    o[max(dy, 0):H + min(dy, 0), max(dx, 0):W + min(dx, 0)] = a[max(-dy, 0):H + min(-dy, 0), max(-dx, 0):W + min(-dx, 0)]
    return o


def noise(seed, shape, cell):
    H, W = shape
    g = np.random.default_rng(seed).random((H // cell + 2, W // cell + 2)).astype(np.float32)
    return np.asarray(Image.fromarray(g).resize((W, H), Image.BICUBIC))


def draw(raw, k, i):
    w, h, px, py, pb, n = KINDS[k]
    W, H = w + 2 * px, h + py + pb
    blk = lambda a: a.reshape(H, S, W, S).swapaxes(1, 2).reshape(H, W, S * S)
    ii = np.asarray(Image.open(raw / f"{k}_{i}_id.png").convert("RGBA")).astype(int)
    code = blk(np.where(ii[..., 3] > 128, ii[..., 0] * 65536 + ii[..., 2] * 256 + ii[..., 1], 0))
    ch = lambda p: blk(np.asarray(Image.open(raw / f"{k}_{i}_{p}.png").convert("RGBA"))[..., 0].astype(float) / 255)
    cnt = (code[..., None] == code[..., None, :]).sum(-1)
    cnt = np.where((code == 0) & (cnt <= S * S * .5), 0, cnt)
    best = np.take_along_axis(code, cnt.argmax(-1)[..., None], -1)[..., 0]
    m = code == best[..., None]
    avg = lambda a: (a * m).sum(-1) / np.maximum(m.sum(-1), 1)
    mat, part, z, key = best >> 16, best & 65535, avg(ch("dep")), avg(ch("key"))
    on = mat > 0
    yy, xx = np.mgrid[0:H, 0:W]
    grain = (noise(3, (H, W), 2) - .5) + (noise(5, (H, W), 6) - .5) * 1.2
    im = np.zeros((H, W, 3))
    line, rim = np.zeros((H, W), bool), np.zeros((H, W), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq, mq = shift(part, dx, dy), shift(z, dx, dy), shift(mat, dx, dy)
        line |= on & (mq > 0) & (q != part) & (zq - z > .02) & ~np.isin(mat, [INK, FIELD])
        if dx > 0 or dy > 0:
            rim |= on & ((mq == 0) | ((q != part) & (z - zq > .006)))
    for mm, ramp in RAMP.items():
        s = mat == mm
        t = np.clip(key * GAIN.get(mm, 1), 0, 1) ** 1.1 * 7.7 + grain * GRAIN.get(mm, 0)
        t = np.where(rim & (key > .3) & (mm not in (DARK, FIELD, PAPER, SAND)), t + 1.2, t)
        im[s] = np.array(ramp)[np.clip(t, 0, 7).astype(int)][s]
    im[line] = C["void-deep"]
    # rysy na żelazie
    rng = np.random.default_rng(4)
    for y, x in zip(rng.integers(0, H, W), rng.integers(0, W - 3, W)):
        if (mat[y, x:x + 3] == IRON).all() and not line[y, x:x + 3].any() and key[y, x] > .4:
            im[y, x:x + 3] = C["ash-light"] if x % 2 else C["void-2"]
    # żar i jego blask na sąsiednim metalu
    e = np.isin(mat, [EMBER, LAMP])
    if e.any():
        flare = "boss" in k and i == n - 2
        glow = np.zeros((H, W))
        for y, x in zip(*np.nonzero(e)):
            glow += np.exp(-((xx - x) ** 2 + (yy - y) ** 2) / (60 if flare else 26))
        if (mat == LAMP).any():
            glow *= np.where(np.abs(xx - W / 2) > w / 2 - 34, .3, 1)
        glow = np.floor(np.clip(glow / 26, 0, 1) * 6) / 6
        lit = on & ~e & ~np.isin(mat, [FIELD, INK])
        a = (glow * .6 * np.where(line, .3, 1))[..., None]
        im = np.where(lit[..., None], im * (1 - a) + C["alarm"] * a, im)
        inner = e.copy()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            inner &= shift(e, dx, dy, False)
        im[e] = HEAT[4]
        im[inner] = HEAT[7 if flare else 5]
        big = inner & (noise(7, (H, W), 4) > .52)
        im[big] = HEAT[7 if flare else 6]
        lampy = mat == LAMP                                # latarnie: żar od dołu, u góry gaśnie
        if lampy.any():
            ys = np.nonzero(lampy)[0]
            v = (yy - ys.min()) / max(np.ptp(ys), 1)
            lv = v * 4.2 + (noise(7, (H, W), 4) - .5) * 2.2 + (1.8 if flare else 0)
            im[lampy] = np.array(HEAT)[np.clip(lv, 0, 6).astype(int)][lampy]
    out = np.zeros((H, W, 4))
    out[on] = np.c_[im[on], np.full(on.sum(), 255)]
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (0, 2), (1, 2), (1, 1)):   # dół o komórkę grubszy = twardy cień
        ring |= shift(on, dx, dy, False)
    out[ring & ~on] = [*C["void-deep"], 255]
    if k == "prep":
        stoper(out, px + 17, py + h - 14 - DY[k][i])
    if HIT <= i <= HIT + 2 and k in ("start", "miniboss", "boss"):
        sparks(out, k, i - HIT, w, h, px, py)
    return Image.fromarray(np.clip(out + .5, 0, 255).astype(np.uint8))


def stoper(out, cx, cy):
    """Zatrzymany stoper: koperta i tarcza jak symbol czasu z bębnów, wskazówki stoją, przycisk wciśnięty."""
    put = lambda x, y, c: out.__setitem__((cy + y, cx + x), [*(C[c] if isinstance(c, str) else c), 255])
    for y in range(-17, -10):                              # szyjka i wciśnięty przycisk
        for x in range(-4, 5):
            if abs(x) <= (4 if y in (-16, -15, -14) or y == -17 else 2):
                e = abs(x) == 4 or y == -17 or (abs(x) == 2 and y > -14)
                put(x, y, "void-deep" if e else "bone-shade" if x < 0 else "flesh" if x < 2 else "flesh-dark")
    for y in range(-12, 13):
        for x in range(-12, 13):
            r = (x * x + y * y) ** .5
            if r > 12.3:
                continue
            c = "void-deep" if r > 11.2 else None
            if c is None and r > 8.6:
                c = ("bone-shade" if x + y < -6 else "flesh" if x + y < 3 else "flesh-dark")
            elif c is None and r > 7.7:
                c = "void-deep"
            elif c is None:
                c = "bone-shade" if x + y > 7 else "bone"
            put(x, y, c)
    for x, y in ((0, -7), (7, 0), (0, 7), (-7, 0)):
        put(x, y, "flesh-dark")
    for x, y in ((0, 0), (0, -1), (0, -2), (0, -3), (0, -4), (0, -5), (1, 1), (2, 1), (3, 2), (4, 2), (1, 0)):
        put(x, y, "void-deep")
    for x, y in ((-1, -1), (-2, -2), (-2, -3), (-3, -4), (-3, -5)):
        put(x, y, "blood")


# --- pismo „odparto": papier, pasek, pole pieczątki, stempel i narzędzie wzięte z druków w grze (piksel 1:1) ---
UI = ROOT / "assets/ui"
# rozmiar, pole pieczątki (x, y, w, h)
DOCS = {"cleared": ((460, 88), (30, 23, 106, 53)), "cleared_strip": ((900, 72), (30, 22, 78, 39))}
DOC_M = (14, 100, 14)                                      # margines klatki: boki, góra, dół


def paper(k):
    (w, h), (bx, by, bw, bh) = DOCS[k]
    src = Image.open(UI / "form/form_credit_warning.png").convert("RGBA")
    al = np.asarray(src)[..., 3] > 128                     # bez pustych wierszy nad i pod rwanym brzegiem
    ys = np.nonzero(al.mean(1) > .02)[0]
    src = src.crop((0, ys[0], src.width, ys[-1] + 1))
    f = np.asarray(src).astype(float)
    if w > f.shape[1]:                                     # pas dłuższy niż druk: środek przedłużony odbiciem
        f = np.concatenate([f[:, :440], f[:, 340:440][:, ::-1], f[:, 340:]], 1)
    H, W = f.shape[:2]
    def rows(a):                                           # lewy i prawy brzeg druku, płynny styk pośrodku
        L, R = a[:, :w], a[:, W - w:]
        t = np.clip((np.arange(w) - w / 2 + 40) / 80, 0, 1)[None, :, None]
        return L * (1 - t) + R * t
    top, mid, bot = rows(f[:14]), rows(f[150:150 + h]), rows(f[H - 20:])
    o = mid.copy()
    # rwane brzegi: przejście z rysunku brzegu w papier na 4 px
    o[:14], o[h - 20:] = top, bot
    for j in range(4):
        q = (j + 1) / 5
        o[10 + j] = top[10 + j] * (1 - q) + mid[10 + j] * q
        o[h - 17 - j] = bot[3 - j] * (1 - q) + mid[h - 17 - j] * q
    ink = lambda y0, y1, x0, x1, a: o.__setitem__((slice(y0, y1), slice(x0, x1), slice(0, 3)), o[y0:y1, x0:x1, :3] * (1 - a) + RED * a)
    RED = f[40:50, 100:300, :3].mean((0, 1))
    y0 = 12
    o[y0:y0 + 6, 28:w - 16, :3] = f[34:40, 28:w - 16, :3]  # bordowy pasek z tego samego druku
    ink(y0 + 7, y0 + 8, 28, w - 16, .8)
    for x in range(bx, bx + bw):                           # przerywane pole pieczątki
        if (x - bx) % 12 < 8:
            ink(by, by + 1, x, x + 1, .85), ink(by + bh - 1, by + bh, x, x + 1, .85)
    for y in range(by, by + bh):
        if (y - by) % 12 < 8:
            ink(y, y + 1, bx, bx + 1, .85), ink(y, y + 1, bx + bw - 1, bx + bw, .85)
    o[..., 3] = np.where(o[..., 3] > 128, 255, 0)
    return Image.fromarray(np.clip(o + .5, 0, 255).astype(np.uint8))


def doc(k):
    (w, h), (bx, by, bw, bh) = DOCS[k]
    mx, mt, mb = DOC_M
    pap = paper(k)
    st = Image.open(UI / "stamp/stamp_boss_down.png").convert("RGBA")
    st = st.crop(st.getbbox())
    q = (bw - 8) / st.width
    st = st.resize((bw - 8, round(st.height * q)), Image.LANCZOS)
    tool = Image.open(UI / "stamp/undevil_stamp_tool.png").convert("RGBA")
    tool = tool.crop(tool.getbbox())
    tw = round(bw * .82)
    tool = tool.resize((tw, round(tool.height * tw / tool.width)), Image.LANCZOS)
    fr = []
    # (przesunięcie pisma, wysokość narzędzia nad papierem albo None, stan tuszu)
    for dy, up, ink in ((10, 26, 0), (0, 12, 0), (2, 0, 0), (-1, 14, 2), (0, 34, 1), (0, None, 1)):
        c = Image.new("RGBA", (w + 2 * mx, h + mt + mb))
        sh = Image.new("RGBA", pap.size, (*C["void-deep"].astype(int), 255))
        c.paste(sh, (mx, mt + dy + 3), pap)                # twardy cień jak u żelaznych tablic
        c.alpha_composite(pap, (mx, mt + dy))
        cx, cy = mx + bx + bw // 2, mt + dy + by + bh // 2
        if ink:
            s = np.asarray(st).astype(float)
            s[..., 3] *= 1 if ink == 2 else .88
            c.alpha_composite(Image.fromarray(s.astype(np.uint8)), (cx - st.width // 2, cy - st.height // 2))
        if up is not None:
            if up < 30:                                    # cień narzędzia na papierze
                e = np.zeros((c.height, c.width, 4), np.uint8)
                yy, xx = np.mgrid[0:c.height, 0:c.width]
                m = ((xx - cx - up / 2) / (tw * .52)) ** 2 + ((yy - cy - 8) / 13) ** 2 < 1
                e[m & (np.asarray(c)[..., 3] > 0)] = [*C["void-deep"].astype(int), 110]
                c.alpha_composite(Image.fromarray(e))
            top = cy + 14 - up - tool.height
            t = tool.crop((0, max(0, -top), tool.width, tool.height))
            c.alpha_composite(t, (cx - tw // 2 + up // 4, max(0, top)))
        fr.append(c)
    return fr


def sparks(out, k, t, w, h, px, py):
    """Kurz i iskry spod krawędzi: lecą na zewnątrz przez trzy klatki; tylko tam, gdzie tło jest puste."""
    H, W = out.shape[:2]
    rng = np.random.default_rng(21)
    free = out[..., 3] == 0
    cols = ["bone", "bone-shade", "flesh"] if k == "start" else ["bone", "alarm", "blood"]
    reach = 11
    for j in range(int((w + h) / 4)):
        u = rng.random() * 2 * (w + h)
        x, y, dx, dy = ((u, 0, 0, -1) if u < w else (w, u - w, 1, 0) if u < w + h else (u - w - h, h, 0, 1) if u < 2 * w + h else (0, u - 2 * w - h, -1, 0))
        dx, dy = dx + (x / w - .5) * .9, dy + (y / h - .5) * .5
        v, big = .2 + rng.random() ** 1.4 * .95, rng.random() < .3
        r = (2.5, 7.5, 11)[t] / 11 * reach * v + (0 if t else 2)
        X, Y = px + x + dx * r, py + y + dy * r
        if big:                                            # obłoczek kurzu
            q = (2.6, 2.2, 1.2)[t]
            for yy in range(int(Y - 3), int(Y + 4)):
                for xx in range(int(X - 4), int(X + 5)):
                    if 0 <= yy < H and 0 <= xx < W and free[yy, xx] and ((xx - X) / 1.4) ** 2 + (yy - Y) ** 2 < q * q:
                        out[yy, xx] = [*C["ash-light" if yy < Y else "panel"], 255]
        elif t < 2 or v > .6:
            for s in range((5, 3, 1)[t]):
                xx, yy = int(X + dx * s), int(Y + dy * s)
                if 0 <= yy < H and 0 <= xx < W and free[yy, xx]:
                    out[yy, xx] = [*C[cols[min(t + (s < 1), 2)]], 255]


def save(name, fr, box):
    """Obraz spoczynku = wycinek ostatniej klatki; taśma pozioma."""
    fr[-1].crop(box).save(OUT / f"wave_calls_v2_{name}.png", optimize=True)
    st = Image.new("RGBA", (fr[0].width * len(fr), fr[0].height))
    for i, f in enumerate(fr):
        st.paste(f, (i * f.width, 0))
    st.save(OUT / f"wave_calls_v2_{name}_in.png", optimize=True)
    a = np.asarray(fr[-1])[..., 3].copy()
    a[box[1]:box[3], box[0]:box[2]] = 0
    print(name, (box[2] - box[0], box[3] - box[1]), "klatka", fr[0].size, "x", len(fr), "margines", box[:2], "poza kadrem:", int((a > 0).sum()))


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    for k, (w, h, px, py, pb, n) in KINDS.items():
        if (raw / f"{k}_{n - 1}_key.png").exists():
            fr = [draw(raw, k, i) for i in range(n)]
            save(k, [f.resize((f.width * 2, f.height * 2), 0) for f in fr], (px * 2, py * 2, (px + w) * 2, (py + h) * 2))
    for k, ((w, h), _) in DOCS.items():
        save(k, doc(k), (DOC_M[0], DOC_M[1], DOC_M[0] + w, DOC_M[1] + h + 3))
