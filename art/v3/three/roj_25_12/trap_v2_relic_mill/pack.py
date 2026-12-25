#!/usr/bin/env python3
"""python3 pack.py <katalog renderu> <katalog podglądu> – render → sprite + taśmy (240×240, komórka 2 px = 1 px w grze)."""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, zoom

ROOT = Path(__file__).resolve().parents[5]
SCR = Path("/tmp/claude-0/s/944135267093/scratchpad")
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
def C(s):
    """'token' albo 'token+token' = ton w połowie drogi."""
    v = [np.array([int(TOK[k][i:i + 2], 16) for i in (1, 3, 5)], float) for k in s.split("+")]
    return sum(v) / len(v)
N, S, HIT, NAME = 120, 6, 5, "trap_v2_relic_mill"
RAMP = {
    "iron": "iron-shadow void void-2 wall-seam panel panel+ash-light ash-light",
    "iron_l": "void void-2 wall-seam panel ash-light ash-light ash-light+flesh-dark",
    "stone_d": "void void-2 wall-seam panel panel+ash-light ash-light",
    "stone": "void void-2 wall-seam panel ash-light ash-light+flesh-dark",
    "stone_l": "void-2 wall-seam panel ash-light ash-light ash-light+ash-light+flesh-dark ash-light+flesh-dark flesh-dark",
    "groove": "void-deep iron-shadow void",
    "brass": "void+gold-dark panel+gold-dark gold-dark gold-dark gold-dark+gold gold gold",
    "wood": "scab-deep scab-deep+void-2 scab-dark+panel scab-dark+panel scab-dark+ash-light",
    "cloth": "scab-dark scab-dark+scab scab scab scab+blood blood",
    "enamel": "scab-dark scab scab scab+blood blood blood blood+alarm",
    "zone": "blood alarm", "cross": "flesh-dark flesh bone-shade", "mark": "flesh bone-shade bone",
    "powder": "flesh flesh bone-shade bone-shade bone", "stream": "bone-shade bone bone", "salt": "flesh flesh bone-shade bone",
    "herb": "grace-dark grace-dark grace-dark+grace grace", "bone": "flesh bone-shade bone bone", "dial": "bone-shade bone bone",
    "glow": "blood blood alarm alarm", "ember": "scab blood alarm alarm",
}
ROUGH = {"stone_l": .18, "stone": .16, "stone_d": .13, "iron": .06, "iron_l": .05, "brass": .06, "wood": .08, "powder": .12, "salt": .14, "herb": .2, "cloth": .06, "enamel": .05}
BAYER = np.array([[0, 2], [3, 1]]) / 4 - .375
DIRS = ((1, 0), (-1, 0), (0, 1), (0, -1))
yy, xx = np.mgrid[0:N, 0:N]


