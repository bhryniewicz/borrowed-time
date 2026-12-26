#!/usr/bin/env python3
"""python3 pack.py <katalog renderow> <katalog podgladu> -> assets/sprites/v3/roj/route_nodes_b_*.png + fragment.json

Malarsko, bez kratki: ton z przebiegu swiatla ukladany miekkimi stopniami na rampie tokenow, tusz `void-deep` z roznic
czesci (sylwetka 2 px, rekwizyt 1,5 px, wnetrze 0,8 px), nitka swiatla od lewej-gory; na koncu Lanczos 8x -> 2x.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as ndi

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
RAW, PREV = Path(sys.argv[1]), Path(sys.argv[2])
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
S, K = 8, 4                                                     # render 8x, wynik 2x
TYPES = ["battle", "mini_boss", "shop", "event", "boss"]
STATES = ["done", "current", "next", "locked"]
RAMP = {1: ["void-2", "panel", "ash-light", "ash-light"], 2: ["void-deep", "void", "void-2", "panel"],
        3: ["ash-light", "steel-dark", "steel", "bone"], 4: ["flesh-dark", "flesh", "bone-shade", "bone"],
        5: ["scab-dark", "scab", "blood", "alarm"], 6: ["void-2", "panel", "ash-light", "flesh-dark"],
        7: ["scab-dark", "gold-dark", "gold", "bone"], 8: ["ash-light", "flesh-dark", "flesh", "bone-shade"],
        9: ["blood", "alarm", "alarm", "bone"], 10: ["scab-deep", "scab-dark", "scab-dark", "flesh-dark"],
        11: ["ash-light", "flesh-dark", "flesh", "bone-shade"], 12: ["void-deep"] * 4,
        13: ["scab-deep", "scab-dark", "scab", "scab"], 14: ["void-deep"] * 4, 15: ["scab-deep", "scab-dark", "scab", "blood"]}
ROOM = [1, 2, 12, 13, 10]
RNG = np.random.default_rng(25)


def noise(h, w, sig, wrap=False):
    n = ndi.gaussian_filter(RNG.standard_normal((h, w)), sig, mode="wrap" if wrap else "reflect")
    return n / n.std()


def grow(m, r):
    return ndi.distance_transform_edt(~m) <= r if m.any() else m


def soft(t, n=3, k=.30):
    """Miekkie stopnie: t w 0..n, przejscie szerokosci k zamiast twardego progu."""
    f = np.floor(t)
    x = np.clip((t - f - .5) / k + .5, 0, 1)
    return np.clip(f + x * x * (3 - 2 * x), 0, n)


def load(name):
    i = np.asarray(Image.open(RAW / f"{name}_id.png").convert("RGBA")).astype(int)
    lit = np.asarray(Image.open(RAW / f"{name}_lit.png").convert("L")).astype(float) / 255
    a = i[..., 3] > 0
    return np.where(a, i[..., 0], 0), np.where(a, i[..., 1], 0), lit


def edges(mat, part):
    """(sylwetka, brzeg rekwizytu, linie wnetrza) – maski w skali 8x."""
    a = part > 0
    ch = np.zeros_like(a)
    ch[:, 1:] |= part[:, 1:] != part[:, :-1]
    ch[1:] |= part[1:] != part[:-1]
    room = np.isin(mat, ROOM) & a
    pr = a & ~room
    hull = grow(a, 2.0 * S) & ~a
    prop = grow(pr, 1.5 * S) & ~pr & a
    return hull, prop, grow(ch & a, .4 * S), pr


def shade(mat, part, lit, gain=1.0, rim=1.0):
    a = part > 0
    n = noise(*mat.shape, 9) * .13 + noise(*mat.shape, 2.5) * .06
    l = ndi.gaussian_filter(np.where(a, lit, 0), 2.5) / np.maximum(ndi.gaussian_filter(a.astype(float), 2.5), 1e-3)
    t = soft(np.clip(l * gain * 3.35 - .15 + n, 0, 2.999))
    rgb = np.zeros(mat.shape + (3,))
    for m, names in RAMP.items():
        k = mat == m
        if k.any():
            r = np.array([C[x] for x in names])
            i = np.minimum(t[k].astype(int), 2)
            f = (t[k] - i)[:, None]
            rgb[k] = r[i] * (1 - f) + r[i + 1] * f
    d = int(1.3 * S)                                            # nitka swiatla tuz pod linia tuszu
    sh = np.zeros_like(part)
    sh[d:, d:] = part[:-d, :-d]
    up = (sh != part) & a & ~np.isin(mat, [2, 12, 14, 13]) & (lit > .5)
    top = np.zeros(mat.shape + (3,))
    for m, names in RAMP.items():
        top[mat == m] = C["flesh"] if m in (1, 6) else C[names[3]]
    k = (ndi.gaussian_filter(up.astype(float), 1.5) * .75 * rim)[..., None]
    return rgb * (1 - k) + top * k


def comp(dst, rgb, al):
    """dst (rgb, a) nieprzemnozone; naklada warstwe."""
    d, da = dst
    al = np.broadcast_to(al, da.shape)
    na = al + da * (1 - al)
    out = (np.broadcast_to(rgb, d.shape) * al[..., None] + d * (da * (1 - al))[..., None]) / np.maximum(na, 1e-6)[..., None]
    return out, na


def finish(im):
    rgb, a = im
    p = np.dstack([rgb * a[..., None], a * 255])
    h, w = a.shape
    ch = [np.asarray(Image.fromarray(p[..., i].astype(np.float32), "F").resize((w // K, h // K), Image.LANCZOS)) for i in range(4)]
    al = np.clip(ch[3], 0, 255)
    o = np.dstack([np.clip(c / np.maximum(al / 255, 1e-3), 0, 255) for c in ch[:3]] + [al])
    o[al < 1.5] = 0
    return Image.fromarray(o.round().astype(np.uint8), "RGBA")


def blank(sh):
    return np.zeros(sh + (3,)), np.zeros(sh)


def drop(im, m, dx, dy, sig, k):
    s = ndi.shift(m.astype(float), (dy * S, dx * S), order=0)
    return comp(im, C["void-deep"], ndi.gaussian_filter(s, sig * S) * k)


def solid(name, gain=1.0, shadow=True):
    mat, part, lit = load(name)
    hull, prop, inner, pr = edges(mat, part)
    im = blank(part.shape)
    if shadow:
        im = drop(im, (part > 0) | hull, 1.5, 2.5, 1.4, .6)
    im = comp(im, C["void-deep"], hull * 1.0)
    im = comp(im, shade(mat, part, lit, gain), (part > 0) * 1.0)
    im = comp(im, C["void-deep"], ndi.gaussian_filter((inner & (part > 0)).astype(float), 1.2) * .92)
    return comp(im, C["void-deep"], ndi.gaussian_filter(prop.astype(float), 1.2)), (mat, part, lit, hull, prop, inner, pr)


def sketch(name):
    """Sala zamknieta: jeszcze nie zbudowana, sam rysunek tuszem na planie."""
    mat, part, lit = load(name)
    _, _, _, pr = edges(mat, part)
    a = part > 0
    h, w = part.shape
    ink = C["void-deep"]
    im = comp(blank(part.shape), C["bone-shade"], pr * .5)          # rekwizyt jasniejszy od papieru
    im = comp(im, C["panel"], (np.isin(mat, [1]) & a) * .42)
    y, x = np.mgrid[0:h, 0:w]
    hatch = ((x + y) % (3.2 * S) < .9 * S) & a
    im = comp(im, ink, ndi.gaussian_filter((hatch & pr & (lit < .5)).astype(float), 1.5) * .6)
    im = comp(im, ink, ndi.gaussian_filter((hatch & np.isin(mat, [2, 10, 13])).astype(float), 1.5) * .16)
    im = comp(im, ink, np.isin(mat, [14, 9]) * .85)
    ch = np.zeros_like(a)
    ch[:, 1:] |= part[:, 1:] != part[:, :-1]
    ch[1:] |= part[1:] != part[:-1]
    o = pr ^ ndi.binary_erosion(pr)
    s = a ^ ndi.binary_erosion(a)
    line = ndi.gaussian_filter((grow(ch, .32 * S) | grow(o, .75 * S) | grow(s, .55 * S)).astype(float), 1.5)
    return comp(im, ink, line * .9)


def grey(im, k, dark, tint="flesh-dark"):
    rgb, a = im
    l = (rgb @ [.3, .59, .11])[..., None]
    g = l * (C[tint] / C[tint].mean())
    return (rgb * (1 - k) + g * k) * dark, a


def glow(im, part, hull):
    m = (part > 0) | hull
    out = blank(part.shape)
    h = ndi.gaussian_filter(m.astype(float), 2.2 * S)
    out = comp(out, C["alarm"], np.clip(h * 1.5, 0, .95))
    out = comp(out, C["bone"], ndi.gaussian_filter(grow(m, 1.15 * S).astype(float), 1.5))
    return comp(out, im[0], im[1])


def warm(im, inf):
    """Zapalone swiatlo w biezacej sali: czerwony poblask na posadzce wokol rekwizytu."""
    mat, part = inf[0], inf[1]
    h, w = part.shape
    y, x = np.mgrid[0:h, 0:w]
    r = np.exp(-(((x - w / 2) / (24 * S)) ** 2 + ((y - 46 * S) / (15 * S)) ** 2))
    k = r * (np.isin(mat, [2, 10, 13]) & (part > 0)) * (~inf[4]) * (~inf[5])
    rgb = im[0] + (C["blood"] * .95) * (k * .8)[..., None]
    return np.clip(rgb, 0, 255), im[1]


def pad(im, h, w, y, x):
    r, a = blank((h, w))
    ih, iw = im[1].shape
    y0, x0 = max(0, y), max(0, x)
    y1, x1 = min(h, y + ih), min(w, x + iw)
    r[y0:y1, x0:x1] = im[0][y0 - y:y1 - y, x0 - x:x1 - x]
    a[y0:y1, x0:x1] = im[1][y0 - y:y1 - y, x0 - x:x1 - x]
    return r, a


# ---- papier: pas 128 x 104 px gry (okresowy w poziomie) ----
def paper(w, h=104, top=11, bot=93):
    W, H = w * S // 2, h * S // 2                               # papier liczony w 4x
    s = S // 2
    y, x = np.mgrid[0:H, 0:W]
    def rag(seed):
        r = np.random.default_rng(seed)
        n = sum(ndi.gaussian_filter1d(r.standard_normal(W), g * s, mode="wrap") * q * np.sqrt(g * s) for g, q in ((5, 1.4), (1.2, .7)))
        return n * 1.1
    a = (y > top * s + rag(3) * s) & (y < bot * s + rag(4) * s)
    m = noise(H, W, 13 * s, True) * .07 + noise(H, W, 3 * s, True) * .06 + noise(H, W, .7, True) * .035
    dist = ndi.distance_transform_edt(np.hstack([a] * 3))[:, W:2 * W] / s
    t = np.clip(.40 + m - .55 * np.exp(-dist / 4.5) + .12 * (1 - y / H), 0, 1)[..., None]
    rgb = np.where(t < .5, C["scab-deep"] * (1 - 2 * t) + C["flesh-dark"] * 2 * t, C["flesh-dark"] * (2 - 2 * t) + C["flesh"] * (2 * t - 1))
    ink = np.zeros((H, W))
    g = 16 * s
    ink = np.maximum(ink, ((x % g < .6 * s) | ((y - 52 * s) % g < .6 * s)) * .13)
    for yy in (top + 6, bot - 6):
        ink = np.maximum(ink, (abs(y - yy * s) < .55 * s) * .62)
    for yy in (top + 8.6, bot - 8.6):
        ink = np.maximum(ink, (abs(y - yy * s) < .3 * s) * .42)
    ink = np.maximum(ink, ((x % (8 * s) < .6 * s) & ((abs(y - (top + 7.3) * s) < 1.3 * s) | (abs(y - (bot - 7.3) * s) < 1.3 * s))) * .5)
    ink = (ndi.gaussian_filter(ink, .8, mode=("nearest", "wrap")) * a)[..., None]
    rgb = rgb * (1 - ink) + C["scab-deep"] * ink
    wide = lambda f: f(np.hstack([a] * 3))[:, W:2 * W]
    im = blank((H, W))
    sh = wide(lambda q: ndi.gaussian_filter(ndi.shift(q.astype(float), (2.5 * s, 0), order=0), 1.8 * s))
    im = comp(im, C["void-deep"], sh * .75)
    im = comp(im, C["void-deep"], wide(lambda q: grow(q, 1.7 * s)) * 1.0)
    rim = a & ~np.roll(a, int(1 * s), 0)
    rgb = np.where(rim[..., None], C["flesh"], rgb)
    im = comp(im, rgb, a * 1.0)
    return im


def small(im):
    global K
    k, K = K, K // 2
    o = finish(im)
    K = k
    return o


def save(img, name):
    if not name.startswith(("link", "strip")):                  # poswiata i cien gasna do zera na brzegu plotna
        q = np.asarray(img).astype(float)
        y, x = np.mgrid[0:img.height, 0:img.width]
        q[..., 3] *= np.clip(np.minimum.reduce([x, y, img.width - 1 - x, img.height - 1 - y]) / 4, 0, 1)
        img = Image.fromarray(q.round().astype(np.uint8), "RGBA")
    img.save(OUT / f"route_nodes_b_{name}.png")
    return img


R = {}
_y, _x = np.nonzero(load("here")[1])
PIN = (int(_x[_y == _y.max()].mean() / K), int(_y.max() / K))   # czubek igly w PNG szpilki
seal, _ = solid("seal", .72)
seal = pad(seal, 72 * S, 72 * S, 36 * S, 41 * S)
for t in TYPES:
    base, inf = solid(t)
    R[t, "next"] = save(finish(base), f"{t}_next")
    R[t, "current"] = save(finish(glow(warm(solid(t, 1.12, False)[0], inf), inf[1], inf[3])), f"{t}_current")
    R[t, "done"] = save(finish(comp(grey(base, .85, .72), seal[0], seal[1])), f"{t}_done")
    R[t, "locked"] = save(finish(sketch(t)), f"{t}_locked")

tile = slice(20 * S, 52 * S)                                    # 32 px gry = 4 kafle po 8, okresowe
full = solid("link", 1.0)[0]
R["link"] = save(finish((full[0][:, tile], full[1][:, tile])), "link")
dash = blank(full[1].shape)
yy, xx = np.mgrid[0:72 * S, 0:72 * S]
d = (abs(yy - 36 * S) < 1.3 * S) & ((xx - 20 * S) % (8 * S) > 1.6 * S) & ((xx - 20 * S) % (8 * S) < 6.4 * S)
dash = comp(full, C["alarm"], ndi.gaussian_filter(d.astype(float), 1.5))
R["link_done"] = save(finish((dash[0][:, tile], dash[1][:, tile])), "link_done")
sk = sketch("link")
R["link_locked"] = save(finish((sk[0][:, tile], sk[1][:, tile])), "link_locked")
R["here"] = save(finish(solid("here", 1.1)[0]), "here")

strip = paper(128)
R["strip"] = save(small(strip), "strip")
cap = solid("cap", .8)[0]
cs = blank(cap[1].shape)                                        # zwoj lezy na pasie: cien po obu stronach
cs = comp(cs, C["void-deep"], ndi.gaussian_filter((cap[1] > .5).astype(float), 2.2 * S) * .7)
cs = comp(cs, cap[0], cap[1])
R["cap_l"] = save(finish(cs), "cap_l")
R["cap_r"] = save(finish(cs), "cap_r")


# ---- podglad ----
def bar(nodes, pitch):
    """nodes: [(typ, stan)]; wynik 2x."""
    n, pw = len(nodes), pitch * 2
    W = 2 * 56 + n * pw
    im = Image.new("RGBA", (W, 208))
    x = 28
    while x < W - 28:
        t = R["strip"].crop((0, 0, min(256, W - 28 - x), 208))
        im.alpha_composite(t, (x, 0))
        x += 256
    im.alpha_composite(R["cap_l"], (0, 0))
    im.alpha_composite(R["cap_r"], (W - 56, 0))
    cy, cx = 112, [56 + pw // 2 + i * pw for i in range(n)]     # os korytarza paska
    for i in range(n - 1):
        k = "link_done" if nodes[i][1] == "done" else ("link" if nodes[i][1] == "current" else "link_locked")
        L = cx[i + 1] - cx[i]
        s = Image.new("RGBA", (L, 144))
        for q in range(0, L, 64):
            s.alpha_composite(R[k].crop((0, 0, min(64, L - q), 144)), (q, 0))
        im.alpha_composite(s, (cx[i], cy - 72))
    for i, nd in enumerate(nodes):
        im.alpha_composite(R[nd], (cx[i] - 72, cy - 82))
    for i, nd in enumerate(nodes):
        if nd[1] == "current":
            im.alpha_composite(R["here"], (cx[i] + 54 - PIN[0], cy - 26 - PIN[1]))
    return im


PREV.mkdir(parents=True, exist_ok=True)
seq = [("battle", "done"), ("battle", "done"), ("mini_boss", "done"), ("battle", "current"), ("shop", "next"), ("mini_boss", "locked"), ("battle", "locked"), ("boss", "locked")]
seq12 = [("battle", "done"), ("battle", "done"), ("event", "done"), ("battle", "done"), ("mini_boss", "current"), ("battle", "next"), ("event", "locked"), ("battle", "locked"), ("battle", "locked"), ("shop", "locked"), ("mini_boss", "locked"), ("boss", "locked")]
b8, b12 = bar(seq, 112), bar(seq12, 85)
half = lambda i: i.resize((i.width // 2, i.height // 2), Image.BILINEAR)
game = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/zawory/gra_caly_ekran.png").convert("RGBA")
game.paste(game.crop((430, 122, 1000, 162)).resize((570, 100)), (430, 26))         # zaslania stary baner w zrzucie
g8, g12 = game.copy(), game.copy()
g8.alpha_composite(half(b8), (700 - b8.width // 4, 4))
g12.alpha_composite(half(b12), (700 - b12.width // 4, 4))
font = ImageFont.truetype(str(next((ROOT / "assets").rglob("*ixelify*.ttf"))), 22)
CW = 1920
sheet = Image.new("RGBA", (CW, 1080 + 190 + 230 + 230 + 5 * 160 + 40), (27, 26, 29, 255))
sheet.paste(g8, (0, 0))
sheet.paste(g12.crop((0, 0, 1920, 150)), (0, 1090))
dr = ImageDraw.Draw(sheet)
y = 1270
bg = Image.new("RGBA", b8.size, (36, 35, 42, 255))
bg.alpha_composite(b8)
sheet.paste(bg.crop((0, 0, bg.width // 2, 208)), (20, y))
sheet.paste(bg.crop((bg.width // 2, 0, bg.width, 208)), (20, y + 220))
y += 450
for r, t in enumerate(TYPES):
    dr.text((20, y + r * 160 + 60), t, font=font, fill=(243, 216, 216))
    for c, s in enumerate(STATES):
        p = R["strip"].crop((0, 36, 200, 180))
        sheet.paste(p, (180 + c * 220, y + r * 160))
        sheet.alpha_composite(R[t, s], (180 + c * 220 + 28, y + r * 160))
        if r == 0:
            dr.text((190 + c * 220, y - 24), s, font=font, fill=(243, 216, 216))
x = 1100
for k in ("link", "link_done", "link_locked", "here", "cap_l", "cap_r", "strip"):
    p = R[k]
    if x + p.width > 1900:
        x, y = 1100, y + 240
    sheet.alpha_composite(p, (x, y))
    dr.text((x, y + p.height + 4), k, font=font, fill=(243, 216, 216))
    x += max(p.width, 120) + 24
sheet.convert("RGB").save(PREV / "podglad.png")

files = {f"route_nodes_b_{t}_{s}": {"size": [144, 144], "anchor": [72, 82]} for t in TYPES for s in STATES}
for k in ("link", "link_done", "link_locked"):
    files[f"route_nodes_b_{k}"] = {"size": list(R[k].size), "anchor": [0, 72], "tile": "x"}
files["route_nodes_b_strip"] = {"size": list(R["strip"].size), "anchor": [0, 112], "tile": "x"}
files["route_nodes_b_cap_l"] = {"size": list(R["cap_l"].size), "anchor": [28, 112]}
files["route_nodes_b_cap_r"] = {"size": list(R["cap_r"].size), "anchor": [28, 112]}
files["route_nodes_b_here"] = {"size": list(R["here"].size), "anchor": list(PIN)}
for k, v in files.items():
    v["file"] = f"assets/sprites/v3/roj/{k}.png"
json.dump({"filter": "linear", "display_scale": .5, "source": "art/v3/three/roj_25_12/route_nodes_b/",
           "layout_game_px": {"bar_height": 104, "axis_y": 56, "end_margin": 28, "pitch_min": 85, "here_tip_from_node": [27, -13],
                              "order": ["strip", "cap", "link", "node", "here"]}, "files": files},
          open(Path(__file__).parent / "fragment.json", "w"), ensure_ascii=False, indent=1)
