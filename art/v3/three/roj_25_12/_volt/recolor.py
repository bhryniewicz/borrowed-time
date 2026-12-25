#!/usr/bin/env python3
"""Niebieskie wyładowania rodziny Tesla: python3 recolor.py [katalog wyniku] → assets/sprites/v3/roj/<nazwa>_volt.png

Bez ponownego renderu: gotowe taśmy mają płaskie barwy z ramp `pack.py`, więc
- fx_* – zamiana rampy barwa za barwę (alfa i kształt bez zmian);
- anim_trap_* – maska samych wyładowań (geometria z `pack.py` albo dokładna barwa łuku w jego strefie, bez pikseli
  stałych z klatki 0) i odblask łuku na metalu; żar, szkło, sztandary i czerwone akcenty brył zostają.
Oryginały nie są ruszane; kształt i alfa nowych plików = oryginał. Komórka = 2 px, współrzędne niżej w komórkach."""
import importlib.util
import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = Path(__file__).resolve().parents[5]
SRC = ROOT / "assets/sprites/v3/roj"
C = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
N = 120
PALE = C["volt"] * .5 + C["bone"] * .5              # jasna strona łuku: między `volt` a rdzeniem `bone`
RIM = C["volt-dark"] * .55 + C["volt"] * .45        # rant przy łuku
yy, xx = np.mgrid[0:N, 0:N]


def is_(a, tok):
    return (np.abs(a[..., :3] - np.round(C[tok])) < 1).all(-1) & (a[..., 3] > 0)


def lut(a, table, where=True):
    out = a.copy()
    for tok, new in table.items():
        out[is_(a, tok) & where, :3] = new
    return out


def tint(a, base, m, reds, cool):
    """Odblask: a = base·(1−k) + red·k → ten sam k, ale barwa `cool`."""
    out, best = a.copy(), np.full(a.shape[:2], 1e9)
    for red in reds:
        d = red - base[..., :3]
        k = np.clip(((a - base)[..., :3] * d).sum(-1) / np.maximum((d * d).sum(-1), 1), 0, 1)
        err = np.abs(base[..., :3] + d * k[..., None] - a[..., :3]).sum(-1)
        q = m & (err < best)
        best[q] = err[q]
        out[q, :3] = (base[..., :3] + (cool - base[..., :3]) * k[..., None])[q]
    return out


# --- efekty ---------------------------------------------------------------------------------------------------------
def fx(name):
    a = np.asarray(Image.open(SRC / f"{name}.png").convert("RGBA")).astype(float)
    if "chain" in name:         # kanał: rdzeń zostaje `bone`, rant i poświata niebieskie
        return lut(a, {"bone-shade": PALE, "alarm": C["volt"], "blood": RIM, "scab": C["volt-dark"]})
    return lut(a, {"bone-shade": PALE, "flesh": C["volt"], "flesh-dark": C["volt-dark"]})


# --- taśmy pułapek --------------------------------------------------------------------------------------------------
ARC = {"bone": C["bone"], "bone-shade": PALE, "alarm": C["volt"], "blood": RIM, "scab": C["volt-dark"]}


def fear(fr):
    """Kształty wyładowań rysuje ta sama funkcja `sparks` co w pack.py, na pustej płycie; bierzemy piksele o zgodnej barwie."""
    spec = importlib.util.spec_from_file_location("fear_pack", HERE.parent / "anim_trap_fear_condenser/pack.py")
    P = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(P)
    full, mat = np.ones((N, N), bool), np.full((N, N), 4)
    res = []
    for f, a in enumerate(fr):
        p, out, best = {**P.REST, **P.WORK[f], "smoke": 0}, a.copy(), 0
        for ey in range(84, 95):                    # górny brzeg płyty: ten, przy którym kształt pasuje najlepiej
            c = np.zeros((N, N, 4))

            def glow(cx, cy, rx, ry, steps):
                d = np.hypot((xx - cx) / rx, (yy - cy) / ry) + P.noise(2, 4) * .5
                for lim, tone, al in steps:
                    c[d < lim] = (*P.T[tone], al)
            P.sparks(c, mat, mat, full, full, ey, glow, p)
            hit = (c[..., 3] > 0) & ~((xx < 20) & (yy < 52)) & (np.abs(c - a).max(-1) < 1)
            if hit.sum() > best:
                best, out = hit.sum(), lut(a, ARC, hit)
        fray = is_(a, "bone-shade") & ~is_(fr[0], "bone-shade") & (yy < 62) & (np.abs(xx - 59.5) > 34)   # odpryski od przewodów
        out[fray, :3] = PALE
        res.append(out)
    return res


