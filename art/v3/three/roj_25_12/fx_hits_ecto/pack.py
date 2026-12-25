#!/usr/bin/env python3
"""Surowe rendery → taśmy. python3 pack.py <surowe> [<katalog podglądu> <kadr gry>]"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
K, PX = 4, 2
TOK = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
       for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
mix = lambda a, b, t: TOK[a] * (1 - t) + TOK[b] * t
ECTO = np.array([mix("grace-dark", "void", .5), mix("grace-dark", "void", .22), TOK["grace-dark"], mix("grace-dark", "grace", .5),
                 TOK["grace"], mix("grace", "bone", .3), mix("grace", "bone", .7)])
MIST = np.array([mix("grace-dark", "panel", .7), mix("grace-dark", "ash-light", .45), mix("grace-dark", "ash-light", .15),
                 mix("grace-dark", "grace", .4), mix("grace", "bone-shade", .22), mix("grace", "bone-shade", .5)])
BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16
COUNT = {"mist": 8, "drip": 12, "separate": 8}


def cells(path):
    a = np.asarray(Image.open(path).convert("RGBA")).astype(float)
    h, w = a.shape[0] // K, a.shape[1] // K
    return a.reshape(h, K, w, K, 4).swapaxes(1, 2).reshape(h, w, K * K, 4)


def near(m):
    p = np.pad(m, 1)
    return p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]


def dist(src):
    ys, xs = np.where(src)
    if not len(ys):
        return np.full(src.shape, 99.)
    Y, X = np.mgrid[:src.shape[0], :src.shape[1]]
    return np.sqrt(((Y[..., None] - ys) ** 2 + (X[..., None] - xs) ** 2).min(-1))


def mist(path, f):
    a = cells(path)
    al = a[..., 3].mean(2)
    t = (a[..., 0] * a[..., 3]).sum(2) / np.maximum(a[..., 3].sum(2), 1) / 255
    lv = np.clip(np.rint((t - .14) / .56 * (len(MIST) - 1)), 0, len(MIST) - 1).astype(int)
    al = np.where(al < 5, 0, al * .84)     # alfa ciągła; ucięty tylko niewidoczny pył < 2%
    al *= np.clip(np.arange(al.shape[0])[::-1] / 6, 0, 1)[:, None]     # miękki dół, bez cięcia kadrem
    return np.dstack([MIST[lv], al])


def goo(path, f, kind):
    a = cells(path)
    h, w = a.shape[:2]
    on = (a[..., 3] > 0).mean(2) >= .45
    eye = (np.rint(a[..., 1] / 20) == 2).mean(2) >= .45
    t = (a[..., 0] * (a[..., 3] > 0)).sum(2) / np.maximum((a[..., 3] > 0).sum(2), 1) / 255
    lv = np.clip((t * len(ECTO)).astype(int), 0, len(ECTO) - 1)
    Y, X = np.mgrid[:h, :w]
    b = BAYER[Y % 4, X % 4]
    c, al = ECTO[lv], np.where(on, 255., 0.)
    fade = 0 if kind == "drip" else [0, 0, 0, 0, 0, .15, .4, .62][f]
    if kind == "drip":
        al[on & (lv < 3)] = 215            # płaska tafla lekko prześwituje, brzeg i bąble pełne
    else:
        ys = np.where(on)[0]
        u = (Y - ys.min()) / max(1, ys.max() - ys.min()) if f < 4 else np.clip((Y - ys.min()) / 26, 0, 1)
        gone = on & ~eye & (b < (u - .55) * 1.6) & (f >= 5)     # tylko koniec ogona strzępi się, reszta blednie alfą
        on = on & ~gone
        al = np.where(on, 255. * (1 - fade * (.6 + .6 * np.clip(u, 0, 1))), 0)
    c[eye & on] = TOK["void"]
    line = near(on) & ~on
    c[line], al[line] = mix("grace-dark", "void-deep", .72), 235 * (1 - fade)
    d = dist(on)
    air = (al == 0) & (d <= 6)
    c[air] = TOK["grace-dark"]
    al[air] = np.select([d <= 2.5, d <= 4.3], [58, 34], 16)[air] * (1 if kind == "drip" or f < 6 else .5)
    return np.dstack([c, al])


def big(a):
    return Image.fromarray(np.clip(np.rint(a), 0, 255).astype(np.uint8).repeat(PX, 0).repeat(PX, 1))


def main():
    raw = Path(sys.argv[1])
    sh = {k: [big(mist(raw / f"{k}_{f}.png", f) if k == "mist" else goo(raw / f"{k}_{f}.png", f, k)) for f in range(n)] for k, n in COUNT.items()}
    for k, v in sh.items():
        im = Image.new("RGBA", (v[0].width * len(v), v[0].height))
        for i, x in enumerate(v):
            im.paste(x, (i * x.width, 0))
        im.save(OUT / f"fx_hits_ecto_{k}.png", optimize=True)
        d = [float(np.abs(np.asarray(v[i], float) - np.asarray(v[(i + 1) % len(v)], float)).mean()) for i in range(len(v))]
        print(k, im.size, "różnica kolejnych klatek:", [round(x, 1) for x in d])
    if len(sys.argv) > 3:
        preview(sh, Path(sys.argv[2]), Image.open(sys.argv[3]).convert("RGBA"))


def preview(sh, d, shot):
    floor = shot.crop((560, 600, 1280, 780))
    mob = [Image.open(OUT / f"mob_{n}_walk.png").convert("RGBA") for n in ("brute", "imp")]
    m = lambda i, f: mob[i].crop((f % 8 * 160, 0, f % 8 * 160 + 160, 160))

    def comp(f):
        g = floor.copy()
        g.alpha_composite(m(0, f // 2), (50, 10)); g.alpha_composite(sh["mist"][f % 8], (10, 58))
        df = f if f < 6 else 6 + (f - 6) % 6
        g.alpha_composite(sh["drip"][df % 12], (265, 15)); g.alpha_composite(m(1, f // 2), (265, -0))
        g.alpha_composite(m(0, 0), (480, 10)); g.alpha_composite(sh["separate"][f % 8], (480, 10))
        return g
    pv = Image.new("RGBA", (1920, 2060), (27, 26, 29, 255))
    for i, x in enumerate(sh["mist"]):
        pv.alpha_composite(x, (i * 240, 0))
    for i, x in enumerate(sh["drip"]):
        pv.alpha_composite(x, (i * 160, 120))
    for i, x in enumerate(sh["separate"]):
        pv.alpha_composite(x, (i * 160, 280))
        g = floor.crop((0, 0, 160, 170)); g.alpha_composite(m(0, 0), (0, 10)); g.alpha_composite(x, (0, 10))
        pv.paste(g, (i * 160, 445))
    pv.alpha_composite(floor.crop((0, 0, 640, 170)), (1280, 280)); pv.alpha_composite(sh["drip"][8], (1300, 285)); pv.alpha_composite(sh["mist"][0], (1480, 325))
    for r, fs in enumerate(((2, 8), (4, 11))):
        for c, f in enumerate(fs):
            pv.paste(comp(f).crop((0, 0, 640, 180)).resize((960, 270), Image.NEAREST), (c * 960, 630 + r * 280))
    strip = Image.new("RGBA", (640, 160), (27, 26, 29, 255))
    for i, f in enumerate((1, 3, 4, 5)):
        strip.alpha_composite(sh["separate"][f], (i * 160, 0))
    pv.paste(strip.resize((1920, 480), Image.NEAREST), (0, 1200))
    strip = Image.new("RGBA", (640, 125), (27, 26, 29, 255))
    strip.alpha_composite(sh["mist"][3], (0, 5)); strip.alpha_composite(sh["drip"][3].crop((0, 40, 160, 160)), (240, 0)) ; strip.alpha_composite(sh["drip"][9].crop((0, 40, 160, 160)), (430, 0))
    pv.paste(strip.resize((1920, 375), Image.NEAREST), (0, 1685))
    pv.convert("RGB").save(d / "podglad.png")
    fr = [comp(f).convert("RGB").resize((1440, 360), Image.NEAREST).quantize(96) for f in range(24)]
    fr[0].save(d / "podglad.gif", save_all=True, append_images=fr[1:], duration=110, loop=0)


main()
