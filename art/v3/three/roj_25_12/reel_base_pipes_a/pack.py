#!/usr/bin/env python3
"""pack.py <raw> – warstwy z three.js → nakładki PNG 519×1080 (komórka 2 px) na ZWYKŁY kamienny panel automatu."""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
RAW = Path(sys.argv[1])
TOK = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
       for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
mix = lambda a, b, k: tuple(round(p + (q - p) * k) for p, q in zip(TOK[a], TOK[b]))
W, H = 260, 540                               # komórki panelu
S1, S2 = mix("ash-light", "steel-dark", .45), mix("steel-dark", "steel", .45)
STEEL = [TOK["void-deep"], TOK["void-2"], TOK["panel"], TOK["ash-light"], S1, TOK["steel-dark"], S2]
CAST = [TOK["void-deep"], TOK["void-2"], TOK["wall-seam"], TOK["panel"], TOK["ash-light"], S1, TOK["steel-dark"]]
RED = [TOK["scab-deep"], TOK["scab-dark"], TOK["scab"], mix("scab", "blood", .5), TOK["blood"], TOK["blood"], TOK["alarm"]]
CUT = {1: (.10, .30, .50, .72, .87, .965), 2: (.12, .32, .55, .77, .90, .965), 3: (.05, .15, .3, .45, .6, .8),
       4: (.10, .22, .40, .55, .72, .955), 6: (.05, .12, .25, .42, .62, .85), 8: (.08, .22, .40, .61, .80, .93)}