def sacred(fr):
    rest = fr[7]                                    # klatka bez łuków
    res = []
    for f, a in enumerate(fr):
        out = a.copy()
        # łuki na cewce (`bone`, 1 komórka, bez rantu) – cały łuk jasnoniebieski
        arc = is_(a, "bone") & ~is_(rest, "bone") & (yy > 54) & (yy < 90) & (xx > 30) & ~((xx > 92) & (yy > 73))
        out[arc, :3] = PALE
        # snop z wylotu (musi pasować do `fx_light_beam_volt`): wszystko, co świeci poza bryłą
        beam = (xx > 66) & (yy < 45) & (a[..., 3] > 0) & (f >= 4)
        off = np.abs((xx - 76) * .2 + (yy - 29) * .98)          # odległość od osi snopa: korona obok zostaje szara
        beam &= (a[..., 3] < 255) | (off < 7) & (xx > 75) & (f > 4) & (fr[0][..., 3] == 0)
        tones = [(C["flesh-dark"], C["volt-dark"]), (C["flesh"], C["volt"]), (C["bone-shade"], PALE), (C["bone"], C["bone"])]
        g = a[..., :3].mean(-1)
        lv = [t[0].mean() for t in tones]
        col = np.stack([np.interp(g, lv, [t[1][i] for t in tones]) for i in range(3)], -1)
        out[beam & (g > 90), :3] = col[beam & (g > 90)]
        res.append(out)
    return res


def sigil(fr):
    res = []
    for a in fr:
        out = a.copy()
        box = (xx < 34) & (yy > 40) & (yy < 90)     # iskiernik z lewej: łuki, kula i jej światło na cewce
        out = lut(out, {"grace": C["volt"], "bone": C["bone"]}, box)
        green = box & ~is_(a, "grace") & (a[..., 1] > a[..., 0] + 1) & (a[..., 1] > a[..., 2])
        # zieleń światła = domieszka `grace`; ta sama domieszka w niebieskim
        hi = C["grace"]
        k = np.clip((a[..., 1] - a[..., [0, 2]].mean(-1)) / (hi[1] - hi[[0, 2]].mean()), 0, 1)[..., None]
        out[green, :3] = np.clip(a[..., :3] + k * (C["volt"] - hi), 0, 255)[green]
        res.append(out)
    return res


def clock(fr):
    base, res = fr[0], []
    for a in fr:
        top = (yy < 32) & (xx > 32)
        arc = top & is_(a, "bone") & ~is_(base, "bone")
        halo = top & is_(a, "blood") & (base[..., 3] == 0)
        glow = top & ~arc & ~halo & (base[..., 3] > 0) & (np.abs(a - base).max(-1) > 0)
        glow &= base[..., 0] < 2 * base[..., 1] + 60            # czerwona kula na szczycie zostaje czerwona
        out = tint(a, base, glow, (C["blood"], C["scab"]), C["volt"] * .6 + C["volt-dark"] * .4)
        out[halo, :3] = C["volt"]
        res.append(out)
    return res


TRAPS = {"fear_condenser": fear, "sacred_light": sacred, "sigil_projector": sigil, "penance_clock": clock}


def main():
    dst = Path(sys.argv[1]) if len(sys.argv) > 1 else SRC
    for name in ("fx_chain_lightning", "fx_chain_lightning_hit", "fx_light_beam", "fx_light_beam_hit"):
        save(dst, name, fx(name))
    for trap, fn in TRAPS.items():
        name = f"anim_trap_{trap}_work"
        a = np.asarray(Image.open(SRC / f"{name}.png").convert("RGBA")).astype(float)
        cells = [a[::2, i * 240:(i + 1) * 240:2] for i in range(a.shape[1] // 240)]
        save(dst, name, np.concatenate(fn(cells), 1).repeat(2, 0).repeat(2, 1))


def save(dst, name, a):
    old = np.asarray(Image.open(SRC / f"{name}.png").convert("RGBA"))
    new = np.clip(a, 0, 255).round().astype(np.uint8)
    assert new.shape == old.shape and (new[..., 3] == old[..., 3]).all(), name
    Image.fromarray(new).save(dst / f"{name}_volt.png", optimize=True)
    w = 240 if name.startswith("anim") else old.shape[0]
    d = (new != old).any(-1)
    print(name, "zmienione px:", [int(d[:, i:i + w].sum()) for i in range(0, d.shape[1], w)] if w == 240 else int(d.sum()))


if __name__ == "__main__":
    main()
