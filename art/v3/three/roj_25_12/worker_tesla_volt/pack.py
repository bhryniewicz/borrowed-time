#!/usr/bin/env python3
"""python3 -B pack.py <surowe> <katalog podglądu> <kadr gry> → assets/sprites/v3/roj/worker_tesla_volt{,_idle,_attack,_hit,_shot}.png

Bryła, kadr i kształt łuków liczy `../worker_tesla/pack.py` (tylko czytany). Tu podmieniamy barwę prądu:
alarm → `volt`, blood → `RIM` (między `volt-dark` a `volt`) w łukach, żarze uzwojenia, rurze wyładowczej plecaka i strzale; rdzeń zostaje `bone`.
Czerwień ubrania, ogona i zimnego uzwojenia bez zmian. Na końcu kontrola: poza maską prądu różnica = 0."""
import importlib.util
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent


def load():
    s = importlib.util.spec_from_file_location("wt_pack", HERE.parent / "worker_tesla/pack.py")
    m = importlib.util.module_from_spec(s)
    s.loader.exec_module(m)
    return m


R, V = load(), load()                               # R = oryginał (czerwony), V = volt
C = R.C
RIM = C["volt-dark"] * .55 + C["volt"] * .45        # poświata: ten sam ton co w ../_volt/recolor.py (samo `volt-dark` ginie na kaflach)
V.C = {**C, "alarm": C["volt"], "blood": RIM}       # RAMP już policzone – ubranie zostaje czerwone
vd, v, b = C["volt-dark"], C["volt"], C["bone"]
V.RAMP[11] = [vd, vd, v, v, v, v * .6 + b * .4, b]
OUT, N = R.OUT, R.N
# Maska prądu w kontroli pochodzi z geometrii, nie z różnicy obrazów.


def watch(raw, name, fr, meta):
    """Klatka oryginału + maska prądu: rura (11), żar uzwojenia (10 powyżej ładunku), łuki z poświatą, iskry."""
    got = {"m": np.zeros((N, N), bool)}
    en, bd = R.energy, R.body

    def energy(out, core, shell=None, glow=True):
        got["m"] |= R.fat(R.fat(R.fat(core), True), True)
        en(out, core, shell, glow)

    def body(*a):
        o, on, mat = bd(*a)
        lvl = meta["c0"][1] + (meta["c1"][1] - meta["c0"][1]) * R.CHARGE[name][fr]
        got["m"] |= (mat == 11) | (mat == 10) & (np.mgrid[0:N, 0:N][0] >= lvl)
        return o, on, mat
    R.energy, R.body = energy, body
    im = R.sprite(raw, name, fr, meta)
    R.energy, R.body = en, bd
    if name == "attack" and fr in (6, 7):           # iskry: piksele `alarm` w polu 12×12 przy wylocie
        a = np.asarray(im)[::2, ::2]
        yy, xx = np.mgrid[0:N, 0:N]
        near = (np.abs(xx - meta["tip"][0] + 2) < 8) & (np.abs(yy - meta["tip"][1] - 2) < 8)
        got["m"] |= near & (a[..., :3] == np.round(C["alarm"])).all(-1)
    return im, got["m"].repeat(2, 0).repeat(2, 1)


def strip(ims):
    w, h = ims[0].size
    s = Image.new("RGBA", (w * len(ims), h))
    for i, im in enumerate(ims):
        s.paste(im, (w * i, 0))
    return s


def check(k, old, new, mask):
    disk = np.asarray(Image.open(OUT / f"worker_tesla_{k}.png").convert("RGBA")).astype(int)
    o, n = np.asarray(old).astype(int), np.asarray(new).astype(int)
    d = (o != n).any(-1) & ((o[..., 3] > 0) | (n[..., 3] > 0))
    vis = n[..., 3] > 0
    left = mask & vis & (n[..., 0] > n[..., 2] + 60)
    print(f"{k:7s} {new.size} render=oryginał: {(o == disk).all()} | zmienione {d.sum() // 4} | poza prądem {(d & ~mask).sum()}"
          f" | alfa różna {(o[..., 3] != n[..., 3]).sum()} | czerwone w masce {left.sum() // 4}")
    assert (o == disk).all() and not (d & ~mask).any() and (o[..., 3] == n[..., 3]).all()
    return d