Y, X = np.mgrid[0:H, 0:W]
PX, PY = X * 2 + 1, Y * 2 + 1                 # środek komórki w px panelu
rng = np.random.default_rng(11)
NOISE = rng.normal(0, .012, (H, W)) + np.kron(rng.normal(0, .03, (H // 4, W // 4)), np.ones((4, 4)))


def layer(name):
    i = np.asarray(Image.open(RAW / f"{name}_id.png")).astype(int)
    n = np.asarray(Image.open(RAW / f"{name}_nrm.png")).astype(float)
    k = 8
    cut = lambda a: a.reshape(H, k, W, k, -1).swapaxes(1, 2).reshape(H, W, k * k, -1)
    ci = cut(i)
    part = np.where(ci[..., 3] > 128, np.rint(ci[..., 0] / 20), 0).astype(int)
    cnt = np.stack([(part == p).sum(2) for p in range(9)], -1)
    cnt[..., 4] = cnt[..., 4] * 1.5           # cienkie ramiona koła nie giną
    pid = np.where(cnt[..., 0] > k * k * .55, 0, cnt[..., 1:].argmax(-1) + 1)
    sel = part == pid[..., None]
    nn = ((cut(n)[..., :3] / 127.5 - 1) * sel[..., None]).sum(2)
    nn /= np.maximum(1e-6, np.linalg.norm(nn, axis=-1, keepdims=True))
    return pid, np.clip(nn @ np.array([-.56, .50, .66]), 0, 1)


def paint(P, L):
    c = np.zeros((H, W, 3), int)
    v = L + NOISE
    for p, cut in CUT.items():
        ramp = np.array(RED if p == 4 else CAST if p == 8 else STEEL)
        c[P == p] = ramp[np.searchsorted(cut, v[P == p])]
    return c


LAY = {n: layer(n) for n in ["riser", "feed", "small"] + [f"wheel{i}" for i in range(6)]}
COL = {n: paint(*v) for n, v in LAY.items()}
VX, VY, FY = 494, 164, 592
# obudowa wajchy jest wtopiona w ramę panelu i stoi PRZED rurą (drążek i gałka to osobne węzły – ich nie wycinamy)
FRONT = (PX > 420) & (PX < 480) & (PY > 492) & (PY < 578)
FRONT |= PY < 58                              # przycisk menu
BUBBLE = [(490, 0), (497, 17), (493, 30)]


def shift(a, dx, dy):
    b = np.zeros_like(a)
    b[max(0, dy):H + min(0, dy), max(0, dx):W + min(0, dx)] = a[max(0, -dy):H - max(0, dy), max(0, -dx):W - max(0, dx)]
    return b


def puffs(rgba, src, t, size, n=4):
    """Kłębki pary: wylot, kierunek, faza t 0..1, zapętlone; dither na brzegu."""
    (x, y), (vx, vy) = src
    for k in range(n):
        u = (t + k / n) % 1
        r = size * (.35 + .75 * u)
        cx, cy = x + vx * u + 2.5 * np.sin(u * 7 + k * 2), y + vy * u
        d = np.hypot(PX - cx, (PY - cy) * 1.1) / r
        fade = 1 - u
        core = (d < .62) & ((fade > .4) | ((X + Y) % 2 == 0))
        rim = (d < 1) & ~core & ((X + Y) % 2 == 0) & (fade > .2)
        lit = core & ((PX - cx) + (PY - cy) < -r * .25) & (fade > .5)
        for m, col in ((rim, TOK["ash-light"]), (core, S1), (lit, TOK["steel-dark"])):
            rgba[m] = (*col, 255)


def frame(wheel=0, steam=0.0, t=0.0, bub=0.0):
    P = np.zeros((H, W), int); C = np.zeros((H, W, 3), int)

    def put(n):
        p = LAY[n][0]; m = p > 0
        P[m] = p[m]; C[m] = COL[n][m]
    put("feed"); put("riser")
    for (cx, cy, r), n in (((VX, VY, 17), f"wheel{wheel}"), ((412, FY - 1, 11), "small")):
        w = LAY[n][0] > 0                     # cień koła na korpusie zaworu
        sh = (shift(w, 1, 1) | shift(w, 1, 2)) & (P > 0)
        C[sh] = (C[sh] * .45 + np.array(TOK["void"]) * .5).astype(int)
        inn = (np.hypot(PX - cx, PY - cy) < r - 4) & (P > 0) & ~w
        C[inn] = (C[inn] * .6 + np.array(TOK["void"]) * .4).astype(int)
        put(n)
    fit = (P == 2) | (P == 8)                 # linia cienia rury przy każdej kształtce
    ln = (P == 1) & (shift(fit, 0, 1) | shift(fit, 1, 0) | shift(fit, 0, -1) | shift(fit, -1, 0))
    C[ln] = (C[ln] * .3 + np.array(TOK["void"]) * .7).astype(int)
    P[FRONT] = 0
    gl = P == 5                               # wziernik: przygaszona ektoplazma, żeby nie konkurowała z bębnami
    y0, y1, x = 290, 334, PX - VX
    liq = gl & (PY > 304)
    C[gl] = TOK["void-deep"]
    C[liq] = mix("grace-dark", "void", .25)
    C[liq & (x > -5) & (x < 3)] = TOK["grace-dark"]
    C[liq & (PY < 306)] = TOK["grace"]
    for bx, off in BUBBLE:
        by = y1 - (off + bub * 28) % 28 if off else y1 - 4 - (bub * 28) % 28
        C[liq & (np.abs(PX - bx) <= 1) & (np.abs(PY - by) <= 1) & (PY > 306)] = TOK["grace"]
    C[gl & (x > -7) & (x < -4) & (PY > y0 + 2) & (PY < y1 - 8)] = TOK["steel"]
    C[gl & (x > 6)] = mix("grace-dark", "void", .55)
    on = P > 0
    pad = np.pad(on, 1)
    edge = (pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]) & ~on & ~FRONT
    solid = on | edge
    sh = np.zeros_like(on)
    for d in range(1, 4):
        sh |= shift(solid, d, d)
    sh &= ~solid & ~FRONT
    sh &= ~((PY > 610) & (PX > 156) & (PX < 364))   # licznik bez cienia
    a = np.zeros((H, W, 4), np.uint8)
    a[sh] = (*TOK["ink"], 120)
    a[edge] = (*TOK["void-deep"], 255)
    a[on, :3] = C[on]; a[on, 3] = 255
    if steam:
        puffs(a, ((507, 232), (5, -40)), t, 10 * steam, 4)
    return Image.fromarray(a).resize((W * 2, H * 2), Image.NEAREST).crop((0, 0, 519, 1080))


def strip(fr):
    s = Image.new("RGBA", (519 * len(fr), 1080))
    for i, f in enumerate(fr):
        s.paste(f, (519 * i, 0))
    return s


if __name__ == "__main__":
    N = "reel_base_pipes_a"
    base = frame()
    base.save(OUT / f"{N}.png", optimize=True)
    strip([frame(i, 1, i / 6, i / 6) for i in range(6)]).save(OUT / f"{N}_spin.png", optimize=True)
    strip([frame(bub=i / 4) for i in range(4)]).save(OUT / f"{N}_idle.png", optimize=True)
    b = np.asarray(base)[..., 3]
    print("pełne piksele %.2f%%, z cieniem %.2f%%" % ((b == 255).mean() * 100, (b > 0).mean() * 100))
