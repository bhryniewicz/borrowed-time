#!/usr/bin/env python3
"""python3 pack.py <katalog renderu> – render → PNG (komórka 2 px). Nadruk, strzępy papieru i stemple powstają tu, na siatce."""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import zoom, binary_dilation

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[4]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
def C(s):
    v = [np.array([int(TOK[k][i:i + 2], 16) for i in (1, 3, 5)], float) for k in s.split("+")]
    return sum(v) / len(v)
S = 4
MATS = ["sheet", "roll", "brass", "iron", "wax", "wax_in", "ribbon", "brass_d"]
PAPER = "scab-dark+gold-dark flesh-dark+gold-dark flesh-dark+flesh-dark+gold flesh-dark+flesh+gold flesh+flesh+gold flesh+bone-shade+gold flesh+bone-shade+bone-shade+gold"
RAMP = {
    "roll": "scab-deep+gold-dark scab-dark+gold-dark+flesh-dark flesh-dark+gold-dark flesh-dark+flesh-dark+gold flesh-dark+flesh+gold flesh+flesh+gold flesh+bone-shade+gold",
    "brass": "scab-deep void+gold-dark panel+gold-dark gold-dark gold-dark gold-dark+gold gold",
    "brass_d": "void-deep scab-deep void+gold-dark panel+gold-dark gold-dark gold-dark+gold",
    "iron": "void-deep iron-shadow void void-2 panel ash-light", "ribbon": "scab-deep scab-dark scab-dark scab",
    "wax": "scab-dark scab-dark+scab scab scab+blood blood blood+alarm", "wax_in": "scab-dark scab scab scab+blood",
}
PITCH, X0, NF = 52, 34, 6                                    # pola taśmy (komórki)


