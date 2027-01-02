#!/usr/bin/env python3
"""python3 pack.py <raw> [rzecz,rzecz] – rendery ×8 -> malarskie cieniowanie w tonach tokenów, kontur, stany -> PNG ×2 (Lanczos)."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
HERE = Path(__file__).resolve().parent
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#" and len(v) == 7}
S = 8
KINDS = ("battle", "mini_boss", "floor_boss", "boss", "shop", "event", "portal", "event_nimbus", "event_sulphur", "mystery",
         "crystal", "gift_palm", "gift_parcel", "gift_flame", "wager", "good_horseshoe", "good_clover", "good_halo",
         "bad_warning", "bad_skull", "bad_seal", "bad_claw", "bad_gear", "bad_hourglass", "bad_eye",
         "bad_candle", "bad_horseshoe", "bad_raven", "bad_cat", "wager_coin", "regroup")
BOSS_SETS = ("skull", "helm", "beast", "shade")  # zestawy znaków bossów: ten sam motyw na trzech szczeblach
KINDS += tuple(f"{k}_{s}" for s in BOSS_SETS for k in ("mini_boss", "floor_boss", "boss"))
WIDE = tuple(k for k in KINDS if k.startswith(("boss", "floor_boss")))
STATES = ("done", "current", "next", "locked")
mid = lambda a, b, t=.5: C[a] * (1 - t) + C[b] * t
IRON = [C["void"], C["void-2"], C["panel"], mid("panel", "ash-light", .6), C["ash-light"], mid("ash-light", "steel-dark", .55)]
RAIL = [C["void-deep"], C["void"], C["void-2"], C["wall-seam"], mid("wall-seam", "panel")]
RED = [C["scab-dark"], C["scab"], C["blood"], C["blood"], mid("blood", "alarm")]
BONE = [mid("flesh-dark", "panel", .35), C["flesh-dark"], C["flesh"], C["bone-shade"], C["bone-shade"], C["bone"]]
HORN = [C["panel"], mid("ash-light", "flesh-dark", .4), C["flesh-dark"], C["flesh"], mid("flesh", "bone-shade")]
STEEL = [C["ash-light"], C["steel-dark"], mid("steel-dark", "steel"), C["steel"], C["bone"]]
RAMP = {1: IRON, 2: RAIL, 3: [C["void-deep"], C["iron-shadow"], C["void"]], 6: STEEL, 7: BONE, 8: [C["void-deep"], C["iron-shadow"]], 9: [C["alarm"]] * 2,
        10: [mid("scab-dark", "flesh-dark", .4), C["flesh-dark"], mid("flesh-dark", "flesh"), C["flesh"], mid("flesh", "bone-shade")],
        11: [C["gold-dark"], mid("gold-dark", "gold"), C["gold"], C["gold"], mid("gold", "bone", .45)],
        12: [mid("void", "gold-dark", .3), mid("void-2", "gold-dark", .5), mid("scab-dark", "gold-dark", .7), mid("panel", "gold-dark", .85), mid("gold-dark", "gold", .25)],
        14: RED, 15: [C["scab-deep"], C["scab-dark"], C["scab"], mid("scab", "flesh-dark", .4), mid("scab", "flesh", .5)], 16: IRON[1:], 17: HORN,
        18: [C["void"], C["void-2"], C["panel"], C["ash-light"]], 19: [C["flesh"], C["bone-shade"], C["bone"]],
        20: [C["volt-dark"], C["volt-dark"], mid("volt-dark", "volt")], 21: [C["void-2"], C["panel"], C["ash-light"], C["steel-dark"], C["steel"]],
        22: [C["scab-deep"], C["scab-dark"], C["scab"], mid("scab", "blood", .75), mid("blood", "flesh-dark", .45), mid("blood", "flesh", .6)],
        23: [mid("gold", "bone", .7)] * 2}
SEEN = [C["grace-dark"], C["grace"], C["grace"], C["grace"]]  # zieleń gry bez domieszek: znak grace, pole grace-dark
SEEN_PLATE = [mid("void", "grace-dark", .7), C["grace-dark"], C["grace-dark"], C["grace-dark"]]
FAR_SYM = [C["ash-light"], mid("ash-light", "steel-dark", .3), mid("ash-light", "steel-dark", .6)]  # dalszy węzeł: sama sylwetka
ENAMEL = {"battle": [C["void-2"], C["panel"], mid("panel", "ash-light", .5), C["ash-light"]],
          "dark": [C["void"], C["void-2"], mid("panel", "ash-light", .2), mid("ash-light", "flesh-dark", .25)],
          "boss": [C["scab-dark"], mid("scab-dark", "scab", .6), C["scab"], mid("scab", "blood", .35)],
          "shop": [C["void-2"], mid("void-2", "flesh-dark", .15), mid("panel", "flesh-dark", .24), mid("panel", "flesh-dark", .42)],
          "event": [mid("void", "volt-dark", .2), mid("void-2", "volt-dark", .28), mid("panel", "volt-dark", .34), mid("panel", "volt-dark", .5)]}
ENAMEL["mini_boss"] = ENAMEL["floor_boss"] = ENAMEL["battle"]
ENAMEL["portal"] = ENAMEL["mystery"] = ENAMEL["battle"]
ENAMEL["event_nimbus"] = ENAMEL["event"]
ENAMEL["event_sulphur"] = ENAMEL["boss"]
GAP, MY = .82, 47.75  # skala okienka względem listwy i jego środek (te same co w scene.js)
LUM = np.array([.3, .59, .11])
# drugi wygląd „?”: zastępczy fiolet z ametystu Alembiku (crystalAmethyst.png), decyzja autora; do palety po akceptacji
AMETHYST = [np.array([int(v[i:i + 2], 16) for i in (0, 2, 4)], float) for v in ("7a3ca6", "a462d2", "d4a8ee")]
VIOLET = [AMETHYST[0], (AMETHYST[0] + AMETHYST[1]) / 2, AMETHYST[1], AMETHYST[1], (AMETHYST[1] + AMETHYST[2]) / 2]
# znaki eventów (30.12.2026): kryształ w ametyście, papier paczki, płomyk Ektoplazmy, skała geody, jasna dłoń i sznurek
RAMP |= {24: [AMETHYST[0] * .55, AMETHYST[0], AMETHYST[1], (AMETHYST[1] + AMETHYST[2]) / 2, AMETHYST[2]],
         25: [mid("scab-dark", "gold-dark", .45), mid("gold-dark", "flesh-dark", .3), mid("gold-dark", "flesh", .5), mid("gold", "flesh", .55)],
         26: [C["grace-dark"], mid("grace-dark", "grace", .6), C["grace"], C["grace"], mid("grace", "bone", .35)],
         27: IRON[1:], 28: [C["flesh-dark"], C["flesh"], mid("flesh", "bone-shade", .6), C["bone-shade"], mid("bone-shade", "bone", .4)],
         29: [C["flesh-dark"], C["flesh"], C["bone-shade"], C["bone-shade"]],
         # czarny kot (decyzja autora 31.12.2026): sierść prawie czarna, wnętrze uszu i nos o ton jaśniejsze
         30: [C["void-deep"], C["void-deep"], C["iron-shadow"], mid("iron-shadow", "void", .6)], 31: [C["void-2"], C["panel"], mid("panel", "ash-light", .5)],
         # portal „Co dalej?” (02.01.2027): głąb, ramiona wiru, jasne serce – błękit środkowego portalu z tokenów volt
         32: [mid("void-deep", "volt-dark", .55), mid("void-deep", "volt-dark", .85), C["volt-dark"]],
         33: [mid("volt-dark", "volt", .7), C["volt"], C["volt"], mid("volt", "bone", .35)], 34: [mid("volt", "bone", .6), C["bone"]]}
ENAMEL["crystal"] = [C["void"] * .7 + AMETHYST[0] * .1, C["void-2"] * .7 + AMETHYST[0] * .2, C["panel"] * .55 + AMETHYST[0] * .35,
                     C["panel"] * .45 + AMETHYST[0] * .55]
ENAMEL["gift_palm"] = ENAMEL["gift_parcel"] = ENAMEL["gift_flame"] = ENAMEL["battle"]
ENAMEL["good_horseshoe"] = ENAMEL["good_clover"] = ENAMEL["good_halo"] = ENAMEL["battle"]
ENAMEL["bad_warning"] = ENAMEL["bad_skull"] = ENAMEL["bad_seal"] = ENAMEL["dark"]
ENAMEL["bad_claw"] = ENAMEL["bad_gear"] = ENAMEL["bad_hourglass"] = ENAMEL["bad_eye"] = ENAMEL["dark"]
for _k in ("bad_candle", "bad_horseshoe", "bad_raven", "bad_cat"):  # to samo neutralne pole co miecze, „?” i podkowa
    ENAMEL[_k] = ENAMEL["battle"]
for _s in BOSS_SETS:  # szczeble: pole neutralne, ciemna czerwień, pełna czerwień
    ENAMEL[f"mini_boss_{_s}"] = ENAMEL["battle"]
    ENAMEL[f"floor_boss_{_s}"] = [C["void"], mid("void-2", "scab-deep"), mid("scab-deep", "scab-dark", .6), C["scab-dark"]]
    ENAMEL[f"boss_{_s}"] = ENAMEL["boss"]
ENAMEL["regroup"] = ENAMEL["wager"] = ENAMEL["wager_coin"] = ENAMEL["battle"]
VIOLET_STATES = ("current", "next")  # done jest zielony, locked szary – wspólne ze złotym


def noise(h, w, cell, seed):
    r = np.random.default_rng(seed).random((h // cell + 4, w // cell + 4))
    return nd.zoom(r, cell, order=3)[:h, :w]


def tone(ramp, t):
    """Miękko schodkowane tony: płaska plama i krótkie przejście, jak malowane pędzlem."""
    r = np.array(ramp)
    x = np.clip(t, 0, .9999) * (len(r) - 1)
    i = x.astype(int)
    f = np.clip((x - i - .3) / .4, 0, 1)
    f = f * f * (3 - 2 * f)
    return r[i] * (1 - f[..., None]) + r[i + 1] * f[..., None]


def blend(rgb, col, a):
    return rgb * (1 - a[..., None]) + np.asarray(col) * a[..., None]


def disk(px):
    n = int(px * S + .5)
    y, x = np.mgrid[-n:n + 1, -n:n + 1]
    return x * x + y * y <= n * n + 1


def build(raw, name):
    im = {k: np.asarray(Image.open(raw / f"{name}_{k}.png").convert("RGBA")).astype(float) for k in ("id", "lit")}
    mat, part, sym = (im["id"][..., i].round().astype(int) for i in (0, 1, 2))
    on = im["id"][..., 3] > 0
    mat[~on] = part[~on] = 0
    lit = nd.gaussian_filter(im["lit"][..., 0] / 255, 2.0)
    h, w = on.shape
    big, small = noise(h, w, 40, 5) - .5, noise(h, w, 10, 9) - .5
    edge = np.minimum(np.arange(w), np.arange(w)[::-1])                  # przy bocznych brzegach bez faktury: kafle się schodzą
    fade = np.clip((edge - 1.5 * S) / (2 * S), 0, 1) if name != "here" else 1.0
    return dict(mat=mat, part=part, sym=(sym > 100) & on, on=on, lit=lit, big=big * fade, small=small * fade, h=h, w=w, name=name)


def lines(d):
    """Kontur między częściami (cienki), dookoła symbolu i bryły (gruby)."""
    p, on, m = d["part"], d["on"], d["mat"]
    e = np.zeros_like(on)
    e[:, 1:] |= p[:, 1:] != p[:, :-1]
    e[1:] |= p[1:] != p[:-1]
    soft = nd.binary_dilation(np.isin(m, (5, 9, 23)), iterations=2)
    thin = nd.binary_dilation(e & ~soft, structure=disk(.42)) & on
    s = nd.binary_dilation(d["sym"], structure=disk(1.15)) & ~d["sym"]
    ring = nd.binary_dilation(np.pad(on, ((0, 0), (16, 16)), "edge"), structure=disk(1.25))[:, 16:-16] & ~on
    return thin, s, ring


def fur_light(d, rgb, state, plate):
    """Czarna bryła na ciemnym polu: jaśniejsze pole za łbem i chłodne światło na krawędzi, najmocniejsze od góry-lewej."""
    fur, sym = d["mat"] == 30, d["sym"]
    if state == "next":
        rgb = blend(rgb, C["steel-dark"], np.clip(nd.gaussian_filter(sym.astype(float), 3.6 * S) * 1.5, 0, .75) * plate)
    deep = nd.distance_transform_edt(sym) / S
    lee = np.roll(sym, (int(1.6 * S), int(1.2 * S)), (0, 1))              # tu krawędź jest w cieniu
    rim = np.clip((1.9 - deep) / .5, 0, 1) * fur * np.where(lee, .45, 1)
    return blend(rgb, C["steel-dark"], nd.gaussian_filter(rim, 1.5) * fur)


def paint(d, state, mark=None):
    """`mark` – inna rampa zamiast złota."""
    m, on, name = d["mat"], d["on"], d["name"]
    lit, big, small = d["lit"], d["big"], d["small"]
    rgb = np.zeros((d["h"], d["w"], 3))
    y, x = np.mgrid[0:d["h"], 0:d["w"]] / S
    ramp = dict(RAMP)
    ramp[11] = mark or RAMP[11]
    ramp[4] = ENAMEL.get(name, IRON)
    if state == "done":                                                   # zaliczony kot zielenieje jak reszta, nie jako czarna plama
        ramp[30] = RAMP[21]
    ramp[5] = [mid("ash-light", "flesh-dark", .5)] * 2 if name not in WIDE else [C["flesh"]] * 2
    for k, r in ramp.items():
        q = m == k
        if not q.any():
            continue
        g = big * (.3 if k in (1, 2, 4) else .12) + small * (.12 if k in (1, 2) else .05)
        t = lit * (1.0 if k not in (1, 2) else .92) + g
        rgb[q] = tone(r, t[q])
    # kościany blik na krawędziach od światła (jak na płytkach zakładek), poprzerywany
    e = np.zeros_like(on)
    n = int(.75 * S)
    p = d["part"]
    for dx, dy in ((n, 0), (0, n)):
        a = np.roll(p, (dy, dx), (0, 1)) != p
        if dx:
            a[:, :dx] = False
        else:
            a[:dy] = True
        e |= a
    rim = nd.gaussian_filter((e & np.isin(m, (1, 16, 21))).astype(float), 1.5) * np.clip(.35 + big * 2.4, 0, .85) * (lit > .3)
    rgb = blend(rgb, C["flesh-dark"], rim * on)
    thin, ring_s, ring = lines(d)
    plate = (np.isin(m, (4, 5)) | (m == 14)) & ~d["sym"]
    inner = plate | d["sym"]
    if name in KINDS:
        if state == "current":                                            # podświetlone okienko
            halo = nd.gaussian_filter(d["sym"].astype(float), 4.2 * S)
            rgb = np.where(inner[..., None], np.minimum(rgb * 1.22 + 6, 255), rgb)
            rgb = blend(rgb, C["bone-shade"], np.clip(halo * 1.15, 0, .62) * plate)
        elif state == "next":
            rgb = np.where(inner[..., None], rgb * .94, rgb)
        elif state == "done":                                             # zielone pole i ten sam znak w zieleni
            t = np.clip(lit * .85 + small * .1, 0, 1)
            dark = np.isin(m, (8, 18, 23, 31, 32) + ((9,) if name.endswith("_shade") else ())) & d["sym"]
            rgb[plate] = tone(SEEN_PLATE, np.clip(lit * .8 + big * .4, 0, 1)[plate])
            rgb[d["sym"]] = tone(SEEN, np.clip(t * .55 + (rgb @ LUM) / 255 * .55, 0, 1)[d["sym"]])
            rgb[dark] = C["void"]
        elif state == "locked":                                           # sama sylwetka z jaśniejszą krawędzią
            rgb[plate] = tone([C["void-deep"], C["iron-shadow"], C["void"]], np.clip(lit * .8 + big * .3, 0, 1)[plate])
            rgb[d["sym"]] = tone(FAR_SYM, np.clip(lit * .8, 0, 1)[d["sym"]])
            rgb[np.isin(m, (8, 9, 23, 31, 32)) & d["sym"]] = C["void-deep"]
            deep = nd.distance_transform_edt(d["sym"]) / S
            shift = np.roll(d["sym"], (int(1.5 * S), int(1.1 * S)), (0, 1))
            lip = np.clip((1.7 - deep) / .6, 0, 1) * d["sym"] * np.where(shift, .3, 1)
            rgb = blend(rgb, mid("steel", "bone", .2), lip)
            if name == "bad_cat":                                         # ślepia kota: przygaszone złoto
                rgb[m == 11] = mid("void", "gold-dark", .75)
        if state in ("current", "next") and (m == 30).any():
            rgb = fur_light(d, rgb, state, plate)
    rgb = blend(rgb, C["void-deep"], nd.gaussian_filter(thin.astype(float), 1.5) * .92)
    rgb[ring_s] = C["void-deep"]
    if name in KINDS and state == "current":                              # jasna otoczka okienka
        fr = (m == 1) & ~nd.binary_dilation(d["sym"], structure=disk(1.4)) & (y > MY - 28.5 * GAP) & (y < MY + 28.5 * GAP)
        ins = nd.binary_dilation(plate, structure=disk(1.4)) & fr & ~d["sym"]
        rgb = blend(rgb, C["bone"], nd.gaussian_filter(ins.astype(float), 2.5) * .8)
        win, rest = window(d), ~nd.binary_dilation(d["sym"], structure=disk(1.4))
        near = np.clip(1 - nd.distance_transform_edt(~win) / (2.6 * S), 0, 1) ** 1.3 * ~win * (y > 20) * (y < 75.5)
        rgb = blend(rgb, C["bone-shade"], near * .6 * on * rest)              # poświata na listwie wokół okienka
        rgb = np.where((win & fr)[..., None], np.minimum(rgb * 1.25 + 8, 255), rgb)
        band = win & ~nd.binary_erosion(win, structure=disk(1.5)) & rest
        rgb = blend(rgb, C["bone"], nd.gaussian_filter(band.astype(float), 2) * .95)
    a = np.where(on, 1.0, 0.0)
    rgb[ring] = C["void-deep"]
    a[ring] = 1
    if name == "here":                                                    # jasny obrys, a wokół niego ciemny
        for px, col in ((2.9, C["void-deep"]), (2.0, C["bone"]), (.45, C["void-deep"])):
            q = nd.binary_dilation(on, structure=disk(px)) & ~on
            rgb[q], a[q] = col, 1
    if name in KINDS + ("link",):                                         # brzegi = profil listwy
        n = int(1.5 * S)
        for sl, col in ((np.s_[:, :n], n), (np.s_[:, -n:], n)):
            prof = rgb[:, col]
            rgb[sl], a[sl] = prof[:, None], a[:, n:n + 1]
            if sl[1].start is not None:                                   # cień ościeżnicy gaśnie przed łącznikiem
                k = int(2.6 * S)
                f = np.linspace(0, 1, k)
                zone = np.s_[:, -n - k:-n]
                free = (m[zone] != 1) | (y[zone] < 20) | (y[zone] > 72)
                rgb[zone] = blend(rgb[zone], prof[:, None], np.where(free, f[None], 0))
    return down(rgb, a)


def over(d):
    """Sam znak bossa (stan next) z konturem – gra kładzie go na świecącej ramce, bo wychodzi poza okienko."""
    im = paint(d, "next")
    k = S // 2
    cut = nd.binary_dilation(d["sym"], structure=disk(1.15)).astype(float).reshape(d["h"] // k, k, d["w"] // k, k).mean((1, 3))
    px = np.asarray(im).copy()
    px[..., 3] = (px[..., 3] * cut).round()
    return Image.fromarray(px)


def window(d):
    """Obrys okienka: ośmiokąt ościeżnicy z scene.js."""
    cx, k = d["w"] / 2, GAP * S
    x0, y0, x1, y1, c = cx * (1 - GAP), MY * S - 27.75 * k, cx * (1 + GAP), MY * S + 27.75 * k, 8 * k
    im = Image.new("1", (d["w"], d["h"]))
    ImageDraw.Draw(im).polygon([(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)], fill=1)
    return np.asarray(im)


def down(rgb, a):
    h, w = a.shape
    pre = np.dstack([rgb * a[..., None], a * 255]).clip(0, 255) / 255
    k = S // 2
    s = pre.reshape(h // k, k, w // k, k, 4).mean((1, 3))
    al = s[..., 3:]
    c = np.where(al > 0, s[..., :3] / np.maximum(al, 1e-6), 0)
    return Image.fromarray((np.dstack([c, al]) * 255).round().astype(np.uint8))


def seam(out):
    """Największa różnica koloru na styku każdej pary sąsiadów."""
    g = lambda n: np.asarray(Image.open(out / f"route_nodes_c_{n}.png").convert("RGBA")).astype(int)
    li, worst = g("link"), {}
    for k in KINDS:
        for s in STATES:
            n = g(f"{k}_{s}")
            worst[f"{k}_{s}"] = max(abs(n[:, 0] - li[:, -1]).max(), abs(n[:, -1] - li[:, 0]).max())
    print("styk, maks. różnica 0-255:", {k: int(v) for k, v in worst.items() if v > 3} or "≤ 3 wszędzie")


def main():
    raw, only = Path(sys.argv[1]), sys.argv[2].split(",") if len(sys.argv) > 2 else None
    made = json.loads((HERE / "fragment.json").read_text())["sprites"] if only else {}  # część: reszta bez zmian

    def save(im, n):
        im.save(OUT / f"route_nodes_c_{n}.png", optimize=True)
        w, h = im.size
        made[n] = {"file": f"assets/sprites/v3/roj/route_nodes_c_{n}.png", "size": [w, h], "game_size": [w // 2, h // 2], "display_scale": 0.5,
                   "filter": "linear", "pivot": [w // 2, 8] if n == "here" else [w // 2, h // 2]}
    for k in [k for k in KINDS if not only or k in only]:
        d = build(raw, k)
        for s in STATES:
            save(paint(d, s), f"{k}_{s}")
        if k in WIDE:
            save(over(d), f"{k}_over")
        for s in VIOLET_STATES if k == "mystery" else ():
            save(paint(d, s, VIOLET), f"mystery_{s}_violet")
    for k in [k for k in ("link", "cap_l", "cap_r", "here") if not only or k in only]:
        save(paint(build(raw, k), "locked"), k)
    seam(OUT)
    doc = {"id": "route_nodes_c", "units": "px pliku (×2); w grze skala SC z route_bar.gd", "sprites": made, "layout": {
        "order": "cap_l, węzeł, link, węzeł, …, cap_r – styk w styk, wszystko do y = 0", "bar_height": 168, "node_width": {"boss": 160, "floor_boss": 160, "inne": 128},
        "link_width": 24, "cap_width": 48,
        "here": "czubek na środku węzła current; w grze większy o HERE_K (route_bar.gd) i zachodzi na dolną ramę okienka",
        "symbol_center_y": 92}}
    (HERE / "fragment.json").write_text(json.dumps(doc, ensure_ascii=False, indent=1) + "\n")


if __name__ == "__main__":
    main()
