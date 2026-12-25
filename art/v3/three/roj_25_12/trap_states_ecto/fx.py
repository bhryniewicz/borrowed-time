"""Rysowane w kratce 120×120 ślady uszkodzeń: pęknięcia, dym, iskry, wyciek. `im` = tablica float (120,120,4)."""
import json
from pathlib import Path
import numpy as np
ROOT = Path(__file__).resolve().parents[5]
C = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
N = 120
mix = lambda a, b, t: C[a] * (1 - t) + C[b] * t


def line(pts):
    out = []
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = int(max(abs(x1 - x0), abs(y1 - y0), 1))
        out += [(int(round(x0 + (x1 - x0) * t / n)), int(round(y0 + (y1 - y0) * t / n))) for t in range(n + 1)]
    return list(dict.fromkeys(out))


def crack(im, pts, hi="ash-light", glow=None):
    """Ciemna rysa z jasną krawędzią po prawej-dole; glow – kolor prześwitujący z wnętrza."""
    px = line(pts)
    for x, y in px:
        if im[y, x, 3] == 255:
            im[y, x, :3] = C["void-deep"] if glow is None else C[glow]
    for x, y in px[::2]:
        if (x + 1, y) not in px and x + 1 < N and im[y, x + 1, 3] == 255 and glow is None:
            im[y, x + 1, :3] = im[y, x + 1, :3] * .45 + C[hi] * .55


def over(im, y, x, col, al):
    a = im[y, x, 3] / 255; na = al + a * (1 - al)
    im[y, x, :3] = (col * al + im[y, x, :3] * a * (1 - al)) / na; im[y, x, 3] = round(na * 255)


def smoke(im, x, y, h, seed, w=3., lean=.25, tones=("panel", "ash-light", "flesh-dark"), k=1.):
    """Smuga dymu: kłęby rosnące i rzednące ku górze, trzy tony, schodkowe krycie."""
    r = np.random.default_rng(seed); yy, xx = np.mgrid[0:N, 0:N].astype(float); d = np.zeros((N, N)); lt = np.zeros((N, N))
    n = max(4, int(h / 2.6))
    for i in range(n):
        t = i / (n - 1); R = w * (.7 + 1.25 * t) * r.uniform(.8, 1.2)
        px = x + lean * h * t + np.sin(t * 5 + seed) * w * .9 * t; py = y - h * t
        q = np.clip(1.25 - np.hypot(xx - px, (yy - py) * 1.1) / R, 0, 1) * (1 - .5 * t)
        lt = np.where(q > d, -((xx - px) + (yy - py)) / R, lt); d = np.maximum(d, q)
    d += (r.random((N, N)) - .5) * .06 * (d > 0)
    for th, al in ((.2, .3), (.42, .55), (.7, .8)):
        for Y, X in zip(*np.nonzero((d > th) & (d <= {.2: .42, .42: .7, .7: 9}[th]))):
            over(im, Y, X, C[tones[2 if lt[Y, X] > .45 else 1 if lt[Y, X] > -.5 else 0]], al * k)


def spark(im, x, y, r=3, seed=1, bits=5):
    """Iskra: jasny środek, krótkie ramiona, odpryski dookoła."""
    ho, rd = mix("alarm", "gold", .6), C["alarm"]; g = np.random.default_rng(seed)
    def put(px, py, c):
        if 0 <= px < N and 0 <= py < N: im[py, px] = (*c, 255)
    for dx, dy, L in ((1, 0, r), (-1, 0, r - 1), (0, 1, r - 1), (0, -1, r), (1, 1, 1), (-1, -1, 1), (1, -1, 1), (-1, 1, 1)):
        for i in range(1, L + 1): put(x + dx * i, y + dy * i, ho if i < L else rd)
    put(x, y, C["bone"])
    for _ in range(bits):
        a, q = g.uniform(0, 6.28), g.uniform(r + 1, r * 2.6); put(int(x + np.cos(a) * q), int(y + np.sin(a) * q * .8 + 1), ho if g.random() < .5 else rd)


def drip(im, x, y, n, col=("grace", "grace-dark")):
    for i in range(n):
        if y + i < N and im[y + i, x, 3] > 0: im[y + i, x, :3] = C[col[0]] if i in (0, n - 1) or i % 5 == 1 else C[col[1]]


def pool(im, x, y, w, h=2, dull=False):
    """Kałuża na płaskiej powierzchni: elipsa z jasnym brzegiem od góry-lewej."""
    for Y in range(y - h, y + h + 1):
        for X in range(x - w, x + w + 1):
            q = ((X - x) / w) ** 2 + ((Y - y) / (h + .4)) ** 2
            if q <= 1 and 0 <= X < N and Y < N and im[Y, X, 3] > 0:
                im[Y, X, :3] = (mix("void-2", "grace-dark", .55) if dull else C["grace-dark"]) if q > .45 or X > x else (mix("void-2", "grace-dark", .8) if dull else C["grace"])


def hole(im, pts, inner="void-deep", rim="ash-light"):
    """Wyrwa w blasze: wielokąt z ciemnym wnętrzem i wywiniętym jasnym brzegiem od dołu-prawej."""
    from PIL import Image, ImageDraw
    m = Image.new("1", (N, N)); ImageDraw.Draw(m).polygon([tuple(p) for p in pts], fill=1); m = np.asarray(m) & (im[..., 3] == 255)
    im[m, :3] = C[inner]
    s = np.zeros_like(m); s[1:] |= m[:-1]; s[:, 1:] |= m[:, :-1]; s &= ~m & (im[..., 3] == 255); im[s, :3] = im[s, :3] * .3 + C[rim] * .7
    t = np.zeros_like(m); t[1:, 1:] = m[:-1, :-1]; t = m & ~t; im[t, :3] = C["iron-shadow"]


def shards(im, pts, col=("ash-light", "bone-shade")):
    """Drobne odłamki szkła: 2–3 komórki, jasny grzbiet."""
    for i, (x, y) in enumerate(pts):
        for dx, dy, c in ((0, 0, C[col[1]]), (1, 0, C[col[0]]), ((1, -1, 1)[i % 3], (1, -1, 1)[i % 3], C[col[0]])):
            if 0 <= x + dx < N and 0 <= y + dy < N: im[y + dy, x + dx] = (*c, 255)
