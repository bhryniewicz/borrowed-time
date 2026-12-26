#!/usr/bin/env python3
"""pack.py <surowe> <katalog podglądu> <zrzut sali> – komórki 2×2, czerwienie i szarości z tokenów, taśmy, fx_fragment.json, podgląd."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

REPO = Path(__file__).resolve().parents[5]
RAW, PRE = Path(sys.argv[1]), Path(sys.argv[2])
OUT = REPO / "assets/sprites/v3/roj"
SS = 4                                                                     # px renderu na komórkę
TOK = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
       for t in json.loads((REPO / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}


def mix(a, b, t):
    return TOK[a] * (1 - t) + TOK[b] * t


# klasa: (progi, kolory, krycie)
RAMP = {1: ([.5], [TOK["void-deep"], TOK["scab-deep"]], 150),              # osmalona posadzka
        2: ([.12, .22, .33, .5, .68, .86, .97], [mix("panel", "scab-dark", .35), TOK["scab-dark"], TOK["scab"], TOK["blood"], mix("blood", "alarm", .45), TOK["alarm"],
                                                 mix("alarm", "bone", .35), mix("alarm", "bone", .75)], 255),
        3: ([.2, .36, .56, .78, .93], [TOK["scab"], TOK["blood"], mix("blood", "alarm", .5), TOK["alarm"], mix("alarm", "bone", .38), mix("alarm", "bone", .8)], 255),
        4: ([.34, .58, .8], [TOK["panel"], TOK["ash-light"], mix("ash-light", "steel-dark", .55), TOK["steel-dark"]], 160),
        5: ([], [mix("alarm", "bone", .5)], 255)}
# klatki, kl./s, kotwica, hit, still, warstwa, pętla
TAPES = {"cast": (10, 14, (132, 124), 4, 9, "mid", False), "ring": (12, 10, (132, 124), 0, 0, "mid", True),
         "end": (10, 12, (132, 124), 4, 9, "mid", False), "burn": (8, 10, (48, 80), 0, 0, "over", True)}
SIZE = {"cast": (264, 176), "ring": (264, 176), "end": (264, 176), "burn": (96, 96)}
FADE = [1, 1, 1, 1, 1, 1, 1, .8, .55, .3]                                  # ślad na końcu znika schodkami


def sh(a, dx, dy):
    o = np.zeros_like(a)
    h, w = a.shape
    o[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)] = a[max(0, -dy):h + min(0, -dy), max(0, -dx):w + min(0, -dx)]
    return o


def frame(name, idx, i):
    a = np.asarray(Image.open(RAW / f"f{idx}.png").convert("RGBA")).astype(float)
    h, w = a.shape[0] // SS, a.shape[1] // SS
    c = a.reshape(h, SS, w, SS, 4).swapaxes(1, 2).reshape(h, w, -1, 4)
    cl = np.where(c[..., 3] > 0, np.round(c[..., 1] / 51), 0)
    cnt = np.stack([(cl == k).sum(-1) for k in range(6)], -1)
    who = np.zeros((h, w), int)
    for k, need in ((1, 8), (2, 6), (4, 8), (3, 7), (5, 4)):                # kreska i ogień wygrywają z tłem
        who[cnt[..., k] >= need] = k
    # ogień i dym wspólnie: bierze większość
    both = (cnt[..., 3] >= 4) & (cnt[..., 4] > cnt[..., 3])
    who[both & (who != 5)] = 4
    px = np.zeros((h, w, 4))
    for k, (st, cols, al) in RAMP.items():
        m = who == k
        v = np.where(cl == k, c[..., 0], 0).sum(-1) / np.maximum(1, cnt[..., k]) / 255
        px[m, :3] = np.array(cols)[np.digitize(v, st)][m]
        px[m, 3] = al
    top = who == 3                                              # ciemny obrys tylko nad posadzką (na zewnątrz)
    edge = (who == 0) & (sh(top, 1, 0) | sh(top, -1, 0) | sh(top, 0, 1) | sh(top, 0, -1))
    px[edge] = [*TOK["void-deep"], 200]
    if name == "end":
        m = np.isin(who, (1, 2))
        px[m, 3] *= FADE[i]
        px[who == 4, 3] *= [1, 1, 1, 1, 1, 1, .95, .8, .6, .4][i]
        px[edge, 3] *= [1, 1, 1, 1, 1, 1, .9, .7, .4, 0][i]
    return Image.fromarray(np.round(px).astype(np.uint8)).resize((w * 2, h * 2), Image.NEAREST), who


FR, WHO, s = {}, {}, 0
for n, t in TAPES.items():
    got = [frame(n, s + i, i) for i in range(t[0])]
    FR[n], WHO[n] = [g[0] for g in got], [g[1] for g in got]
    s += t[0]
frag = {"_note": "Efekt umiejętności pułapki (scripts/ui/trap_abilities/cleansing_furnace.gd) · ROBOCZE. Kotwica cast/ring/end = środek kręgu na posadzce: x = center pułapki, "
        "y = stopy stworów przy niej (gdy nikogo: feet pułapki). cast → ring (pętla przez całą strefę) → end; burn: follow_victim w feet, dopóki trwa status burn.",
        "tapes": {}, "params": {}}
for n, (k, fps, anc, hit, still, layer, loop) in TAPES.items():
    w, h = FR[n][0].size
    im = Image.new("RGBA", (w * k, h))
    for i, f in enumerate(FR[n]):
        im.paste(f, (w * i, 0))
        a = np.asarray(f)[..., 3]
        if a[0].any() or a[-1].any() or a[:, 0].any() or a[:, -1].any():
            print("dotyka brzegu:", n, i)
    im.save(OUT / f"ability_cleansing_furnace_{n}.png", optimize=True)
    p = np.asarray(im).astype(int)
    p = p[p[..., 3] > 0]
    warm = ((p[:, 0] > p[:, 2] + 40) & (p[:, 1] > p[:, 2] + 25)).sum()
    print(n, im.size, (w, h), "złoto/żółcie px:", int(warm), "kolorów:", len(np.unique(p, axis=0)))
    frag["tapes"][n] = {"texture": f"res://assets/sprites/v3/roj/ability_cleansing_furnace_{n}.png", "frame_w": w, "frame_h": h, "frames": k, "fps": fps,
                        "anchor": list(anc), "hit_frame": hit, "still": still, "scale": 1, "layer": layer, "loop": loop, "filter": "nearest"}
(PRE / "fx_fragment.json").write_text(json.dumps(frag, ensure_ascii=False, indent=2) + "\n")
# kontrola: posadzka nieruchoma w pętli wszędzie, gdzie nie przechodzi ogień, dym ani zamierzona fala żaru
W = np.stack(WHO["ring"])
c = np.stack([np.asarray(f)[::2, ::2] for f in FR["ring"]]).astype(int)
stat = np.isin(W, (0, 1, 2)).all(0)
chg = (np.abs(c - c[:1]).sum(-1) > 0).any(0) & stat
print("ring: komórki posadzki odkryte cały czas:", int((stat & (W[0] > 0)).sum()), "zmienne (fala żaru, obrys):", int(chg.sum()),
      "w tym zmiana klasy:", int(((W != W[:1]).any(0) & stat).sum()))

# --- podgląd na sali --------------------------------------------------------------------------------------------
bg = Image.open(sys.argv[3]).convert("RGBA").crop((682, 260, 1322, 590))
P, FEET = (320, 236), 132
spr = lambda n, s: Image.open(OUT / f"{n}.png").convert("RGBA").resize((s, s), Image.NEAREST)
trap, nl, nr = spr("trap_v3_cleansing_furnace", 120), spr("trap_v3_salt_pump", 120), spr("trap_v3_resonance_cage", 120)
mobs = [Image.open(OUT / f"mob_{m}.png").convert("RGBA").crop((0, 0, 160, 160)) for m in ("hexer", "brute", "imp")]
FX = [(130, FEET), (286, FEET), (362, FEET)]


def put(im, n, i, pos):
    if 0 <= i < TAPES[n][0]:
        im.alpha_composite(FR[n][i], (int(round((pos[0] - TAPES[n][2][0]) / 2)) * 2, int(round((pos[1] - TAPES[n][2][1]) / 2)) * 2))


T1 = 10 / 14
TE = T1 + 2.4


def scene(t):
    im = bg.copy()
    for m, x in ((nl, P[0] - 200), (trap, P[0]), (nr, P[0] + 200)):
        im.alpha_composite(m, (x - 60, P[1] - 60))
    c0 = (P[0], FEET)
    if 0 <= t < T1: put(im, "cast", int(t * 14), c0)
    elif T1 <= t < TE: put(im, "ring", int((t - T1) * 10) % 12, c0)
    elif t >= TE: put(im, "end", int((t - TE) * 12), c0)
    for m, f in zip(mobs, FX):
        im.alpha_composite(m, (f[0] - 80, f[1] - 158 if f[1] >= 158 else 0), (0, 0 if f[1] >= 158 else 158 - f[1]))
    if t >= TE:
        for f in FX[1:]: put(im, "burn", int((t - TE) * 10) % 8, (f[0], f[1] + 2))
    return im


ts = [.02, .1, .17, .24, .3, .45, .75, 1.2, TE + .1, TE + .3, TE + .45, TE + .72]
sheet = Image.new("RGBA", (1920, 4 * 330))
for n, t in enumerate(ts):
    sheet.paste(scene(t), (640 * (n % 3), 330 * (n // 3)))
sheet.convert("RGB").save(PRE / "podglad.png")
big = Image.new("RGB", (2 * 870, 2 * 720))
for n, t in enumerate((.17, .3, 1.2, TE + .45)):
    big.paste(scene(t).crop((180, 0, 470, 240)).resize((870, 720), Image.NEAREST).convert("RGB"), (870 * (n % 2), 720 * (n // 2)))
big.save(PRE / "podglad_x3.png")
tas = Image.new("RGBA", (264 * 6, 176 * 6 + 96), (0x1b, 0x1a, 0x1d, 255))
y = 0
for n in TAPES:
    for i, f in enumerate(FR[n]):
        per = 6 if n != "burn" else 8
        tas.alpha_composite(f, (f.width * (i % per), y + f.height * (i // per)))
    y += f.height * -(-len(FR[n]) // per)
tas.convert("RGB").save(PRE / "tasmy.png")
gif = [scene(t / 14).convert("RGB") for t in range(0, int((TE + 1.6) * 14))]
gif[0].save(PRE / "podglad.gif", save_all=True, append_images=gif[1:], duration=71, loop=0)
