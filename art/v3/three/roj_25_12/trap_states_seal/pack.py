#!/usr/bin/env python3
"""python3 pack.py <raw z render.mjs> [podglad.png] → assets/sprites/v3/roj/trap_states_seal_<id>_{damaged,broken}.png (240×240, komórka 2 px).

Kolory nadaje pack.py danej pułapki (../trap_<id>/, tylko czytany). Piksele stanu wchodzą wyłącznie tam, gdzie zmieniła
się bryła albo blask żaru; reszta to dosłowna kopia trap_<id>.png. Potem: pęknięcia, przygaszony żar, dym, iskry.
"""
import sys
from pathlib import Path
from types import SimpleNamespace as NS

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[4] / "assets/sprites/v3/roj"
N = 120
IDS = ["seal_generator", "cleansing_furnace", "curse_splitter", "sin_archive"]
LIT = {"ok": 1.0, "damaged": .4, "broken": 0.0}


def module(t, st):
    f = HERE.parent / f"trap_{t}" / "pack.py"
    s = f.read_text()
    def sub(a, b):
        nonlocal s
        assert a in s, (t, a)
        s = s.replace(a, b)
    if t == "cleansing_furnace":
        sub("glow = wrap * (2.3 if work else 1.55)", f"glow = wrap * {1.55 * LIT[st]}")
        sub("    out = np.zeros((H, W, 4))\n", "    LAST.update(p=p, G=G, X=X, Y=Y, Z=Z)\n    out = np.zeros((H, W, 4))\n")
    if t == "curse_splitter" and st != "ok":
        sub('"idle": (.42, .58, .3)', '"idle": ' + ("(.3, .2, .16)" if st == "damaged" else "(-1, -1, -1)"))
    if t == "seal_generator" and st == "broken":
        sub("(1.6 if work else 0)", "0")
    g = {"__file__": str(f), "__name__": "trap", "LAST": {}}
    exec(compile(s, str(f), "exec"), g)
    return g


C = module("cleansing_furnace", "ok")["C"]
mix = lambda a, b, t=.5: C[a] * (1 - t) + C[b] * t


def run(raw, t, st):
    """→ kolor 120×120×4, klucz bryły, głębokość, blask, maska żaru."""
    m, d = module(t, st), raw / t / st
    if t == "cleansing_furnace":
        im, L = m["frame"](d, "idle"), m["LAST"]
        p = L["p"]
        return NS(im=im, key=p, z=(L["X"] + L["Y"] + L["Z"]) / 60, red=np.where(p > 0, L["G"], 0), emit=np.isin(p, (7, 17, 18)), glass=p < 0, name=p, small=np.isin(p, (4, 10, 11, 13, 14, 19)))
    if t == "sin_archive":
        import json
        names = {int(k): v for k, v in json.loads((d / "parts_0.json").read_text()).items()}
        part, z, _, red = m["cells"](d, 0)
        nm = np.vectorize(lambda q: names.get(q, ""))(part)
        return NS(im=m["pack"](d, 0), key=part, z=z * 3, red=red, emit=np.isin(nm, ("glass", "glow", "ember")), glass=nm == "glass", name=nm, small=np.isin(nm, ("cloth", "cross", "brass", "card", "bone", "wood", "mark_r")))
    mat, part, z, _, red = m["load"](d, "idle")
    e = (4, 5, 9, 14) if t == "seal_generator" else (4, 14)
    return NS(im=m["draw"](d, "idle"), key=mat * 256 + part, z=z, red=red, emit=np.isin(mat, e), glass=mat == 4, name=mat, small=np.isin(mat, (3, 6, 7, 10, 13)))


def near4(a):
    o = a.copy()
    o[1:] |= a[:-1]; o[:-1] |= a[1:]; o[:, 1:] |= a[:, :-1]; o[:, :-1] |= a[:, 1:]
    return o


arr = lambda im: np.asarray(im.convert("RGBA")).astype(float)[::2, ::2]
HEAT = np.array([C["scab-deep"], C["scab-dark"], C["scab"], mix("scab", "blood"), C["blood"], mix("blood", "alarm"), C["alarm"], mix("alarm", "bone", .4)])
COLD = np.array([C["void-deep"], C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["void-2"], C["wall-seam"], C["ash-light"]])
yy, xx = np.mgrid[0:N, 0:N]


