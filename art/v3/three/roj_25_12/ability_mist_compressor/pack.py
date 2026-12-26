#!/usr/bin/env python3
"""pack.py <surowe> <katalog podglądu> – siatka komórek, zielonkawe szarości z tokenów, 3 stopnie krycia, ×2, taśmy, podgląd."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

REPO = Path(__file__).resolve().parents[5]
RAW, PRE = Path(sys.argv[1]), Path(sys.argv[2])
OUT = REPO / "assets/sprites/v3/roj"
SS = 3
TOK = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
       for t in json.loads((REPO / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}


def mix(a, b, t):
    return TOK[a] * (1 - t) + TOK[b] * t


# szara mgła podbarwiona ektoplazmą; progi jasności = percentyle całej taśmy (te same dla wszystkich klatek)
RAMP = [mix("ash-light", "grace-dark", .5) * .92, mix("ash-light", "grace-dark", .5) * .6 + mix("steel-dark", "grace-dark", .5) * .4, mix("steel-dark", "grace-dark", .45),
        mix("steel", "grace-dark", .36), mix("steel", "grace", .34) * .8 + TOK["bone"] * .2]
CUT = (14, 38, 66, 90)
ALPHA = {"cast": (70, 120, 165, 205), "fog": (70, 115, 155, 190), "wisp": (55, 95, 130, 165)}
TAPES = {"cast": (0, 10, (160, 144)), "fog": (10, 12, (144, 104)), "wisp": (22, 10, (72, 80))}   # start, klatki, kotwica


def sh(a, dx, dy):
    o = np.zeros_like(a)
    h, w = a.shape
    o[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)] = a[max(0, -dy):h + min(0, -dy), max(0, -dx):w + min(0, -dx)]
    return o


def cells(i):
    a = np.asarray(Image.open(RAW / f"f{i}.png").convert("RGBA")).astype(float) / 255
    h, w = a.shape[0] // SS, a.shape[1] // SS
    c = a.reshape(h, SS, w, SS, 4).swapaxes(1, 2).reshape(h, w, -1, 4)
    k = c[..., 1] * c[..., 3]
    cov, lk = nd.gaussian_filter(k.mean(-1), .7), (c[..., 0] * k).mean(-1)
    return cov, nd.gaussian_filter(lk, 1.3) / np.maximum(nd.gaussian_filter(k.mean(-1), 1.3), 1e-6)     # krycie, jasność (miękkie plamy)


def frame(tape, cov, lum, cut):
    solid = cov > .1
    near = sum(sh(solid.astype(int), dx, dy) for dy in (-1, 0, 1) for dx in (-1, 0, 1)) - solid
    solid = (solid & (near > 2)) | (near >= 7)
    step = np.digitize(cov, (.26, .44, .62))
    rgb = np.array(RAMP)[np.digitize(lum, cut)]
    out = np.zeros((*cov.shape, 4), np.uint8)
    out[solid, :3] = np.round(rgb[solid])
    out[solid, 3] = np.array(ALPHA[tape])[step[solid]]
    return Image.fromarray(out).resize((cov.shape[1] * 2, cov.shape[0] * 2), Image.NEAREST)


FR = {}
for name, (start, n, _) in TAPES.items():
    raw = [cells(start + k) for k in range(n)]
    cut = np.percentile(np.concatenate([lu[cv > .1] for cv, lu in raw]), CUT)
    FR[name] = [frame(name, cv, lu, cut) for cv, lu in raw]
    w, h = FR[name][0].size
    strip = Image.new("RGBA", (w * n, h))
    for k, im in enumerate(FR[name]):
        strip.paste(im, (w * k, 0))
    strip.save(OUT / f"ability_mist_compressor_{name}.png", optimize=True)
    a = np.asarray(strip).astype(int)
    v = a[..., 3] > 0
    gold = int((v & (a[..., 0] > a[..., 2] + 15) & (a[..., 0] >= a[..., 1])).sum())
    arr = [np.asarray(im)[..., 3] > 0 for im in FR[name]]
    print(name, strip.size, "klatka", (w, h), "złote px", gold, "barw", len(np.unique(a[v], axis=0)),
          "px na krawędzi", [int(m[[0, -1]].sum() + m[:, [0, -1]].sum()) for m in arr],
          "zmiana % (z zawinięciem)", [round(100 * (m ^ arr[(k + 1) % n]).sum() / max(1, m.sum())) for k, m in enumerate(arr)])

# --- podgląd: sala z trzema pułapkami (nasza w środku) i stworami; prawdziwy kadr gry
BG = Path("/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png")
game = Image.open(BG).convert("RGBA").crop((0, 0, 1400, 640))
MOB = game.crop((292, 318, 376, 426))
_g = np.asarray(MOB).astype(int)
MOB.putalpha(Image.fromarray((((_g[..., 0] > _g[..., 1] + 14) | (_g[..., 0] > 95)) * 255).astype(np.uint8)))
tile = np.asarray(game)[446:604, 272:436]                                       # czysty kawałek posadzki, odbity na boki
tile = np.concatenate([tile, tile[:, ::-1]] * 3, 1)[:, :840]
patch = Image.fromarray(np.concatenate([tile, tile[::-1]])[:210])
bg = Image.new("RGBA", (840, 360))
bg.paste(game.crop((560, 280, 1400, 640)), (0, 0))
bg.paste(patch, (0, 150))
TR = [("trap_v3_sin_archive", 220), ("trap_v3_mist_compressor", 420), ("trap_v3_seal_generator", 620)]
FY, MY = 296, 142                                                               # stopy pułapek, stopy stworów
MX = (190, 330, 470, 610)


def at(im, name, k, x, y, a=1.0, flip=False):
    f = FR[name][k]
    ax, ay = TAPES[name][2]
    if flip:
        f = f.transpose(Image.FLIP_LEFT_RIGHT)
    if a < 1:
        f = f.copy()
        f.putalpha(f.getchannel("A").point(lambda v: int(v * a)))
    im.alpha_composite(f, (x - ax, y - ay))


def scene(t):
    """t w s: cast 0–0,71, strefa od 0,25 do 3,4, wciąganie 3,3–4,0 (cast wstecz)."""
    im = bg.copy()
    k = np.floor(np.clip(min((t - .25) / .3, (3.6 - t) / .3), 0, 1) * 4) / 4
    if k > 0:
        for j, (_, x) in enumerate(TR):
            at(im, "fog", int(t * 7 + j * 5) % 12, x, FY, k, j % 2 == 1)
    back = int((t - 3.3) * 14)
    if t * 14 < 10:
        at(im, "cast", int(t * 14), 420, FY)
    if 0 <= back < 10:
        at(im, "cast", 9 - back, 420, FY)
    for x in MX:
        im.alpha_composite(MOB, (x - 40, MY - 106))
    for n, x in TR:
        im.alpha_composite(Image.open(OUT / f"{n}.png").convert("RGBA").resize((120, 120), Image.NEAREST), (x - 60, FY - 118))
    if k > 0:
        for j, x in enumerate(MX):
            at(im, "wisp", int(t * 8 + j * 3) % 10, x, MY, k, j % 2 == 1)
    return im


ts = [.01, .08, .15, .22, .29, .37, .52, .68, 1.2, 2.0, 3.4, 3.75]
sheet = Image.new("RGBA", (840 * 2, 360 * 6))
for n, t in enumerate(ts):
    sheet.paste(scene(t), (840 * (n % 2), 360 * (n // 2)))
sheet.convert("RGB").save(PRE / "podglad.png")
big = Image.new("RGBA", (1980, 1080))
for n, t in enumerate((.29, 2.0)):
    big.paste(scene(t).crop((290, 0, 620, 360)).resize((990, 1080), Image.NEAREST), (990 * n, 0))
big.convert("RGB").save(PRE / "podglad_x3.png")
gif = [scene(k / 14).convert("RGB") for k in range(60)]
gif[0].save(PRE / "podglad.gif", save_all=True, append_images=gif[1:], duration=71, loop=0)
tas = Image.new("RGBA", (1728, 416 + 336 + 104), (0x1b, 0x1a, 0x1d, 255))
for n, (y, per) in {"cast": (0, 5), "fog": (416, 6), "wisp": (752, 10)}.items():
    for k, f in enumerate(FR[n]):
        tas.alpha_composite(f, (f.width * (k % per), y + f.height * (k // per)))
tas.convert("RGB").save(PRE / "tasmy.png")