def grain(w, h, seed, k, wrap=False):
    r = np.random.default_rng(seed); a = r.random((h // k + 2, max(1, round(w / k)) + (0 if wrap else 2)))
    if wrap:
        a = np.concatenate([a, a[:, :1]], 1); x = np.arange(w) / w * (a.shape[1] - 1)
        y = np.arange(h) / k; xi, yi = x.astype(int), y.astype(int); fx, fy = x - xi, (y - yi)[:, None]
        g = lambda j, i: a[j][:, i]
        return (g(yi, xi) * (1 - fx) + g(yi, xi + 1) * fx) * (1 - fy) + (g(yi + 1, xi) * (1 - fx) + g(yi + 1, xi + 1) * fx) * fy - .5
    return zoom(a, k, order=1)[:h, :w] - .5


def cells(raw, n, w, h):
    g = lambda k: np.asarray(Image.open(raw / f"{n}_{k}.png").convert("RGBA")).reshape(h, S, w, S, 4).swapaxes(1, 2).reshape(h, w, S * S, 4).astype(int)
    i, l = g("id"), g("lit"); code = np.where(i[..., 3] > 128, i[..., 0] * 256 + i[..., 1], 0)
    srt = np.sort(code, -1); best = np.zeros((h, w), int); cnt = np.zeros((h, w), int)
    for q in range(S * S):
        c = (code == code[..., q:q + 1]).sum(-1); best = np.where(c > cnt, code[..., q], best); cnt = np.maximum(c, cnt)
    m = code == best[..., None]
    return best // 256, best % 256, (l[..., 0] * m).sum(-1) / m.sum(-1) / 255


# ---------- nadruk ----------
HORNS = ["#.........#", "##.......##", "##.......##", ".##.###.##.", "..#######..", "..#.###.#..", "..#######..", "...#####...", "...#.#.#...", "....###...."]
def blit(p, art, cx, cy, v):
    h, w = len(art), len(art[0])
    for y, r in enumerate(art):
        for x, c in enumerate(r):
            if c == "#": p[cy - h // 2 + y, cx - w // 2 + x] = v
def rect(p, x0, y0, x1, y1, v, cut=0):
    p[y0, x0 + cut:x1 - cut + 1] = v; p[y1, x0 + cut:x1 - cut + 1] = v; p[y0 + cut:y1 - cut + 1, x0] = v; p[y0 + cut:y1 - cut + 1, x1] = v
    for i in range(cut):
        for a, b in ((x0 + i, y0 + cut - i), (x1 - i, y0 + cut - i), (x0 + i, y1 - cut + i), (x1 - i, y1 - cut + i)): p[b, a] = v

BIG = dict(title=(75, 42, 375, 84), sub=(105, 91, 345, 106), boxes=[(x, 112, x + 24, 136) for x in range(105, 346, 43)])
def print_big():
    """0 = nic, 1 = tusz ciemny, 2 = tusz blady, 3 = czerwień, 4 = jaśniejsze pole."""
    p = np.zeros((180, 450), int)
    rect(p, 36, 32, 413, 146, 2, 4); rect(p, 39, 35, 410, 143, 1, 4)
    for x, y in ((45, 41), (404, 41), (45, 137), (404, 137)): p[y - 2:y + 3, x] = 3; p[y, x - 2:x + 3] = 3
    x0, y0, x1, y1 = BIG["title"]; p[y0:y1, x0:x1] = 4; rect(p, x0 - 2, y0 - 2, x1 + 1, y1 + 1, 1, 3); rect(p, x0 - 4, y0 - 4, x1 + 3, y1 + 3, 2, 3)
    for cx in (55, 394): blit(p, HORNS, cx, 63, 1); p[73, cx - 5:cx + 6] = 3; p[52, cx - 5:cx + 6] = 3
    x0, y0, x1, y1 = BIG["sub"]; p[y1, x0:x1:2] = 1; p[y0 - 2, x0:x1:2] = 2
    for d in (0, 1): p[98, [x0 - 8 - d, x1 + 7 + d]] = 3; p[[97, 99], x0 - 8] = 3; p[[97, 99], x1 + 7] = 3
    for i, (a, b, c, e) in enumerate(BIG["boxes"]):
        p[b:e, a:c] = 4; rect(p, a - 1, b - 1, c, e, 1, 2)
        if i: p[(b + e) // 2, a - 16:a - 3:2] = 1
    return p
def print_small(w):
    """Nadruk okresowy co PITCH; u=0 to lewa granica pola."""
    p = np.zeros((48, w), int)
    for u in range(w):
        k = u % PITCH
        if k % 4 == 2: p[[10, 37], u] = 5                       # perforacja transportowa
        if k == 0: p[13:35:2, u] = 1; p[[13, 34], u] = 1
        if k in (1, PITCH - 1): p[[13, 34], u] = 1
        if 5 <= k <= PITCH - 5 and k not in range(10, PITCH - 9): p[[13, 34], u] = 2
        if k in (5, PITCH - 5): p[13:17, u] = 2; p[31:35, u] = 2
    return p


def pack(raw, n, f):
    w, h = f["size"]; mat, part, lum = cells(raw, n, w, h); im = np.zeros((h, w, 4))
    small, off = f["s"] >= .9, f.get("off", 0); big_can = h > 48
    sheet, on = mat == 1, mat > 0
    bay = np.tile(np.array([[0, 2], [3, 1]]) / 4 - .375, (h // 2, w // 2))
    # papier w układzie taśmy
    if small:
        dy = (h - 48) // 2; U = (np.arange(w) - w // 2 + 190 - X0 + off) % PITCH
        gt = (grain(PITCH, 48, 4, 3, True) * .7 + grain(PITCH, 48, 9, 9, True) * .8)
        G = np.zeros((h, w)); G[dy:dy + 48] = gt[:, U]; P = np.zeros((h, w), int); P[dy:dy + 48] = print_small(PITCH)[:, U]
        e = (np.random.default_rng(2).random((2, PITCH)) < .22).astype(int)[:, U]; age = 0
    else:
        G = grain(w, h, 4, 3) * .5 + grain(w, h, 9, 12) * .9; P = print_big()
        r = np.random.default_rng(6); e = np.clip(np.round([np.interp(np.arange(w), np.arange(0, w + 9, 7), r.random(len(range(0, w + 9, 7)))) * 5 - 1 + r.random(w) for _ in "ab"]), 0, 5).astype(int)
        if f["s"] > 0: P[:] = 0
    ys = np.where(sheet.any(1))[0]
    if len(ys):
        t, b = ys[0], ys[-1]; Y = np.arange(h)[:, None]
        torn = sheet & ((Y < t + e[0]) | (Y > b - e[1])); sheet &= ~torn; on &= ~torn
        dist = np.minimum(Y - t - e[0], b - e[1] - Y)
        tone = .60 + G * (.52 if not small else .42) + bay * .06
        if not small:
            tone -= np.clip((13 - dist) / 13, 0, 1) * .38
            u = np.arange(w)
            for c in (150, 300): tone = tone - .13 * (u == c) + .10 * (u == c + 1)      # zagięcia
        tone = tone - (dist <= 0) * .3
        obj = on & ~sheet; sh = np.zeros_like(on)
        for k in range(1, 6 if not small else 5): sh[2:, k:] |= obj[:-2, :-k]
        near = np.zeros_like(on); near[:, 5:] |= obj[:, :-5]; near[:, :-3] |= obj[:, 3:]
        tone = tone - sh * .28 - near * .1
        ramp = np.array([C(s) for s in PAPER.split()]); k = np.clip((tone * len(ramp)).astype(int), 0, len(ramp) - 1)
        im[sheet, :3] = ramp[k][sheet]
        wear = grain(w, h, 21, 2) if not small else np.zeros((h, w))
        for v, col, a in ((1, "scab-deep", .85), (2, "flesh-dark+scab-dark", .7), (3, "scab", .9), (5, "void-deep", 1.)):
            m = sheet & (P == v); aa = np.where(wear[m] > .34, a * .35, a)[:, None]; im[m, :3] = im[m, :3] * (1 - aa) + C(col) * aa
        m = sheet & (P == 4); im[m, :3] = im[m, :3] * .55 + C("bone-shade+bone-shade+gold") * .45
    g2 = grain(w, h, 13, 2) * .22
    for i, name in enumerate(MATS[1:], 2):
        m = mat == i; ramp = np.array([C(s) for s in RAMP[name].split()])
        gg = g2 * 0 if h == 48 or small else g2                 # drobne części bez szumu: nic nie migocze przy ruchu
        t = np.clip(lum, 0, 1) ** .9 + gg + bay * .05; k = np.clip((t * len(ramp)).astype(int), 0, len(ramp) - 1); im[m, :3] = ramp[k][m]
    key = np.where(on, mat * 256 + part, 0); ln = np.zeros_like(on)
    up = np.roll(key, 1, 0); lf = np.roll(key, 1, 1)
    ln = on & ~sheet & (((up != key) & (up > 0) & (up // 256 != 1)) | ((lf != key) & (lf > 0) & (lf // 256 != 1)))
    im[ln, :3] = im[ln, :3] * .35 + C("void-deep") * .65
    im[on, 3] = 255
    if f["wax"] == 1:                                            # godło w laku
        a = np.zeros((h, w), int); blit(a, HORNS, w // 2, h // 2 + 67, 1); m = a == 1; s2 = np.roll(np.roll(m, -1, 0), -1, 1) & ~m
        im[m, :3] = C("scab-deep"); im[s2 & (mat == 6), :3] = C("alarm")
    pad = np.pad(on, 1); ring = binary_dilation(pad)[1:-1, 1:-1] & ~on; im[ring] = (*C("void-deep"), 255)
    return Image.fromarray(np.clip(im, 0, 255).round().astype(np.uint8))


# ---------- stemple fal: 24×24 komórki, lewa połowa + odbicie ----------
W = {
 "normal": ["............"] * 4 + ["...........#", "..........##", ".........##.", "........##..", ".......##..#", "......##..##", ".....##..###", "....##..####"],
 "miniboss": """............
............
..#.........
.##.........
.##.........
.###........
..###..#####
..##########
...#########
...#########
...##...####
...##....###
...##....###
...####.####
....#######.
.....######.
......######
......#.#.##
......#.#.##
.......#####
............
............
............
............""".split(),
 "boss": """........#..#
........##.#
#.......####
#.......####
##..........
##...#######
###.########
.###########
..##########
...#########
...##..#####
...##....###
...###...###
...#####.###
....######..
.....#####..
......######
......#.#.##
....#.#.#.##
....##.#####
.....##.....
......######
........####
............""".split(),
}
W["normal"] = W["normal"] + W["normal"][4:][::-1] + ["............"] * 4
def stamp(kind, state):
    a = np.array([[c == "#" for c in r + r[::-1]] for r in W[kind]]); im = np.zeros((24, 24, 4)); r = np.random.default_rng({"normal": 3, "miniboss": 5, "boss": 8}[kind])
    n = zoom(r.random((13, 13)), 2, order=1)[:24, :24]
    if state == "next": im[a] = (*C("scab-deep"), 255); im[a & (n > .84)] = (*C("scab-dark"), 255)
    elif state == "now":
        im[a] = (*C("blood"), 255); im[a & (n > .7)] = (*C("scab"), 255); im[a & ~np.roll(a, 1, 0)] = (*C("alarm"), 255)
        for y in (0, 23):
            for x in (0, 23):                                  # narożniki kadru: „tu jesteś”, nie tylko kolorem
                for i in range(5): im[y, abs(x - i)] = im[abs(y - i), x] = (*C("blood"), 255)
    else:
        im[a] = (*C("flesh-dark+scab-dark"), 255); im[a & (n > .78)] = 0    # wytarty tusz + skreślenie
        for i in range(20):
            x, y = 2 + i, 20 - round(i * .8); im[y:y + 2, x] = (*C("scab"), 255)
    return Image.fromarray(im.astype(np.uint8))

x2 = lambda i: i.resize((i.width * 2, i.height * 2), Image.NEAREST)
if __name__ == "__main__":
    raw = Path(sys.argv[1]); F = json.loads((HERE / "frames.json").read_text()); I = {n: pack(raw, n, f) for n, f in F.items()}
    sv = lambda i, n: x2(i).save(OUT / f"banner_scroll{n}.png", optimize=True)
    sv(I["m0"], "_big"); sv(I["s0"], "_small")
    m7 = Image.new("RGBA", (450, 180)); m7.paste(I["s0"], (35, 66)); I["m7"] = m7
    for n, k, c in (("_morph", "m", 8), ("_shift", "s", 6)):
        w, h = I[k + "0"].size; T = Image.new("RGBA", (w * c, h)); [T.paste(I[f"{k}{i}"], (i * w, 0)) for i in range(c)]; sv(T, n)
    for k in W:
        for s in ("done", "now", "next"): sv(stamp(k, s), f"_wave_{k}_{s}")