def cool(a, mask, st):
    """Żar: uszkodzony schodzi o dwa–trzy stopnie, z ostatnimi jasnymi oczkami; zniszczony to popiół i ciemne szkło."""
    mask = mask & (a[..., 0] > a[..., 1] + (12 if st == 'broken' else 30))             # tylko czerwień; szare szkło zostaje
    idx = np.abs(a[..., None, :3] - HEAT).sum(-1).argmin(-1)
    if st == "broken":
        a[mask, :3] = COLD[idx][mask]
        return
    r = np.random.default_rng(6).random((N // 2 + 1, N // 3 + 1)).repeat(2, 0).repeat(3, 1)[:N, :N]
    a[mask, :3] = HEAT[np.clip(idx - np.where(r > .9, 1, np.where(r > .35, 2, 3)), 0, 7)][mask]


def crack(a, ok, pts, hot=False, wide=False):
    """Łamana linia: ciemna szczelina, po prawej/dole jaśniejsza krawędź odprysku."""
    rng, cells = np.random.default_rng(int(sum(map(sum, pts)))), []
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        for i in range(n):
            cells.append((round(x0 + (x1 - x0) * i / n + rng.choice([0, 0, .7, -.7])), round(y0 + (y1 - y0) * i / n)))
    cut = set(cells) | ({(x + 1, y) for x, y in cells[len(cells) // 5:len(cells) * 4 // 5]} if wide else set())
    if not hot and len(cells) > 12:
        cut |= {(x + 1, y) for x, y in cells[2:len(cells) // 2]}
    for x, y in cut:
        if (x + 1, y) not in cut and x + 1 < N and ok[y, x + 1] and ok[y, x]:
            a[y, x + 1, :3] = a[y, x + 1, :3] * .45 + C["ash-light"] * .55
    for i, (x, y) in enumerate(sorted(cut, key=lambda c: c[1])):
        if 0 <= x < N and 0 <= y < N and ok[y, x]:
            a[y, x, :3] = C["blood"] if hot and i % 4 == 1 else C["scab"] if hot and i % 4 else C["void-deep"]


def hole(a, ok, cx, cy, rx, ry, seed):
    """Wyrwa w murze: poszarpany brzeg z cegieł, ciemne wnętrze."""
    r = np.random.default_rng(seed).random((N // 3 + 1, N // 4 + 1)).repeat(3, 0).repeat(4, 1)[:N, :N]
    q = np.hypot((xx - cx) / rx, (yy - cy) / ry) + (r - .5) * .55
    s = ok & (q < 1)
    a[s, :3] = C["void-deep"]
    a[s & (yy > cy) & (r > .6), :3] = C["void"]
    lip = near4(s) & ~s & ok & (yy >= cy)
    a[lip, :3] = C["ash-light"]


def shards(a, g, x0, y1, k):
    """Stłuczone szkło: ciemne wnętrze i trójkątne odłamki sterczące z dolnej obręczy, jasny lewy brzeg."""
    a[g, :3] = C["void-deep"]
    for i, (c, h, w) in enumerate(((1, 13, 3), (7, 7, 3), (11, 4, 2), (15, 10, 3), (20, 6, 2))):
        h -= (i * k) % 4
        d = (y1 - yy) / h
        s = g & (d >= 0) & (np.abs(xx - x0 - c - d * (1 if i % 2 else -1)) <= w * (1 - d))
        a[s, :3] = C["panel"]
        a[s & ~np.roll(s, 1, 1), :3] = C["flesh-dark"]


def smoke(a, x, y, h, seed, dark=False):
    """Kłęby dymu: twarde piksele, trzy szarości, coraz rzadsze ku górze; idą ZA iskrami, przed bryłą."""
    r = np.random.default_rng(seed)
    k = [C["void-2"], C["wall-seam"], C["panel"]] if dark else [mix("panel", "ash-light", .4), C["ash-light"], mix("ash-light", "flesh-dark", .55)]
    puffs = [(x + np.sin(i * 1.1 + seed) * (1 + i * .45) + i * .5, y - i * 3.1, 1.7 + 2.6 * np.sin(min(1, (i + 1) / (h * .6)) * 1.57) * (1 if i < h * .7 else .75)) for i in range(h)]
    lev = np.zeros((N, N), int)
    for px, py, pr in puffs:
        d = np.hypot(xx - px, (yy - py) * 1.15)
        lit = np.hypot(xx - px + pr * .35, (yy - py) * 1.15 + pr * .4)
        lev = np.where(d < pr, np.where(lit < pr * .55, 3, np.where(lit < pr, 2, 1)), lev)
    top = min(q[1] for q in puffs)
    gap = r.random((N, N)) < np.clip((y - yy) / max(y - top, 1) - .55, 0, 1) * .5
    for l in (1, 2, 3):
        s = (lev == l) & ~gap
        q = .82 if l > 1 else .7
        al = a[..., 3] / 255
        a[s, :3] = np.where((al > 0)[..., None], a[..., :3] * (1 - q) + k[l - 1] * q, k[l - 1])[s]
        a[s, 3] = np.maximum(a[..., 3], 205)[s]


def sparks(a, x, y, n, seed, spread=6):
    r = np.random.default_rng(seed)
    for i in range(n):
        an, d = r.random() * 6.28, 1.5 + r.random() * spread
        px, py = round(x + np.cos(an) * d), round(y + np.sin(an) * d * .8)
        if 1 <= px < N - 1 and 1 <= py < N - 1:
            a[py, px] = [*[C["bone"], C["gold"], C["alarm"]][min(2, int(d / 2.4))], 255]
            if d > 3 and i % 2:
                a[round(py - np.sign(np.sin(an))), round(px - np.sign(np.cos(an)))] = [*C["scab"], 255]
    for dx, dy, c in ((0, 0, "bone"), (1, 0, "gold"), (-1, 0, "gold"), (0, 1, "gold"), (0, -1, "gold")):
        a[y + dy, x + dx] = [*C[c], 255]


def fx(a, s, t, st, ok):
    dmg = st == "damaged"
    K = lambda *p, **k: crack(a, ok, list(p), **k)
    if t == "seal_generator":
        if dmg:
            K((33, 33), (36, 38), (33, 43), (37, 48)); K((36, 38), (41, 40)); K((81, 28), (78, 34), (82, 41)); K((78, 34), (73, 36))
            K((31, 60), (34, 67), (31, 73), (34, 80), wide=True); K((26, 106), (29, 110), (27, 116)); K((78, 97), (82, 101), (80, 107))
            smoke(a, 97, 38, 9, 2); sparks(a, 98, 41, 9, 3); smoke(a, 42, 18, 5, 5)
        else:
            K((50, 27), (54, 34), (50, 40), (55, 47), wide=True); K((80, 24), (77, 31), (81, 39)); K((77, 31), (71, 34)); K((54, 34), (60, 36))
            K((87, 58), (90, 66), (87, 74), (90, 82)); K((60, 82), (66, 85), (74, 84)); K((38, 97), (44, 101), (41, 106), wide=True); K((84, 98), (88, 103), (85, 110))
    elif t == "cleansing_furnace":
        if dmg:
            K((57, 56), (61, 61), (58, 66), (63, 71), hot=True, wide=True); K((61, 61), (67, 63), hot=True); K((82, 50), (85, 56), (82, 62), (87, 68), hot=True); K((71, 18), (74, 23), (71, 29))
            K((101, 106), (98, 110), (101, 114)); K((40, 98), (37, 103), (41, 109))
            smoke(a, 62, 57, 6, 4); smoke(a, 109, 66, 4, 9); sparks(a, 106, 57, 8, 2, 5)
        else:
            hole(a, ok & np.isin(s.name, (3, 4)), 60, 57, 8, 8, 3)
            K((68, 58), (73, 62), (70, 67)); K((87, 48), (83, 55), (87, 61), (83, 68), wide=True); K((52, 63), (49, 69), (53, 75)); K((33, 60), (35, 67), (33, 74), (36, 82)); K((66, 108), (70, 112), (67, 116))
    elif t == "curse_splitter":
        jar = s.glass
        if dmg:
            K((30, 21), (33, 27), (30, 33)); K((88, 60), (84, 65), (87, 70), wide=True); K((73, 14), (77, 17), (75, 20)); K((12, 48), (15, 54), (12, 61)); K((33, 104), (37, 109), (34, 116))
            a2 = NS(ok=jar)
            for p in ([(58, 86), (61, 91), (58, 97), (62, 102)], [(61, 91), (66, 94)], [(86, 86), (89, 92), (86, 97)]):
                crack(a, a2.ok, p)
            for x, y in ((57, 28), (58, 29), (59, 30), (60, 30), (60, 31), (61, 27), (61, 32)):
                a[y, x, :3] = C["void-2"]
            sparks(a, 72, 42, 9, 4, 6); smoke(a, 87, 62, 5, 8); smoke(a, 91, 17, 5, 3)
        else:
            K((38, 21), (42, 27), (39, 33), (43, 40), wide=True); K((85, 52), (81, 58), (86, 64), (82, 69), wide=True); K((60, 52), (56, 58), (60, 62)); K((9, 60), (12, 66), (9, 74)); K((62, 104), (66, 109), (63, 116)); K((94, 104), (90, 109), (93, 113))
            for cx in (15, 95):                             # stłuczone słoje: nad poszarpanym brzegiem pustka
                g = jar & (np.abs(xx - cx) < 14)
                if g.any():
                    ys, xs = np.nonzero(g)
                    shards(a, g, xs.min(), ys.max(), cx % 7)
    else:
        if dmg:
            K((84 - 60, 32), (27, 36), (24, 40)); K((37, 98), (40, 102), (37, 106)); K((22, 72), (25, 79), (22, 86)); K((26, 100), (29, 106), (27, 112)); K((87, 102), (91, 107), (88, 112))
            crack(a, s.glass, [(44, 12), (47, 16), (44, 20)])
            sparks(a, 88, 76, 9, 5, 6); smoke(a, 74, 90, 7, 6); smoke(a, 50, 8, 2, 1)
        else:
            K((55, 26), (51, 31), (55, 36), (52, 40), wide=True); K((22, 60), (25, 68), (22, 76), (26, 84), wide=True); K((63, 60), (60, 68), (63, 78)); K((26, 100), (29, 106), (27, 112)); K((87, 102), (91, 107), (88, 112))


def state(raw, t, st, base, o):
    s = run(raw, t, st)
    diff = near4((s.key != o.key) | (np.abs(s.z - o.z) > .012)) | (np.abs(s.red - o.red) > .035) | near4(o.emit | s.emit)
    diff |= near4(s.small & (np.abs(arr(s.im) - arr(o.im)).sum(-1) > 60))   # drobne części przesunięte w obrębie własnej sylwetki
    a = np.where(diff[..., None], arr(s.im), base)
    cool(a, s.emit & ~((t == 'curse_splitter') & (a[..., 1] > 60)), st)   # refleks na słoju zostaje
    if t == "seal_generator" and st == "broken":             # stłuczony cylinder żaru
        ys, xs = np.nonzero(s.glass)
        shards(a, s.glass, xs.min(), ys.max(), 5)
    solid = (s.key > 0) & ~s.emit
    fx(a, s, t, st, solid)
    keep = (a == base).all(-1)
    return a, keep, solid


def big(a):
    return Image.fromarray(np.clip(a + .5, 0, 255).astype(np.uint8)).resize((240, 240), 0)


def preview(rows, dst):
    floor = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGBA").crop((330, 590, 850, 850))
    W = Image.new("RGBA", (1500, 1040), "#1b1a1d")
    fl = Image.new("RGBA", (1500, 1040))
    for y in range(0, 1040, 260):
        for x in range(0, 1500, 520):
            fl.paste(floor, (x, y))
    W.paste(fl, (0, 0))
    for j, r in enumerate(rows):
        for i, im in enumerate(r):
            W.alpha_composite(im, (10 + i * 260, 10 + j * 260))
            W.alpha_composite(im.resize((120, 120), Image.LANCZOS), (830 + i * 200, 100 + j * 260))
    W.convert("RGB").save(dst)
    for n, (a, b) in enumerate(((0, 2), (2, 4))):            # zbliżenie ×2,5 do oceny
        Z = Image.new("RGBA", (1800, 1200), "#2a282d")
        for j, r in enumerate(rows[a:b]):
            for i, im in enumerate(r):
                q = im.resize((600, 600), 0); Z.alpha_composite(q, (i * 600, j * 600))
        Z.convert("RGB").save(Path(dst).with_name(f"zblizenie_{n + 1}.png"))


if __name__ == "__main__":
    raw, rows = Path(sys.argv[1]), []
    for t in IDS:
        src = Image.open(OUT / f"trap_{t}.png").convert("RGBA")
        base, o = arr(src), run(raw, t, "ok")
        off = (np.abs(arr(o.im) - base).max(-1) > 1).sum()
        r = [src]
        for st in ("damaged", "broken"):
            a, keep, _ = state(raw, t, st, base, o)
            im = big(a)
            im.save(OUT / f"trap_states_seal_{t}_{st}.png", optimize=True)
            same = (np.asarray(im) == np.asarray(src)).all(-1).mean()
            print(f"{t} {st}: bez zmian {same:.0%} płótna, bbox {im.getbbox()}, zgodność renderu ok z oryginałem: {off} komórek różnicy")
            r.append(im)
        rows.append(r)
    if len(sys.argv) > 2:
        preview(rows, sys.argv[2])
