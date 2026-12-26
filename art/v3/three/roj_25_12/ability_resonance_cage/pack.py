#!/usr/bin/env python3
"""pack.py <surowe> <katalog podglądu> – komórki 6×6 → stopnie zieleni/stali z tokenów, obrys, ×2 → taśmy, fx_fragment.json, podgląd."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

REPO = Path(__file__).resolve().parents[5]
RAW, PRE = Path(sys.argv[1]), Path(sys.argv[2])
OUT = REPO / "assets/sprites/v3/roj"
SS = 6
TOK = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
       for t in json.loads((REPO / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
mix = lambda a, b, t: TOK[a] * (1 - t) + TOK[b] * t
GREEN = [mix("void", "grace-dark", .35), mix("void", "grace-dark", .62), mix("void", "grace-dark", .85), mix("grace-dark", "grace", .25), mix("grace-dark", "grace", .7), mix("grace", "bone", .18)]
RAMP = {1: [TOK["void"], TOK["panel"], TOK["ash-light"], mix("ash-light", "steel-dark", .7), mix("steel-dark", "steel", .4), TOK["steel"]],
        9: [TOK["void"], TOK["wall-seam"], TOK["panel"], mix("panel", "ash-light", .6), TOK["ash-light"], TOK["steel-dark"]],          # stal
        2: [TOK["void"], TOK["panel"], TOK["ash-light"], mix("ash-light", "steel-dark", .6), TOK["steel-dark"], TOK["steel"]],
        4: [mix("grace-dark", "grace", .3), mix("grace-dark", "grace", .7), TOK["grace"], mix("grace", "bone", .3), mix("grace", "bone", .55), mix("grace", "bone", .8)],
        6: GREEN,
        8: [TOK["scab-dark"], TOK["scab"], TOK["blood"], TOK["blood"], TOK["alarm"], mix("alarm", "bone", .5)]}               # kłódka
STEPS = np.array([.3, .46, .62, .77, .9])
# nazwa: (klatki, fps, kotwica, hit_frame, still, warstwa, pętla)
TAPES = {"grab": (9, 16, (84, 150), 3, 3, "over", False), "wisp": (8, 16, (32, 32), 0, 0, "over", True),
         "cell": (10, 10, (56, 80), 2, 0, "over", True), "open": (10, 14, (96, 102), 2, 3, "over", False)}

# strzępy dymu: próg wyjadania brzegu na klatkę
ERODE = {"grab": [.75, .6, .5, .42, .45, .4, .4, .45, .5], "wisp": [.4, .45, .5, .55, .55, .5, .45, .4],
         "open": [0, 0, .6, .5, .42, .42, .72, .98, 1.2, 1.38], "cell": [0] * 10}


def noise(h, w, seed, dy=0.):
    """szum 2 oktawy, smugi skośne; dy = przesunięcie w górę (komórki)"""
    y, x = np.mgrid[0:h, 0:w].astype(float)
    y += dy
    u, v = x * .8 + y * .45, y * .8 - x * .45
    o = np.zeros((h, w))
    for k, (s, a) in enumerate(((7, .62), (3.1, .38))):
        g = np.random.default_rng(seed + k).random((97, 97))
        p, q = u / s / 1.5, v / s
        i, j = np.floor(p).astype(int), np.floor(q).astype(int)
        f, e = p - i, q - j
        f, e = f * f * (3 - 2 * f), e * e * (3 - 2 * e)
        G = lambda b, c: g[(j + c) % 97, (i + b) % 97]
        o += a * ((G(0, 0) * (1 - f) + G(1, 0) * f) * (1 - e) + (G(0, 1) * (1 - f) + G(1, 1) * f) * e)
    return np.clip((o - .5) * 1.7 + .5, 0, 1)


def sh(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def frame(name, i):
    a = np.asarray(Image.open(RAW / f"{name}{i}.png").convert("RGBA")).astype(float) / 255
    h, w = a.shape[0] // SS, a.shape[1] // SS
    c = a.reshape(h, SS, w, SS, 4).swapaxes(1, 2).reshape(h, w, -1, 4)
    kind = np.where(c[..., 3] > .5, np.round(c[..., 0] * 25.5), 0).astype(int)
    part = np.stack([(kind == k).mean(-1) * (1.5 if k in (1, 2) else 1.25 if k in (5, 7) else 1) for k in range(10)], -1)   # pręty i oczy nie giną
    part[..., 0] *= .9
    who = part.argmax(-1)
    lum, z = np.zeros((h, w)), np.full((h, w), -99.)
    for y, x in zip(*np.nonzero(who)):
        m = kind[y, x] == who[y, x]
        lum[y, x], z[y, x] = c[y, x, m, 1].mean(), c[y, x, m, 2].mean() * 160
    # dym: brzeg wyjedzony szumem, cieniowanie formy + smugi zamiast pojedynczych kul
    sm, n = who == 6, noise(h, w, 25, i * 2.2)
    dist, cur = np.zeros((h, w)), who > 0
    for _ in range(9):
        dist += cur
        cur = cur & sh(cur, 1, 0, False) & sh(cur, -1, 0, False) & sh(cur, 0, 1, False) & sh(cur, 0, -1, False)
    who[sm & (np.minimum(dist, 9) / 9 * .55 + n * .9 < ERODE[name][i])] = 0
    acc, cnt = np.zeros((h, w)), np.zeros((h, w))
    for dy in range(-3, 4):
        for dx in range(-3, 4):
            acc += sh(lum * sm, dx, dy); cnt += sh(sm.astype(float), dx, dy)
    form = np.where(sm, acc / np.maximum(cnt, 1), lum)
    lum = np.where(sm, form * .75 + lum * .25 + (n - .5) * .62 - .04, lum)
    # sierotki
    solid = who > 0
    near = sum(sh(solid.astype(int), dx, dy) for dy in (-1, 0, 1) for dx in (-1, 0, 1)) - solid
    who[(who == 6) & (near <= 2)] = 0
    solid = who > 0
    v = lum.copy()
    for dx, dy in ((1, 0), (0, 1), (-1, 0), (0, -1)):                        # zagłębienia między kłębami i za prętami
        d = sh(z, dx, dy, -99) - z
        v -= np.where((d > 1.5) & (who == 4), .1, 0)
    rgb = np.zeros((h, w, 3))
    lv = np.digitize(v, STEPS)
    for k, ramp in RAMP.items():
        rgb[who == k] = np.array(ramp)[lv[who == k]]
    yy, xx = np.mgrid[0:h, 0:w]
    # wnętrze celi: poświata jaśniejsza ku środkowi i u dołu, trzy schodki
    ax, ay = TAPES[name][2]
    g = np.hypot((xx - ax / 2) / 13, (yy - ay / 2 + 1) / 17)
    inn = np.digitize(g, [.5, .8])
    rgb[who == 3] = np.array([mix("void", "grace-dark", .62), mix("void", "grace-dark", .42), mix("void-deep", "grace-dark", .22)])[inn[who == 3]]
    rgb[who == 5] = TOK["void-deep"]
    rgb[who == 7] = TOK["bone"]
    # jasny brzeg dymu od światła
    rim = (who == 6) & (~sh(solid, 0, 1, False) | ~sh(solid, 1, 0, False)) & (lum > .6) & (n > .5)
    rgb[rim] = mix("grace", "bone", .55)
    # obrys dookoła wszystkiego
    edge = ~solid & (sh(solid, 1, 0, False) | sh(solid, -1, 0, False) | sh(solid, 0, 1, False) | sh(solid, 0, -1, False))
    px = np.zeros((h, w, 4), np.uint8)
    px[solid, :3] = np.round(rgb[solid]); px[solid, 3] = 255
    if name != "wisp":                                                     # kopie smugi mają się zlewać
        px[edge] = [*TOK["void"].astype(int), 255]                                # ciemny obrys także w dziurach dymu
    return Image.fromarray(px).resize((w * 2, h * 2), Image.NEAREST)


FR = {n: [frame(n, i) for i in range(t[0])] for n, t in TAPES.items()}
frag = {"_note": "Efekt umiejętności pułapki (scripts/ui/trap_abilities/resonance_cage.gd) · ROBOCZE. grab: w `feet` stwora (wstecz = powrót); "
        "wisp: ctx.fly z piersi do `center`, wisp_n kopii co wisp_gap_s = smuga (odstęp kopii najwyżej ok. 24 px: przy dalekim stworze zmniejsz wisp_gap_s i daj więcej kopii); open: w `center` (wstecz = zamykanie celi); cell: pętla w `center` przez cały areszt.",
        "tapes": {}, "params": {"wisp_n": 8, "wisp_gap_s": 0.03, "wisp_s": 0.35, "wisp_from_feet_y": 66, "close_delay_s": 0.4, "wisp_delay_s": 0.5, "cell_delay_s": 1.11, "back_wisp_delay_s": 0.28, "back_grab_delay_s": 0.5}}
for n, (k, fps, anc, hit, still, layer, loop) in TAPES.items():
    w, h = FR[n][0].size
    im = Image.new("RGBA", (w * k, h))
    for i, f in enumerate(FR[n]):
        im.paste(f, (w * i, 0))
        a = np.asarray(f)[..., 3]
        if a[0].any() or a[-1].any() or a[:, 0].any() or a[:, -1].any():
            print("dotyka brzegu:", n, i)
    im.save(OUT / f"ability_resonance_cage_{n}.png", optimize=True)
    p = np.asarray(im).astype(int); p = p[p[..., 3] > 0]
    gold = min(np.abs(p[:, :3] - TOK[g]).sum(1).min() for g in ("gold", "gold-dark"))
    warm = ((p[:, 0] > p[:, 2] + 40) & (p[:, 1] > p[:, 2] + 25)).sum()       # żółcie/brązy
    print(n, im.size, (w, h), "złoto/żółcie px:", warm, "min. odległość od gold:", int(gold))
    frag["tapes"][n] = {"texture": f"res://assets/sprites/v3/roj/ability_resonance_cage_{n}.png", "frame_w": w, "frame_h": h, "frames": k, "fps": fps,
                        "anchor": list(anc), "hit_frame": hit, "still": still, "scale": 1, "layer": layer, "loop": loop, "filter": "nearest"}
(PRE / "fx_fragment.json").write_text(json.dumps(frag, ensure_ascii=False, indent=2) + "\n")
# kontrola: stal celi nieruchoma w pętli
c = np.stack([np.asarray(f) for f in FR["cell"]]).astype(int)
chg = np.abs(c - c[:1]).sum(-1).any(0)
print("cell: zmienne wiersze", np.flatnonzero(chg.any(1))[[0, -1]], "kolumny", np.flatnonzero(chg.any(0))[[0, -1]])
print("cell0 = open0 (px różnicy):", int((np.abs(c[0] - np.asarray(FR["open"][0].crop((40, 22, 152, 166))).astype(int)).sum(-1) > 0).sum()))

# --- podgląd na sali --------------------------------------------------------------------------------------------
bg = Image.open(sys.argv[3]).convert("RGBA").crop((682, 260, 1322, 590))
P = (430, 236)                                                               # center pułapki
F = [(110, 132), (250, 132), (390, 132)]
trap = lambda s: s.convert("RGBA").resize((120, 120), Image.NEAREST)
idle, work = (Image.open(OUT / f"trap_v3_resonance_cage{s}.png") for s in ("", "_work"))
nb = trap(Image.open(OUT / "trap_v3_salt_pump.png"))
mobs = [Image.open(OUT / f"mob_{m}.png").convert("RGBA").crop((0, 0, 160, 160)) for m in ("hexer", "brute", "imp")]
V = 1                                                                        # zabierany: brute


def put(im, name, i, pos, back=False):
    if 0 <= i < TAPES[name][0]:
        f = FR[name][TAPES[name][0] - 1 - i if back else i]
        ax, ay = TAPES[name][2]
        im.alpha_composite(f, (int(round((pos[0] - ax) / 2)) * 2, int(round((pos[1] - ay) / 2)) * 2))


def scene(t):
    """t w sekundach; wciąganie 0–1,3 s, areszt do 3,3 s (w grze 6 s), powrót"""
    im = bg.copy()
    T0, TR = 1.15, 3.2
    for k, m in enumerate(mobs):
        if k != V or t < 3 / 16 or t > TR + .5 + 5 / 16:
            im.alpha_composite(m, (F[k][0] - 80, F[k][1] - 158))
    im.alpha_composite(nb, (P[0] - 200 - 60, P[1] - 60)); im.alpha_composite(trap(idle), (P[0] - 60, P[1] - 60))
    chest = (F[V][0], F[V][1] - 66)
    if 0 <= t: put(im, "grab", int(t * 16), F[V])
    def fly(a, b, t0):
        for j in range(7, -1, -1):
            u = (t - t0 - j * .03) / .35
            if 0 <= u < 1:
                put(im, "wisp", int(u * .35 * 16) % 8, (a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u))
    if .4 <= t < T0: put(im, "open", int((t - .4) * 14), P, True)
    fly(chest, (P[0], P[1] - 6), 8 / 16)
    if T0 - .04 <= t < TR: put(im, "cell", int((t - T0 + .04) * 10) % 10, P)
    if t >= TR: put(im, "open", int((t - TR) * 14), P)
    fly((P[0], P[1] - 6), chest, TR + .28)
    if t >= TR + .5: put(im, "grab", int((t - TR - .5) * 16), F[V], True)
    return im


ts = [.05, .2, .33, .45, .62, .74, .9, 1.05, 1.32, 1.82, 3.3, 3.4, 3.62, 3.76, 3.9, 4.12]
sheet = Image.new("RGBA", (4 * 640, 4 * 330))
for n, t in enumerate(ts):
    sheet.paste(scene(t), (640 * (n % 4), 330 * (n // 4)))
sheet.crop((0, 0, 2560, 1320)).convert("RGB").save(PRE / "podglad.png")
big = Image.new("RGB", (3 * 660, 2 * 720))
for n, t in enumerate((.33, .74, 1.32, 1.82, 3.4, 3.62)):
    q = scene(t).crop((190, 0, 520, 330) if n in (1,) else (320, 90, 540, 330) if n != 0 else (140, 0, 360, 240))
    s = 3 if n != 1 else 2
    big.paste(q.resize((q.width * s, q.height * s), Image.NEAREST).convert("RGB"), (660 * (n % 3), 720 * (n // 3)))
big.save(PRE / "podglad_x3.png")
tw = 1920
tas = Image.new("RGBA", (tw, 176 + 64 + 144 + 176), (0x1b, 0x1a, 0x1d, 255)); y = 0
for n in TAPES:
    for i, f in enumerate(FR[n]):
        tas.alpha_composite(f, (f.width * i, y))
    y += FR[n][0].height
tas.convert("RGB").save(PRE / "tasmy.png")
gif = [scene(t / 15).convert("RGB") for t in range(0, 68)]
gif[0].save(PRE / "podglad.gif", save_all=True, append_images=gif[1:], duration=67, loop=0)
