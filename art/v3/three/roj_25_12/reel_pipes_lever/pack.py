#!/usr/bin/env python3
"""pack.py <raw> – warstwy z three.js → nakładki PNG 519×1080 (komórka 2 px) na bitewny panel automatu."""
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
W, H, X0 = 260, 540, 185                      # komórki panelu; lewy brzeg kadru renderu
G1, G2, G3 = mix("ash-light", "bone-shade", .22), mix("ash-light", "bone-shade", .5), mix("ash-light", "bone-shade", .8)
STEEL = [TOK["void-deep"], TOK["void-2"], TOK["panel"], TOK["ash-light"], G1, G2, G3]
RED = [TOK["scab-deep"], TOK["scab-dark"], TOK["scab"], TOK["blood"], TOK["blood"], TOK["alarm"], TOK["bone-shade"]]
CUT = {1: (.10, .30, .50, .70, .86, .955), 2: (.08, .24, .44, .63, .80, .93), 3: (.05, .15, .3, .45, .6, .8),
       4: (.10, .22, .42, .62, .78, .97), 6: (.05, .12, .22, .35, .5, .72), 8: (.10, .28, .50, .70, .85, .95)}
Y, X = np.mgrid[0:H, 0:W]
PX, PY = X * 2 + 1, Y * 2 + 1                 # środek komórki w px panelu
rng = np.random.default_rng(7)
NOISE = rng.normal(0, .035, (H, W)) + np.kron(rng.normal(0, .03, (H // 4, W // 4)), np.ones((4, 4)))


def layer(name):
    i = np.asarray(Image.open(RAW / f"{name}_id.png")).astype(int)
    n = np.asarray(Image.open(RAW / f"{name}_nrm.png")).astype(float)
    k = 8
    h, w = i.shape[0] // k, i.shape[1] // k
    cut = lambda a: a.reshape(h, k, w, k, -1).swapaxes(1, 2).reshape(h, w, k * k, -1)
    part = np.where(cut(i)[..., 3] > 128, np.rint(cut(i)[..., 0] / 20), 0).astype(int)
    cnt = np.stack([(part == p).sum(2) for p in range(9)], -1)
    cnt[..., 4] = cnt[..., 4] * 1.5           # cienkie ramiona koła nie giną
    pid = np.where(cnt[..., 0] > k * k * .55, 0, cnt[..., 1:].argmax(-1) + 1)
    sel = part == pid[..., None]
    nn = (cut(n)[..., :3] / 127.5 - 1) * sel[..., None]
    nn = nn.sum(2) / np.maximum(1e-6, np.linalg.norm(nn.sum(2), axis=-1, keepdims=True))
    P = np.zeros((H, W), int); L = np.zeros((H, W))
    lum = np.clip(nn @ np.array([-.60, .52, .61]), 0, 1)
    P[:, X0:] = pid[:H, :W - X0]
    L[:, X0:] = lum[:H, :W - X0]
    return P, L


def paint(P, L):
    c = np.zeros((H, W, 3), int)
    v = L + NOISE
    for p, cut in CUT.items():
        ramp = np.array(RED if p == 4 else STEEL)
        c[P == p] = ramp[np.searchsorted(cut, v[P == p])]
    c[P == 7] = TOK["void-deep"]
    return c


LAY = {n: layer(n) for n in ["main", "top", "whistle", "act", "rod"] + [f"wheel{i}" for i in range(6)]}
COL = {n: paint(*v) for n, v in LAY.items()}
# rzeczy bliżej widza niż pion: krąg, gałka i obudowa wajchy, półki i świece
FRONT = (np.hypot(PX - 259, PY - 405) < 252) & (PY < 520)
FRONT |= np.hypot(PX - 491, PY - 408) < 20
FRONT |= (PX < 511) & (PY > 199) & (PY < 217)
FRONT |= (PX < 499) & (PY > 216) & (PY < 232)
FRONT |= (PX < 498) & (PY > 120) & (PY < 200)
FRONT |= (PX < 498) & (PY > 488) & (PY < 594) & ~((PX > 494) & (np.abs(PY - 541) < 13))
FRONT |= np.hypot(PX - 259, PY - 405) < 250
FRONT |= ((PX < 425) & (PY > 711)) | ((PX < 418) & (PY > 676))   # waluty i stawki
KEEP = PY < 812                               # przewód wchodzi w płytę ołtarza
BUBBLE = [(505, 0), (511, 21), (507, 38)]


def shift(a, dx, dy):
    b = np.zeros_like(a)
    b[max(0, dy):H + min(0, dy), max(0, dx):W + min(0, dx)] = a[max(0, -dy):H - max(0, dy), max(0, -dx):W - max(0, dx)]
    return b


def puffs(rgba, src, t, size, n=4):
    """Kłębki pary: (x, y) wylot, kierunek, faza t 0..1, zapętlone; kratka 2 px, dither na brzegu."""
    (x, y), (vx, vy) = src
    for k in range(n):
        u = (t + k / n) % 1
        r = size * (.35 + .75 * u)
        cx, cy = x + vx * u + 4 * np.sin(u * 7 + k * 2), y + vy * u
        d = np.hypot(PX - cx, (PY - cy) * 1.1) / r
        fade = 1 - u
        core = (d < .62) & ((fade > .4) | ((X + Y) % 2 == 0))
        rim = (d < 1) & ~core & ((X + Y) % 2 == 0) & (fade > .2)
        lit = core & ((PX - cx) + (PY - cy) < -r * .25) & (fade > .5)
        for m, col, a in ((rim, TOK["ash-light"], 255), (core, G1, 255), (lit, G2, 255)):
            rgba[m & (rgba[..., 3] < 255)] = (*col, a)


def frame(main=0, top=0, act=0, whistle=0, wheel=0, fill=1.0, steam=1.0, t=0.0, rod=True, pulse=0):
    """Pozy w komórkach: main – pion w prawo za krawędź, top – poziom w prawo, act – siłownik w dół za ołtarz."""
    P = np.zeros((H, W), int); C = np.zeros((H, W, 3), int)

    def put(n, dx=0, dy=0, clip=None):
        p, c = shift(LAY[n][0], dx, dy), shift(COL[n], dx, dy)
        m = p > 0
        if clip is not None:
            m &= clip
        P[m] = p[m]; C[m] = c[m]
    put("top", top, 0, PX < 490)
    if whistle < 24:
        put("whistle", top, whistle, (PY < 76) & (PX < 490))
    put(f"wheel{wheel}", top, 0, PX < 478)
    # wnętrze koła w cieniu, żeby ramiona były czytelne
    hub = (np.hypot(PX - 428 - top * 2, PY - 84) < 11) & (P != 4) & (P != 3) & (P > 0) & (PX < 478)
    C[hub] = (C[hub] * .4 + np.array(TOK["void"]) * .5).astype(int)
    put("main", main)
    P[FRONT] = 0
    put("act", 0, act, KEEP & ~FRONT)
    if rod:
        put("rod", 0, 0, (PY > 590) & (P == 0))
    # szkło wziernika: ektoplazma do poziomu `fill`
    gl = P == 5
    if gl.any():
        x = PX - 508 - main * 2
        y1, y0 = 326, 262
        lvl = y1 - (y1 - y0) * .84 * fill
        liq = gl & (PY > lvl)
        C[gl] = TOK["void-deep"]
        C[liq] = TOK["grace-dark"]
        C[liq] = mix("grace-dark", "grace", .45)
        C[liq & (np.abs(x + .5) < 3.4)] = TOK["grace"]
        C[liq & (x > 4)] = TOK["grace-dark"]
        C[liq & (PY < lvl + 2)] = mix("grace", "bone", .5)
        for bx, off in BUBBLE:
            by = y1 - 6 - (off + t * 54) % 54
            C[liq & (np.abs(PX - main * 2 - bx) <= 1) & (np.abs(PY - by) <= 1) & (PY > lvl + 3)] = mix("grace", "bone", .6)
        C[gl & (x > -6) & (x < -3) & (PY < y0 + 40)] = TOK["bone-shade"]
        C[gl & (x > 4)] = TOK["grace-dark"] if fill > .5 else TOK["panel"]
    on = P > 0
    # tłumienie w zieleni/cieniu: pion tuż za kręgiem ciemniejszy
    near = on & (np.hypot(PX - 259, PY - 405) < 258) & (PY > 180) & (PY < 520) & (PX > 480)
    C[near] = (C[near] * .55 + np.array(TOK["void"]) * .45).astype(int)
    pad = np.pad(on, 1)
    edge = (pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]) & ~on & ~FRONT & KEEP
    solid = on | edge
    sh = np.zeros_like(on)
    for d in range(1, 5):
        sh |= shift(solid, min(d, 3), d)
    sh &= ~solid & ~FRONT & KEEP
    # świece dolne i menu bez cienia
    sh &= ~((PX > 444) & (PY > 590) & (PY < 666)) & (np.hypot(PX - 487, PY - 34) > 21)
    a = np.zeros((H, W, 4), np.uint8)
    a[sh] = (*TOK["ink"], 120)
    a[edge] = (*TOK["void-deep"], 255)
    a[on, :3] = C[on]; a[on, 3] = 255
    if steam > 0:
        s = np.zeros_like(a)
        puffs(s, ((416, 50), (-8 * steam, -44 * steam)), t, 12 * steam, 5)
        puffs(s, ((510, 580), (4, 14 * steam)), (t + .5) % 1, 4.5 * steam)
        s[(np.hypot(PX - 487, PY - 34) < 22) | ((PY > 594) & (PX < 516))] = 0
        m = (s[..., 3] > 0) & (a[..., 3] < 255)
        a[m] = s[m]
    return Image.fromarray(a).resize((W * 2, H * 2), Image.NEAREST).crop((0, 0, 519, 1080))


def strip(fr):
    s = Image.new("RGBA", (519 * len(fr), 1080))
    for i, f in enumerate(fr):
        s.paste(f, (519 * i, 0))
    return s


if __name__ == "__main__":
    loop = [frame(wheel=i, t=i / 6 * .25 * 4 % 1) for i in range(6)]
    enter = [frame(main=12, top=70, act=110, whistle=24, fill=0, steam=0, rod=False),
             frame(main=6, top=70, act=80, whistle=24, fill=0, steam=0, rod=False),
             frame(main=0, top=48, act=42, whistle=24, fill=0, steam=0, rod=False, wheel=2),
             frame(main=0, top=18, act=12, whistle=24, fill=.12, steam=0, wheel=3),
             frame(top=0, act=0, whistle=18, fill=.35, steam=0, wheel=4),
             frame(whistle=4, fill=.65, steam=0, wheel=5),
             frame(fill=.9, steam=.55, wheel=1, t=.8), loop[0]]
    N = "reel_pipes_lever"
    loop[0].save(OUT / f"{N}_battle.png", optimize=True)
    Image.new("RGBA", (519, 1080)).save(OUT / f"{N}_calm.png", optimize=True)
    strip(enter).save(OUT / f"{N}_in.png", optimize=True)
    strip(loop).save(OUT / f"{N}_loop.png", optimize=True)
    b = np.asarray(loop[0])[..., 3]
    print("pełne piksele %.2f%%, z cieniem %.2f%%" % ((b == 255).mean() * 100, (b > 0).mean() * 100))