def preview(old, new, meta, dst, src):
    full = Image.open(src).convert("RGB")
    W = 1288
    sh = Image.new("RGB", (W, 1700), "#1b1a1d")
    fl = full.crop((60, 600, 60 + W, 770))
    y = 0
    for k in ("idle", "attack"):
        for st in (old, new):
            f = fl.copy()
            for i, im in enumerate(st[k]):
                f.paste(im, (4 + i * 160, 8), im)
            sh.paste(f, (0, y))
            y += 172
    for st in (old, new):
        f = fl.crop((0, 0, W, 100))
        for i, im in enumerate(st["shot"][1:5]):
            f.paste(im, (4 + i * 320, 2), im)
        sh.paste(f, (0, y))
        y += 104
    # ×3: spoczynek, ładowanie, strzał – przed (góra) / po (dół)
    tip = [round(t * 2) for t in meta[f"attack{R.HIT}"]["tip"]]
    for st in (old, new):
        f = full.crop((300, 700, 729, 830))
        for x, im in ((-16, st["idle"][3]), (100, st["attack"][3]), (286, st["attack"][4])):
            f.paste(im, (x, -20), im)
        s = st["shot"][1]
        s = s.crop((200, 0, 256, 96))                # sam początek pioruna, żeby nie zasłaniał sąsiada
        f.paste(s, (286 + tip[0] - 52, -20 + tip[1] - 48), s)
        sh.paste(f.resize((1287, 390), Image.NEAREST), (0, y))
        y += 394
    sh.crop((0, 0, W, y)).save(dst / "podglad.png")

    def field(st, t):
        c, f = full.crop((300, 620, 760, 820)), t % 26
        a = st["attack"][f - 12] if 12 <= f < 20 else st["idle"][t // 2 % 6]
        c.paste(a, (290, 28), a)
        k = f - 12 - R.HIT
        if 0 <= k < 4:
            s = st["shot"][k + 1]
            c.paste(s, (290 + tip[0] - 252, 28 + tip[1] - 48), s)
        return c
    gif = []
    for t in range(78):
        g = Image.new("RGB", (460, 404), "#1b1a1d")
        g.paste(field(old, t), (0, 0))
        g.paste(field(new, t), (0, 204))
        gif.append(g.quantize(128, dither=Image.Dither.NONE))
    gif[0].save(dst / "podglad.gif", save_all=True, append_images=gif[1:], duration=83, loop=0)


if __name__ == "__main__":
    raw, dst = Path(sys.argv[1]), Path(sys.argv[2])
    META = json.loads((raw / "meta.json").read_text())
    old, new = {}, {}
    for k, n in R.FRAMES.items():
        pair = [watch(raw, k, i, META[f"{k}{i}"]) for i in range(n)]
        old[k], mask = [p[0] for p in pair], np.concatenate([p[1] for p in pair], 1)
        new[k] = [V.sprite(raw, k, i, META[f"{k}{i}"]) for i in range(n)]
        check(k, strip(old[k]), strip(new[k]), mask)
    old["shot"], new["shot"] = ([M.shot(raw, i) for i in range(6)] for M in (R, V))
    check("shot", strip(old["shot"]), strip(new["shot"]), np.ones((96, 256 * 6), bool))   # cała taśma to prąd
    for k, ims in new.items():
        strip(ims).save(OUT / f"worker_tesla_volt_{k}.png", optimize=True)
    new["idle"][0].save(OUT / "worker_tesla_volt.png", optimize=True)
    preview(old, new, META, dst, sys.argv[3])
