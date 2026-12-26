#!/usr/bin/env python3
"""python3 pack.py <katalog rendera> -> assets/sprites/v3/roj/trans_room_doors_*.png (piksel ×3, taśmy poziome).

Komórka bierze materiał, który zajmuje jej najwięcej; ton = jasność światła głównego na rampie z tokenów.
Zielona mgła z korytarza i lampa (czerwona = zamknięte, zielona = otwarte) to osobne przebiegi światła.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
S, PX = 6, 3
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


STONE = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], mix("wall-seam", "panel", .5), C["panel"], mix("panel", "ash-light", .5),
         C["ash-light"], mix("ash-light", "flesh-dark", .3)]
STEEL = [C["void"], C["void-2"], C["panel"], mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .5), C["flesh-dark"], mix("flesh-dark", "flesh", .6)]
IRON = [C["void-deep"], C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], C["ash-light"]]
CLOTH = [C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .5), C["scab"], mix("scab", "blood", .35)]
DUST = [C["panel"], C["ash-light"], mix("ash-light", "flesh-dark", .55), mix("flesh-dark", "flesh", .3), mix("flesh", "bone-shade", .2)]
RAMP = {"stone": STONE[1:-1], "arch": STONE[2:], "mortar": STONE[:3], "slab": STONE[1:-2], "cap": STONE[2:], "iron": IRON, "steel": STEEL, "chain": STEEL[1:],
        "dark": [C["void-deep"]], "lamp": [C["void"]], "cloth": CLOTH, "dust": DUST}
OPEN, CLOSE = [0, .1, .34, .64, .9, 1], [1, .55, 0, .09, 0, 0]
LAMP = {"open": ["red", "off", "green", "green", "green", "green"], "close": ["green", "green", "off", "red", "red", "red"], None: ["green"]}


def noise(h, w, seed, s):
    if h == 360:                                                  # pas pionowy: okres 60 komórek, żeby dało się go przedłużać
        return np.tile(noise(60, w, seed, s), (6, 1))
    a = nd.gaussian_filter(np.random.default_rng(seed).standard_normal((h, w)), s, mode="wrap")
    return a / a.std()


def load(raw, name, i):
    g = lambda k: np.asarray(Image.open(raw / f"{name}_{i}_{k}.png").convert("RGBA")).astype(float)
    ids, lit = g("id"), [g(k)[..., 0] / 255 for k in ("lit", "green", "red")]
    h, w = ids.shape[0] // S, ids.shape[1] // S
    cell = lambda a: a.reshape(h, S, w, S).swapaxes(1, 2).reshape(h, w, S * S)
    on = cell(ids[..., 3]) > 128
    key = cell(ids[..., 0] * 256 + ids[..., 1]).astype(int)
    key = np.where(on, key, 0)
    srt = np.sort(key, axis=2)                                    # najczęstszy klucz w komórce
    best, bn, run = srt[..., 0].copy(), np.ones((h, w), int), np.ones((h, w), int)
    for k in range(1, S * S):
        run = np.where(srt[..., k] == srt[..., k - 1], run + 1, 1)
        up = run > bn
        best, bn = np.where(up, srt[..., k], best), np.where(up, run, bn)
    m = key == best[..., None]
    val = [np.where(m, cell(a), 0).sum(2) / m.sum(2) for a in lit]
    return best // 256, best % 256, val


def draw(raw, name, i, mats, state=None):
    mid, obj, (lum, grn, red) = load(raw, name, i)
    h, w = mid.shape
    mat = np.array(mats, dtype=object)[mid]
    on = mid > 0
    stony = np.isin(mat, ["stone", "arch", "slab", "cap"])
    big, fine = noise(h, w, 5, 3.), noise(h, w, 6, .7)
    v = lum + stony * (big * .03 + fine * .028)
    v = np.where((mat == "steel") & np.isin(obj, [251, 252, 253]), np.maximum(v, .3 + .1 * (obj == 251)), v)   # krata czytelna w cieniu łuku
    rgb = np.zeros((h, w, 3))
    for k, r in RAMP.items():
        m = mat == k
        rgb[m] = np.array(r)[np.clip(v * len(r) * 1.05, 0, len(r) - 1).astype(int)][m]
    over = lambda m, col, k: rgb * (1 - (k * m)[..., None]) + np.asarray(col) * (k * m)[..., None]
    rust = np.isin(mat, ["iron", "stone", "arch"]) & (nd.gaussian_filter1d(noise(h, w, 9, .8), 3, axis=0, mode="wrap") > .95)
    rgb = over(rust, C["scab-dark"], .28)
    # ciemność w korytarzu: mgła gęstnieje ku posadzce
    if (mat == "dark").any() and state:
        yy = np.mgrid[0:h, 0:w][0]
        ys = np.nonzero(mat == "dark")[0]
        fog = (yy - ys.min()) / max(1, np.ptp(ys)) + noise(h, w, 20, 2.5) * .07
        for th, k in ((.3, .14), (.5, .28), (.68, .42), (.84, .56)):
            rgb = np.where(((mat == "dark") & (fog > th))[..., None], mix("void-deep", "grace-dark", k), rgb)
    lamp = LAMP[state][i]
    gk = np.floor(np.clip(grn * .8, 0, .62) * 9) / 9
    rgb = over(on & ~np.isin(mat, ["dark", "lamp", "cloth"]), C["grace-dark"] * .8, gk)
    hue = {"red": C["blood"], "green": C["grace-dark"], "off": C["void"]}[lamp]
    rk = np.floor(np.clip(red * .85, 0, .6) * 8) / 8 * (lamp != "off")
    rgb = over(on & (mat != "lamp"), hue, rk)
    # kontur między bryłami: ciemniejszy piksel od strony cienia (prawo/dół)
    grp = np.where(obj >= 240, obj, 0) + (mat == "cloth") * 300 + np.isin(mat, ["arch"]) * 400 + (mat == "dark") * 0
    for dx, dy in ((1, 0), (0, 1), (-1, 0), (0, -1)):
        o = np.roll(grp, (dy, dx), (0, 1))
        rgb = np.where((((o >= 240) & (o < 300) & (grp < 240) | (o == 300) & (grp != 300) & (grp < 240)) & on & (mat != "dark") & (np.isin(mat, ["stone", "arch", "cap", "mortar"])))[..., None], rgb * .45 + C["void-deep"] * .55, rgb)
    # szkło lampy
    lm = mat == "lamp"
    if lm.any():
        lab, n = nd.label(lm)
        ink = {"red": (C["blood"], C["alarm"], mix("alarm", "bone", .6)), "green": (C["grace-dark"], C["grace"], mix("grace", "bone", .55)), "off": (C["scab-deep"], C["scab-dark"], C["scab"])}[lamp]
        dist = nd.distance_transform_edt(lm)
        mx = nd.maximum(dist, lab, range(n + 1))
        q = dist / np.maximum(np.asarray(mx)[lab], 1)
        rgb = np.where(lm[..., None], np.where((q > .85)[..., None], ink[2], np.where((q > .4)[..., None], ink[1], ink[0])), rgb)
    al = on.astype(float)
    if not state:                                                 # pasy muru bez dziur
        rgb[~on], al[:] = C["void-deep"], 1
    if state:                                                     # kontur sylwetki 1 komórka
        ol = nd.binary_dilation(on) & ~on
        rgb[ol], al[ol] = C["void-deep"], 1
    if state == "close" and i in (2, 3, 4):                       # kurz spod kraty w chwili uderzenia
        st = (mat == "steel") & (obj == 251)
        base = {"side": (32, 45, 118, 26), "top": (45, 95, 66, 30), "bottom": (62, 78, 26, 14)}[name.split("_")[0]]
        r = np.random.default_rng(3)
        yy, xx = np.mgrid[0:h, 0:w]
        t = i - 2
        for _ in range(16):
            u, a = r.random(), r.uniform(-1, 1)
            cx, cy = base[0] + u * (base[1] - base[0]) + a * (2 + t * 5), base[2] - r.random() * (2 + t * 5) + (u * 9 if base[0] == 32 else 0)
            rad = r.uniform(2.2, 4.6) * (1, 1.05, .6)[t]
            dd = np.hypot(xx - cx, (yy - cy) * 1.2)
            m = dd < rad
            rgb = np.where(m[..., None], np.where((yy - cy + (xx - cx) * .6 < -rad * .3)[..., None], DUST[2], DUST[1]), rgb)
            al = np.where(m, 1, al)
    return np.dstack([rgb, al * 255]).round().clip(0, 255).astype(np.uint8)


def dust(raw, name, i, n):
    mid, obj, (lum, _, _) = load(raw, name, i)
    on = mid > 0
    h, w = on.shape
    t = i / (n - 1)
    hole = noise(h, w, 31, 2.6) + noise(h, w, 32, 1.1) * .3
    # miękka chmura zamiast kul: zlany kształt, światło z góry z rozmytej jasności brył
    cloud = nd.gaussian_filter(on.astype(float), 1.6)
    keep = (cloud > .42 + t * .1) & (hole < 2.3 - t * 1.9)
    keep = nd.binary_opening(keep, np.ones((3, 3)))
    soft = nd.gaussian_filter(np.where(on, lum, 0), 1.8) / np.maximum(nd.gaussian_filter(on.astype(float), 1.8), .05)
    tone = np.clip((soft - .28) * 6 + hole * .12, 0, 2.99).astype(int)
    rgb = np.array([C["panel"], C["ash-light"], mix("ash-light", "flesh-dark", .6)])[tone]
    dep = nd.distance_transform_edt(keep)
    al = np.where(keep, np.where(dep < 2, .4, np.where(dep < 4, .7, .85)), 0) * (1 - t * .35)
    return np.dstack([rgb, al * 255]).round().clip(0, 255).astype(np.uint8)


def save(name, fr):
    for f in fr:
        f[f[..., 3] == 0] = 0
    im = Image.fromarray(np.concatenate(fr, 1))
    im = im.resize((im.width * PX, im.height * PX), Image.NEAREST)
    im.save(OUT / f"trans_room_doors_{name}.png", optimize=True)
    print(name, im.size, len(fr))


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    mats = json.loads((raw / "mats.json").read_text())
    for d in ("side", "top", "bottom"):
        for st in ("open", "close"):
            save(f"{d}_{st}", [draw(raw, f"{d}_{st}", i, mats, st) for i in range(6)])
    v, hh = draw(raw, "wall_v", 0, mats), draw(raw, "wall_h", 0, mats)
    save("wall_v", [v])
    save("wall_h", [hh])
    # odcinek muru bez portalu: okres 4 rzędów (60 komórek), dokleja się nad i pod pasem
    save("wall_v_tile", [v[:60]])
    for d in ("dust_v", "dust_h"):
        save(d, [dust(raw, d, i, 7) for i in range(7)])
