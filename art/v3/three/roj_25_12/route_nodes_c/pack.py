#!/usr/bin/env python3
"""python3 pack.py <raw> – rendery ×8 -> malarskie cieniowanie w tonach tokenów, kontur, stany -> PNG ×2 (Lanczos)."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
HERE = Path(__file__).resolve().parent
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#" and len(v) == 7}
S = 8
KINDS = ("battle", "mini_boss", "floor_boss", "boss", "shop", "event", "event_nimbus", "event_sulphur")
WIDE = ("boss", "floor_boss")
DOORS = ("event_nimbus", "event_sulphur")  # drzwi firmy znane dopiero na węźle: bez next i locked
STATES = ("done", "current", "next", "locked")
TUBE_Y = 79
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
        14: RED, 15: [C["scab-deep"], C["scab-dark"], C["scab"], mid("scab", "flesh-dark", .4), mid("scab", "flesh", .5)], 16: IRON[1:], 17: HORN,
        18: [C["void"], C["void-2"], C["panel"], C["ash-light"]], 19: [C["flesh"], C["bone-shade"], C["bone"]],
        20: [C["volt-dark"], C["volt-dark"], mid("volt-dark", "volt")], 21: [C["void-2"], C["panel"], C["ash-light"], C["steel-dark"], C["steel"]],
        22: [C["scab-deep"], C["scab-dark"], C["scab"], mid("scab", "blood", .75), mid("blood", "flesh-dark", .45), mid("blood", "flesh", .6)],
        23: [mid("gold", "bone", .7)] * 2}
SEEN = [mid("void", "grace-dark", .35), mid("panel", "grace-dark", .6), mid("grace-dark", "steel-dark", .3), mid("grace", "steel-dark", .35), mid("grace", "bone-shade", .5)]
SEEN_PLATE = [mid("void", "grace-dark", .14), mid("void", "grace-dark", .28), mid("void", "grace-dark", .4), mid("void", "grace-dark", .52)]
FAR_SYM = [C["ash-light"], mid("ash-light", "steel-dark", .3), mid("ash-light", "steel-dark", .6)]  # dalszy węzeł: sama sylwetka
ENAMEL = {"battle": [C["void-2"], C["panel"], mid("panel", "ash-light", .5), C["ash-light"]],
          "mini_boss": [C["void"], C["void-2"], mid("panel", "ash-light", .2), mid("ash-light", "flesh-dark", .25)],
          "boss": [C["scab-dark"], mid("scab-dark", "scab", .6), C["scab"], mid("scab", "blood", .35)],
          "shop": [C["void-2"], mid("void-2", "flesh-dark", .15), mid("panel", "flesh-dark", .24), mid("panel", "flesh-dark", .42)],
          "event": [mid("void", "volt-dark", .2), mid("void-2", "volt-dark", .28), mid("panel", "volt-dark", .34), mid("panel", "volt-dark", .5)]}
ENAMEL["floor_boss"] = ENAMEL["mini_boss"]
ENAMEL["event_nimbus"] = ENAMEL["event"]
ENAMEL["event_sulphur"] = ENAMEL["boss"]
LUM = np.array([.3, .59, .11])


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


def paint(d, state):
    m, on, name = d["mat"], d["on"], d["name"]
    lit, big, small = d["lit"], d["big"], d["small"]
    rgb = np.zeros((d["h"], d["w"], 3))
    y, x = np.mgrid[0:d["h"], 0:d["w"]] / S
    cx = d["w"] / S / 2
    ramp = dict(RAMP)
    ramp[4] = ENAMEL.get(name, IRON)
    ramp[5] = [mid("ash-light", "flesh-dark", .5)] * 2 if name not in WIDE else [C["flesh"]] * 2
    ramp[12] = {"done": [C["grace-dark"], C["grace"], mid("grace", "bone", .6)], "current": [mid("flesh", "bone"), C["bone"], C["bone"]],
                "next": [C["void-2"], C["flesh-dark"], C["flesh"]], "locked": [C["void-deep"], C["void-2"], C["ash-light"]]}[state]
    full = [mid("grace-dark", "void", .35), C["grace-dark"], C["grace"], mid("grace", "bone", .5)]
    void = [C["void-deep"], C["void"], C["void-2"], C["panel"]]
    ramp[13] = void
    for k, r in ramp.items():
        q = m == k
        if not q.any():
            continue
        g = big * (.3 if k in (1, 2, 4) else .12) + small * (.12 if k in (1, 2) else .05)
        t = lit * (1.0 if k not in (1, 2) else .92) + g
        rgb[q] = tone(r, t[q])
        if k == 13:                                                       # rurka z ektoplazmą = przebyta trasa
            lim = {"done": 1e9, "current": cx}.get(state, -1)
            f = q & (x < lim)
            rgb[f] = tone(full, (lit + big * .5 + small * .25)[f])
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
    # blik na szkle
    for k, q in ((12, (m == 12) & (lit > .9)), (13, (m == 13) & (y > 77.3) & (y < 78))):
        glass = (.5 if state != "locked" else .12) if k == 12 else np.where((state == "done") | ((state == "current") & (x < cx)), .5, .12)
        rgb = blend(rgb, C["bone"], nd.gaussian_filter(q.astype(float), 2) * (m == k) * glass)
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
            dark = np.isin(m, (8, 18)) & d["sym"]
            rgb[plate] = tone(SEEN_PLATE, np.clip(lit * .8 + big * .4, 0, 1)[plate])
            rgb[d["sym"]] = tone(SEEN, np.clip(t * .55 + (rgb @ LUM) / 255 * .55, 0, 1)[d["sym"]])
            rgb[dark] = C["void"]
        elif state == "locked":                                           # sama sylwetka z jaśniejszą krawędzią
            rgb[plate] = tone([C["void-deep"], C["iron-shadow"], C["void"]], np.clip(lit * .8 + big * .3, 0, 1)[plate])
            rgb[d["sym"]] = tone(FAR_SYM, np.clip(lit * .8, 0, 1)[d["sym"]])
            rgb[np.isin(m, (8, 9, 23)) & d["sym"]] = C["void-deep"]
            deep = nd.distance_transform_edt(d["sym"]) / S
            shift = np.roll(d["sym"], (int(1.5 * S), int(1.1 * S)), (0, 1))
            lip = np.clip((1.7 - deep) / .6, 0, 1) * d["sym"] * np.where(shift, .3, 1)
            rgb = blend(rgb, mid("steel", "bone", .2), lip)
        top = np.clip(1 - np.hypot((x - cx) / 1.5, y - 20) / 24, 0, 1) ** 1.6    # poświata lampki na płycie
        if state == "current":
            rgb = blend(rgb, C["bone"], top * .4 * on * (m != 12))
        elif state == "done":
            rgb = blend(rgb, C["grace"], top * .35 * on * (m != 12))
    rgb = blend(rgb, C["void-deep"], nd.gaussian_filter(thin.astype(float), 1.5) * .92)
    rgb[ring_s] = C["void-deep"]
    if name in KINDS and state == "current":                              # jasna otoczka okienka
        fr = (m == 1) & ~nd.binary_dilation(d["sym"], structure=disk(1.4)) & (y > 17.5) & (y < 74.5)
        ins = nd.binary_dilation(plate, structure=disk(1.4)) & fr & ~d["sym"]
        rgb = blend(rgb, C["bone"], nd.gaussian_filter(ins.astype(float), 2.5) * .8)
    a = np.where(on, 1.0, 0.0)
    rgb[ring] = C["void-deep"]
    a[ring] = 1
    if name == "here":                                                    # jasny obrys, a wokół niego ciemny
        for px, col in ((2.9, C["void-deep"]), (2.0, C["bone"]), (.45, C["void-deep"])):
            q = nd.binary_dilation(on, structure=disk(px)) & ~on
            rgb[q], a[q] = col, 1
    if name in KINDS and state in ("current", "done"):                    # aureola lampki
        r = np.hypot(x - cx, y - 9)
        g = np.clip(1 - r / 9, 0, 1) ** 1.1 * (1 if state == "current" else .8)
        col = C["bone"] if state == "current" else C["grace"]
        rgb = np.where((a == 0)[..., None], col, blend(rgb, col, g * .5 * (m != 12)))
        a = np.maximum(a, g)
    if name in KINDS + ("link",):                                         # brzegi = profil listwy
        n = int(1.5 * S)
        for sl, col in ((np.s_[:, :n], n), (np.s_[:, -n:], n)):
            c = col if sl[1].start is None or name == "link" or state != "current" else None
            if c is None:                                                 # bieżący: lewa połowa rurki pełna, prawa pusta
                keep = m[:, -n - 1] == 13
                prof = np.where(keep[:, None], rgb[:, -n - 1], rgb[:, n])
            else:
                prof = rgb[:, c]
            rgb[sl], a[sl] = prof[:, None], a[:, n:n + 1]
            if sl[1].start is not None:                                   # cień ościeżnicy gaśnie przed łącznikiem
                k = int(2.6 * S)
                f = np.linspace(0, 1, k)
                zone = np.s_[:, -n - k:-n]
                free = (m[zone] != 1) | (y[zone] < 20) | (y[zone] > 72)
                rgb[zone] = blend(rgb[zone], prof[:, None], np.where(free, f[None], 0))
    return down(rgb, a)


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
    li, ld, worst = g("link"), g("link_done"), {}
    for k in KINDS:
        for s in STATES[:2] if k in DOORS else STATES:
            n = g(f"{k}_{s}")
            worst[f"{k}_{s}"] = max(abs(n[:, 0] - (ld if s in ("done", "current") else li)[:, -1]).max(), abs(n[:, -1] - (ld if s == "done" else li)[:, 0]).max())
    print("styk, maks. różnica 0-255:", {k: int(v) for k, v in worst.items() if v > 3} or "≤ 3 wszędzie")


def main():
    raw, made = Path(sys.argv[1]), {}

    def save(im, n):
        im.save(OUT / f"route_nodes_c_{n}.png", optimize=True)
        w, h = im.size
        made[n] = {"file": f"assets/sprites/v3/roj/route_nodes_c_{n}.png", "size": [w, h], "game_size": [w // 2, h // 2], "display_scale": 0.5,
                   "filter": "linear", "pivot": [w // 2, 8] if n == "here" else [w // 2, h // 2]}
    for k in KINDS:
        d = build(raw, k)
        for s in STATES[:2] if k in DOORS else STATES:
            save(paint(d, s), f"{k}_{s}")
    d = build(raw, "link")
    save(paint(d, "locked"), "link")
    save(paint(d, "done"), "link_done")
    for k in ("cap_l", "cap_r", "here"):
        save(paint(build(raw, k), "done" if k == "cap_l" else "locked"), k)
    seam(OUT)
    doc = {"id": "route_nodes_c", "units": "px pliku (×2); w grze skala 0,5", "sprites": made, "layout": {
        "order": "cap_l, węzeł, link, węzeł, …, cap_r – styk w styk, wszystko do y = 0", "bar_height": 176, "node_width": {"boss": 176, "floor_boss": 176, "inne": 144},
        "link_width": 24, "cap_width": 72, "link": "link_done po węźle done, za current, next i locked – link",
        "here": "czubek na środku węzła current; w grze większy o HERE_K (route_bar.gd) i zachodzi na dolną ramę okienka",
        "lamp_center": "środek węzła, y = 18", "tube": {"y": [153, 163], "note": "rurka z ektoplazmą = przebyta trasa"}, "symbol_center_y": 92}}
    (HERE / "fragment.json").write_text(json.dumps(doc, ensure_ascii=False, indent=1) + "\n")


if __name__ == "__main__":
    main()
