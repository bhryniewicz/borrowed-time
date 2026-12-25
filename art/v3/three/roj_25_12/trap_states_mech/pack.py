#!/usr/bin/env python3
"""python3 pack.py <surowe> <katalog podglądu> → assets/sprites/v3/roj/trap_states_mech_<id>_{damaged,broken}.png (240×240)

Kolory liczą funkcje z ../trap_<id>/pack.py. Z nowego renderu biorę tylko komórki ruszonych brył (+1 komórka konturu)
i światło żaru; cała reszta to kopia trap_<id>.png. Pęknięcia, iskry i dym są domalowane na kratce 120×120.
"""
import importlib.util, json, sys, tempfile, shutil
from pathlib import Path
import numpy as np
from PIL import Image

sys.dont_write_bytecode = True                 # nie śmiecić w cudzych katalogach
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[4]
OUT = ROOT / "assets/sprites/v3/roj"
N = 120
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = lambda k: np.array([int(TOK[k][i:i + 2], 16) for i in (1, 3, 5)], float)
IDS = ["horn_crusher", "salt_pump", "exorcism_bell", "relic_mill"]
exec((HERE / "marks.py").read_text())          # CRACK, SPARK, SMOKE


def mod(i):
    s = importlib.util.spec_from_file_location(i, HERE.parent / f"trap_{i}/pack.py"); m = importlib.util.module_from_spec(s); s.loader.exec_module(m)
    return m


def cell(p):
    a = np.asarray(Image.open(p).convert("RGBA")).astype(float); s = a.shape[0] // N
    return a.reshape(N, s, N, s, 4).swapaxes(1, 2).reshape(N, N, s * s, 4)


def small(im):
    return np.asarray(im.convert("RGBA")).astype(float)[::2, ::2]


def grow(m):
    o = m.copy(); o[1:] |= m[:-1]; o[:-1] |= m[1:]; o[:, 1:] |= m[:, :-1]; o[:, :-1] |= m[:, 1:]
    return o


def fn(i, m, raw):
    return small({"horn_crusher": lambda: m.frame(raw, 0), "salt_pump": lambda: m.paint(raw, 0),
                  "exorcism_bell": lambda: m.sprite(raw, "idle"), "relic_mill": lambda: m.pack(raw, 0)}[i]())


def dark_raw(i, raw, tmp):
    """Te same przebiegi bez światła żaru."""
    for f in raw.iterdir(): shutil.copy(f, tmp)
    if i == "salt_pump":
        p = tmp / "id_000.png"; a = np.array(Image.open(p).convert("RGBA")); a[a[..., 0] == 14, 0] = 21; Image.fromarray(a).save(p)
    else:
        p = tmp / {"horn_crusher": "glow_0.png", "exorcism_bell": "idle_ember.png", "relic_mill": "red_0.png"}[i]
        a = np.array(Image.open(p).convert("RGBA")); a[..., :3] = 0; Image.fromarray(a).save(p)


def glass(i, raw):
    if i == "relic_mill":
        q = [int(k) for k, v in json.loads((raw / "parts.json").read_text()).items() if v in ("glow", "ember")]
        h = np.isin(cell(raw / "id_0.png")[..., 0], q)
    else:
        f, c, v = {"horn_crusher": ("id_0", 0, 6), "salt_pump": ("id_000", 0, 14), "exorcism_bell": ("idle_id", 1, 5)}[i]
        a = cell(raw / f"{f}.png"); h = (a[..., c] == v) & (a[..., 3] > 128)
    return h.mean(2)


def line(pts):
    out = []
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(abs(x1 - x0), abs(y1 - y0), 1)
        out += [(round(x0 + (x1 - x0) * t / n), round(y0 + (y1 - y0) * t / n)) for t in range(n + 1)]
    return out


def crack(im, pts):
    cells = set(line(pts))
    for x, y in cells:
        if im[y, x, 3] == 255: im[y, x, :3] = C("void-deep")
    for x, y in cells:                                         # jasna krawędź od prawej-dołu
        q = (x + 1, y)
        if q not in cells and x + 1 < N and im[y, x + 1, 3] == 255 and im[y, x + 1, :3].sum() > 110 and (x * 3 + y) % 4:
            im[y, x + 1, :3] = np.minimum(im[y, x + 1, :3] * 1.18 + 8, 255)