def noise(seed, k):
    a = np.random.default_rng(seed).random((N // k + 2, N // k + 2))
    return zoom(a, k, order=1)[:N, :N] - .5


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    o[max(dy, 0):N + min(dy, 0), max(dx, 0):N + min(dx, 0)] = a[max(-dy, 0):N + min(-dy, 0), max(-dx, 0):N + min(-dx, 0)]
    return o


CACHE = {}
def cells(raw, tag):
    if tag in CACHE: return CACHE[tag]
    get = lambda k: np.asarray(Image.open(raw / f"{k}_{tag}.png").convert("RGBA")).astype(float).reshape(N, S, N, S, 4).swapaxes(1, 2).reshape(N, N, S * S, 4)
    i, l, r = get("id"), get("lit"), get("red")
    part, z, lum, red = np.zeros((N, N), int), np.ones((N, N)), np.zeros((N, N)), np.zeros((N, N))
    for y in range(N):
        for x in range(N):
            v, c = np.unique(np.where(i[y, x, :, 3] > 128, i[y, x, :, 0], 0).astype(int), return_counts=True)
            if v[0] == 0:
                if c[0] > S * S * .5: continue
                v, c = v[1:], c[1:]
            p = v[c.argmax()]; m = i[y, x, :, 0].astype(int) == p
            part[y, x] = p; z[y, x] = (i[y, x, m, 1] + i[y, x, m, 2] / 255).mean() / 255
            lum[y, x], red[y, x] = l[y, x, m, 0].mean() / 255, r[y, x, m, 0].mean() / 255
    CACHE[tag] = dict(part=part, z=z, lum=lum, red=red); return CACHE[tag]


def puffs(im, spots, seed):
    """Pył: (cx, cy, rx, ry, siła); trzy tony, szum wędruje razem z kłębem."""
    n = gaussian_filter(np.random.default_rng(seed).normal(size=(N, N)), 2.6, mode="wrap"); n = n / n.std() * .26
    d = np.full((N, N), -9.)
    for cx, cy, rx, ry, k in spots:
        d = np.maximum(d, k - .8 * np.hypot((xx - cx) / rx, (yy - cy) / ry) + n[(yy - int(round(cy))) % N, (xx - int(round(cx))) % N])
    for lo, col, a in ((.12, "ash-light+flesh-dark", 110), (.42, "flesh-dark+flesh", 150), (.75, "flesh+bone-shade", 190)):
        m = d > lo
        c, o, A = C(col), im[..., 3:] / 255., a / 255
        na = A + o * (1 - A)
        im[m] = np.concatenate([(c * A + im[..., :3] * o * (1 - A)) / np.maximum(na, 1e-6), na * 255], -1)[m]


def dot(im, x, y, col, w=1):
    x, y = int(round(x)), int(round(y))
    if 0 <= x < N - 1 and 0 <= y < N - 1: im[y:y + w, x:x + w] = (*C(col), 255)


GLOW_Y, CX = 69, 60          # szczelina żaren na siatce komórek
# uderzenie: (x, y, rx, ry, dryf x, dryf y); trzy klatki życia (HIT..7), w klatce 0 już czysto
DUST = [(28, 74, 14, 6, -5, -2.5), (87, 78, 13, 5, 5, -.5), (58, 78, 22, 4.5, 0, .5)]


def effects(im, tape, k):
    if tape == "idle":
        if k: puffs(im, [(68 + k, 90 - k * 1.6, 5 + k * .7, 3.4, [0, .4, .62, .6, .45, .25][k])], 21)
        return
    a = k - HIT
    if a >= 0: puffs(im, [(x + dx * a, y + dy * a, rx * (.9 + .2 * a), ry * (.9 + .15 * a), [1., .75, .42][a]) for x, y, rx, ry, dx, dy in DUST], 21)
    rng = np.random.default_rng(5)
    for i in range(30):                                        # iskry 2-komórkowe na starcie; wszystkie gasną przed klatką 0
        born = HIT if i < 18 else 1 + i % 4
        a, vx, vy, age = rng.uniform(-1, 1), rng.uniform(2, 4.4), rng.uniform(-4.2, -1.4), k - born
        if not 0 <= age <= 2: continue
        x, y = CX + a * 27, GLOW_Y + 5 * np.sqrt(1 - a * a)
        dot(im, x + np.sign(a) * vx * (age + .6), y + vy * (age + .5) + .9 * age * age, ["bone", "gold", "alarm"][age], 2 if age < 2 and i % 2 == 0 else 1)


def pack(raw, tape, k, fx=True):
    info = json.loads((raw / f"info_{tape}.json").read_text())
    cur, base, bare = cells(raw, f"{tape}_{k}"), cells(raw, f"{tape}_0"), cells(raw, f"{tape}_bare")
    mov, bmov = np.isin(cur["part"], info["moving"]), np.isin(base["part"], info["moving"])
    part, z, lum, red = (np.where(mov, cur[n], np.where(bmov, bare[n], base[n])) for n in ("part", "z", "lum", "red"))
    parts = {int(a): b for a, b in info["parts"].items()}
    of = lambda *ms: np.isin(part, [p for p, v in parts.items() if v in ms])
    on, im = part > 0, np.zeros((N, N, 4))
    grain, by = noise(3, 3) * .9 + noise(8, 6) * 1.1, np.tile(BAYER, (N // 2, N // 2))
    pulse = .28 * (1 - np.cos(2 * np.pi * k / 6)) / 2 if tape == "idle" else [0, .08, .16, .26, .36, .6, .35, .15][k]
    block = of("stone_d"); ln = np.zeros((N, N), bool); rim = ln.copy()
    for dx, dy in DIRS:                                        # linia na dalszej z dwóch brył; blik na krawędzi od światła
        q, zq = shift(part, dx, dy), shift(z, dx, dy, 1.)
        ln |= on & (q > 0) & (q != part) & ((z - zq > .008) | (block & shift(block, dx, dy) & ((dx, dy) == (1, 0))))
        if (dx, dy) in ((1, 0), (0, 1)): rim |= on & ((q == 0) | ((q != part) & (zq - z > .006)))
    for p in np.unique(part[on]):
        mat, m = parts[p], part == p
        ramp = np.array([C(s) for s in RAMP[mat].split()])
        t = np.clip(lum / .92, 0, 1) ** .75 + grain * ROUGH.get(mat, 0) + by * .03
        if mat in ("glow", "ember"): t = .5 + grain * .7 + pulse
        elif mat == "stream": t = .3 + .5 * (((yy + xx // 2 - (2 if tape == "work" else 1) * k * (1 if tape == "idle" else .75)) % 6) < 3)
        elif mat not in ("powder", "groove"): t = t + rim * .26
        im[m, :3] = ramp[np.clip((t * len(ramp)).astype(int), 0, len(ramp) - 1)][m]
    glowing = of("glow", "ember")
    w = np.where(glowing | of("dial", "mark", "cross", "stream", "powder"), 0, np.floor(np.clip(red * .6, 0, .66) * 6) / 6)[..., None]
    im[..., :3] = im[..., :3] * (1 - w * .8) + (C("blood") * .9 + im[..., :3] * .25) * w * .8
    ln &= ~glowing
    im[ln, :3] = im[ln, :3] * .2 + C("void-deep") * .8
    im[on, 3] = 255
    ring = np.any([shift(on, dx, dy, False) for dx, dy in DIRS], 0)
    im[ring & ~on] = (*C("void-deep"), 255)
    if fx: effects(im, tape, k)
    return Image.fromarray(np.clip(im, 0, 255).round().astype(np.uint8)).resize((N * 2, N * 2), Image.NEAREST), part


def strip(fr):
    o = Image.new("RGBA", (240 * len(fr), 240))
    for i, s in enumerate(fr): o.paste(s, (240 * i, 0))
    return o


def on_bg(s, bg):
    b = bg.copy(); b.alpha_composite(s); return b


if __name__ == "__main__":
    raw, prev = Path(sys.argv[1]), Path(sys.argv[2]); out = ROOT / "assets/sprites/v3/roj"
    tapes = {}
    for tape, n in (("idle", 6), ("work", 8)):
        tapes[tape] = [pack(raw, tape, k)[0] for k in range(n)]
        strip(tapes[tape]).save(out / f"{NAME}_{tape}.png", optimize=True)
        r = [pack(raw, tape, k, False) for k in range(n)]      # test bezruchu (bez pyłu i iskier)
        A = np.stack([np.asarray(a)[::2, ::2].astype(int) for a, _ in r])
        info = json.loads((raw / f"info_{tape}.json").read_text())
        chg = np.any(np.abs(A - A[:1]).max(-1) > 0, 0)
        near = np.any([np.isin(p, info["moving"]) for _, p in r], 0)
        near = np.any([near] + [shift(near, *d, False) for d in DIRS], 0)
        near |= np.any([np.isin(p, [int(q) for q, v in info["parts"].items() if v in ("glow", "ember", "stream")]) for _, p in r], 0)
        full = np.asarray(strip(tapes[tape])); a = full[..., 3]
        fb = np.stack([a[:, 240 * i:240 * i + 240] for i in range(n)]).max(0)
        print(tape, "komórki zmienne:", int(chg.sum()), "| zmiana części nieruchomych:", int((chg & ~near).sum()), "| bbox wszystkich klatek:", Image.fromarray(fb).getbbox())
    tapes["idle"][0].save(out / f"{NAME}.png", optimize=True)
    print("work[0] == idle[0]:", tapes["work"][0].tobytes() == tapes["idle"][0].tobytes(), "| bbox spoczynku:", tapes["idle"][0].getbbox())
    v1 = Image.open(out / "trap_relic_mill.png").convert("RGBA")
    f1 = lambda t, k: Image.open(out / f"anim_trap_relic_mill_{t}.png").convert("RGBA").crop((240 * k, 0, 240 * k + 240, 240))
    room = Image.open(SCR / "poprawki/pulapki_v2/01_plansza_spoczynek.png").convert("RGBA")
    fl, sm = room.crop((20, 570, 260, 810)), room.crop((90, 640, 210, 760))
    W = Image.new("RGBA", (1920, 1290), "#1b1a1d"); d = ImageDraw.Draw(W)
    s120 = lambda s: on_bg(s.resize((120, 120), 0), sm)
    for i, (s, t) in enumerate(((v1, "v1 240"), (tapes["idle"][0], "v2 240"), (f1("work", 5), "v1 praca kl.5"), (tapes["work"][HIT], "v2 praca kl.5"))):
        W.paste(on_bg(s, fl), (i * 250, 16)); d.text((i * 250 + 4, 2), t, fill="white")
        W.paste(s120(s), (1010 + i * 130, 16)); d.text((1014 + i * 130, 2), t[:2] + " 120", fill="white")
        W.paste(s120(s).resize((360, 360), 0), (i * 370, 270))
    for j, tape in enumerate(("idle", "work")):
        for k, s in enumerate(tapes[tape]): W.paste(on_bg(s, fl), (240 * k, 650 + 245 * j)); W.paste(s120(s), (130 * k if j else 1060, 1150)) if (j or k == 0) else None
    W.save(prev / "podglad.png")
    gif = []
    for t in range(24):
        F = Image.new("RGBA", (980, 370), "#1b1a1d")
        F.paste(on_bg(tapes["idle"][t % 6], fl), (0, 0)); F.paste(on_bg(tapes["work"][t % 8], fl), (245, 0)); F.paste(on_bg(f1("idle", t % 6), fl), (490, 0)); F.paste(on_bg(f1("work", t % 8), fl), (735, 0))
        for i, s in enumerate((tapes["idle"][t % 6], tapes["work"][t % 8], f1("idle", t % 6), f1("work", t % 8))): F.paste(s120(s), (60 + 245 * i, 246))
        gif.append(F.convert("RGB"))
    gif[0].save(prev / "podglad.gif", save_all=True, append_images=gif[1:], duration=100, loop=0)
    print("gif MB:", round((prev / "podglad.gif").stat().st_size / 1e6, 2))