def smoke(im, spots, seed):
    g = np.random.default_rng(seed).random((N // 5 + 2, N // 5 + 2)).astype(np.float32)
    n = (np.asarray(Image.fromarray(g).resize((N + 10, N + 10), Image.BICUBIC))[:N, :N] - .5) * 1.1
    y, x = np.mgrid[0:N, 0:N]; d = np.full((N, N), -9.)
    for cx, cy, r, k in spots: d = np.maximum(d, k * (1 - np.hypot(x - cx, (y - cy) * 1.15) / r) + n * .5)
    chk = (x + y) % 2 == 0
    for lo, col, a in ((.10, "panel", .7), (.30, "ash-light", .75), (.58, "flesh-dark", .6)):
        m = (d > lo + .09) | ((d > lo) & chk); o = im[..., 3:] / 255; na = a + o * (1 - a)
        im[m] = np.concatenate([(C(col) * a + im[..., :3] * o * (1 - a)) / np.maximum(na, 1e-6), na * 255], -1)[m]


def spark(im, x, y, r):
    """Snop iskier: jasny punkt i kilka krótkich smug opadających w dół."""
    def p(dx, dy, c):
        if 0 <= y + dy < N and 0 <= x + dx < N: im[y + dy, x + dx] = (*C(c), 255)
    g = np.random.default_rng(x * 131 + y); side = 1 if g.random() > .5 else -1
    for vx, n in [(side * g.uniform(-.7, 2.2), int(g.integers(3, 7))) for _ in range(4 + r)]:
        for t in range(1, n + r):
            px, py = round(vx * t * .8), round(-1.6 * t + .42 * t * t)
            if (t + n) % 3: p(px, py, "bone" if t == 1 else "gold" if t < n else "alarm")
    for dx, dy in ((0, 0), (1, 0), (0, 1), (-1, 0), (0, -1)): p(dx, dy, "bone" if dx == dy == 0 else "gold")


def build(i, st, raw):
    raw = raw / f"{i}_{st}"; m = mod(i); base = small(Image.open(OUT / f"trap_{i}.png"))
    lit = fn(i, m, raw)
    with tempfile.TemporaryDirectory(dir=raw.parent) as t:
        dark_raw(i, raw, Path(t)); off = fn(i, m, Path(t))
    k = 1. if st == "broken" else .55
    tm = grow(((cell(raw / "touch.png")[..., 0] > 128) & (cell(raw / "touch.png")[..., 3] > 128)).mean(2) > .15)
    tm |= grow((cell(raw / "touch0.png")[..., 0] > 128).mean(2) > .15)
    gl = np.abs(lit - off).max(2) > 0
    new = lit * (1 - k) + off * k; new[..., 3] = lit[..., 3]
    gs = glass(i, raw) > .3
    red = (lit[..., 0] > 1.8 * lit[..., 1]) & gs & (lit[..., 0] > 70)
    g = np.random.default_rng(8).random((N // 3 + 2, N // 3 + 2)).astype(np.float32)
    rng = np.asarray(Image.fromarray(g).resize((N, N), Image.BICUBIC))      # plamy, nie pojedyncze piksele
    for y, x in zip(*np.nonzero(gs)):
        if st == "broken": c = C("scab-deep") if rng[y, x] > .82 else C("void-deep") if rng[y, x] > .3 else C("iron-shadow")
        else: c = None if not red[y, x] else C("blood") if rng[y, x] > .66 else C("scab") if rng[y, x] > .4 else C("scab-dark")
        if c is not None: new[y, x, :3] = c
    use = tm | (gl & (base[..., 3] > 0)) | gs
    im = np.where(use[..., None], new, base)
    for p in CRACK.get((i, st), []): crack(im, p)
    if (i, st) in SMOKE: smoke(im, SMOKE[i, st], 5)
    for s in SPARK.get((i, st), []): spark(im, *s)
    im[im[..., 3] == 0] = 0
    same = (np.abs(im - base).max(2) == 0)
    print(f"{i} {st}: bez zmian {same[base[..., 3] > 0].mean():.0%} komórek, ruszone bryły {tm.mean():.0%}; skrajne", Image.fromarray(im.round().astype(np.uint8)).getbbox())
    r = Image.fromarray(im.clip(0, 255).round().astype(np.uint8)).resize((240, 240), 0)
    r.save(OUT / f"trap_states_mech_{i}_{st}.png", optimize=True)


if __name__ == "__main__":
    raw, dst = Path(sys.argv[1]), Path(sys.argv[2])
    for i in sys.argv[3:] or IDS:
        for st in ("damaged", "broken"): build(i, st, raw)
    floor = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGBA")
    W = Image.new("RGBA", (4 * 250 + 10 + 4 * 130, 3 * 250 + 10), "#1b1a1d")
    f = floor.crop((560, 640, 1040, 880))
    for y in range(0, W.height, 240):
        for x in range(0, W.width, 480): W.paste(f, (x, y))
    for a, i in enumerate(IDS):
        for b, s in enumerate((f"trap_{i}", f"trap_states_mech_{i}_damaged", f"trap_states_mech_{i}_broken")):
            im = Image.open(OUT / f"{s}.png").convert("RGBA")
            W.alpha_composite(im, (10 + a * 250, 10 + b * 250)); W.alpha_composite(im.resize((120, 120), Image.LANCZOS), (1015 + a * 130, 130 + b * 250))
    W.convert("RGB").save(dst / "podglad.png")
