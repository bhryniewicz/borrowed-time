"""Rysunek klucza (pixel art, piksel logiczny 3 px) – parametryczny: kąt na płytce i obrót wokół trzonu."""
import sys, os, math
import numpy as np, cv2
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); SYMS = os.path.dirname(os.path.dirname(HERE))
if SYMS not in sys.path: sys.path.insert(0, SYMS)
from kit import Sym, ramp, hexc, VOID, PX

# zimny błękit stali + błękitny kamień
STEEL = ramp('#18263a', '#2b4a72', '#4476ac', '#7aaee0', '#c4e4fb')
GEM = ramp('#12306e', '#2460c4', '#4c9cf0', '#a4dcff', '#f2fcff')
EDGE = hexc('#101a2a')
WHITE = hexc('#f4fbff')

def key_sym(ang=40.0, phi=0.0, bias=0.0, gem=True):
    """ang – pochylenie klucza na płytce (0 = pionowo, ucho u góry); phi – obrót wokół trzonu (0 = pióro w lewo)."""
    s = Sym(48, 50, seed=5)
    cx, cy = 24.0, 25.0
    w = math.cos(phi); aw = max(abs(w), 0.14); sg = -1.0 if w >= 0 else 1.0
    ax = 24.0                                   # oś trzonu
    by = 11.2
    ring = s.ellipse(ax, by, 8.5 * aw, 8.5)
    knobs = s.ellipse(ax, 2.9, 2.0 * max(aw, 0.55), 2.0)
    if aw > 0.3:
        knobs |= s.ellipse(ax - 8.8 * aw, by, 1.8 * max(aw, 0.6), 1.9) | s.ellipse(ax + 8.8 * aw, by, 1.8 * max(aw, 0.6), 1.9)
    bow = ring | knobs
    hole = s.ellipse(ax, by, 3.8 * aw, 3.8) if aw > 0.32 else None
    if hole is not None: bow &= ~hole
    neck = s.rect(ax - 2.2, 18.4, ax + 2.2, 20.2)
    collar = s.rect(ax - 3.6, 20.0, ax + 3.6, 21.7) | s.rect(ax - 2.9, 22.6, ax + 2.9, 23.7)
    shaft = s.chain([(ax, 19.0, 2.15), (ax, 43.2, 2.15)])
    tip = s.ellipse(ax, 43.9, 2.2, 1.5)
    x0 = ax + sg * 1.2; x1 = ax + sg * (1.2 + 8.8 * aw)
    plate = s.rect(min(x0, x1), 33.6, max(x0, x1), 43.9)
    if aw > 0.45:
        n0 = ax + sg * (1.0 + 4.3 * aw); n1 = ax + sg * (1.0 + 9.0 * aw)
        plate &= ~s.rect(min(n0, n1), 37.2, max(n0, n1), 39.9)          # wycięcie między ząbkami
        c0 = ax + sg * (1.0 + 2.0 * aw); c1 = ax + sg * (1.0 + 3.8 * aw)
        plate &= ~s.rect(min(c0, c1), 42.3, max(c0, c1), 44.5)          # karb u dołu
        k0 = ax + sg * (1.0 + 6.2 * aw); k1 = ax + sg * (1.0 + 9.0 * aw)
        plate &= ~s.rect(min(k0, k1), 33.0, max(k0, k1), 34.9)          # ścięty górny ząb
    body = bow | neck | collar | shaft | tip | plate
    edge_on = 1.0 - abs(w)
    m = s.rot(body, ang, cx, cy)
    s.part(m, STEEL, R=2.2, bulge=1.25, noise=0.05, bias=bias + 0.16 * edge_on, th=[0.02, 0.30, 0.56, 0.80])
    # rowki kołnierza i grzbiet trzonu (ręczne tony)
    s.shift(s.rot(s.rect(ax - 3.6, 21.7, ax + 3.6, 22.6), ang, cx, cy), -2)
    s.shift(s.rot(s.rect(ax - 1.7, 24.4, ax - 0.7, 42.5), ang, cx, cy), +1)
    s.shift(s.rot(s.rect(ax + 1.1, 24.0, ax + 2.1, 43.0), ang, cx, cy), -1)
    if gem and hole is not None and aw > 0.42:
        g = s.rot(s.ellipse(ax, by, 2.7 * aw, 2.7), ang, cx, cy)
        s.part(g, GEM, R=2.7, bias=0.12 + 0.3 * bias)
        hx, hy = _rotpt(ax - 0.9 * aw, by - 1.0, ang, cx, cy)
        s.px([(int(hx), int(hy))], WHITE)
    return s

def _rotpt(x, y, ang, cx, cy):
    a = math.radians(-ang); dx, dy = x - cx, y - cy
    return cx + dx * math.cos(a) - dy * math.sin(a), cy + dx * math.sin(a) + dy * math.cos(a)

def grade(hi, sat=0.96, tint=(0.97, 0.96, 1.0), soften=0.6, pad=1):
    """Ta sama obróbka co grade() w draw.py (lekko chłodniejszy ton, bo symbol jest błękitny)."""
    a = np.asarray(hi).astype(np.float32)
    a = np.pad(a, ((pad, pad), (pad, pad), (0, 0)))
    g = a[..., :3].mean(-1, keepdims=True)
    a[..., :3] = (g + (a[..., :3] - g) * sat) * np.array(tint, np.float32)
    pm = a.copy(); pm[..., :3] *= pm[..., 3:4] / 255.0
    pm = cv2.GaussianBlur(pm, (0, 0), soften)
    al = np.clip(pm[..., 3:4], 1e-3, 255)
    pm[..., :3] = pm[..., :3] / (al / 255.0)
    return np.clip(pm + 0.5, 0, 255).astype(np.uint8)

def anchored(ang=40.0, phi=0.0, bias=0.0, gem=True, size=(174, 192)):
    """RGBA na stałym płótnie; środek obrotu klucza (środek trzonu) zawsze w środku płótna."""
    s = key_sym(ang, phi, bias, gem)
    a = s.a.astype(np.uint8)
    k4 = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)
    pad = 3
    A = np.pad(a, pad); RGB = np.pad(s.rgb, ((pad, pad), (pad, pad), (0, 0)))
    out = cv2.dilate(A, k4) > 0
    res = np.zeros(A.shape + (4,), np.uint8)
    sh = np.roll(np.roll(out, 1, 0), 1, 1); res[sh] = (0x0d, 0x0c, 0x0f, 110)
    res[out] = VOID + (255,)
    res[A > 0, :3] = RGB[A > 0]; res[A > 0, 3] = 255
    hi = cv2.resize(res, (res.shape[1] * PX, res.shape[0] * PX), interpolation=cv2.INTER_NEAREST)
    hi = grade(Image.fromarray(hi, 'RGBA'))
    W, H = size; cv = np.zeros((H, W, 4), np.uint8)
    # środek logiczny (24,25) -> px
    ccx = (24.0 + pad) * PX + 1; ccy = (25.0 + pad) * PX + 1
    ox = int(round(W / 2 - ccx)); oy = int(round(H / 2 - ccy))
    h, w = hi.shape[:2]
    x0, y0 = max(ox, 0), max(oy, 0); x1, y1 = min(ox + w, W), min(oy + h, H)
    cv[y0:y1, x0:x1] = hi[y0 - oy:y1 - oy, x0 - ox:x1 - ox]
    return cv

def trim(a):
    ys, xs = np.where(a[..., 3] > 0)
    return a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]

if __name__ == "__main__":
    fr = [anchored(40, 0), anchored(20, 0), anchored(0, 0)] + [anchored(0, math.radians(p)) for p in (30, 60, 90, 120, 150, 180, 240, 300)]
    b = trim(anchored(40, 0)); print("base", b.shape)
    sh = np.zeros((192, 174 * len(fr), 4), np.uint8) ; sh[..., :3] = (58, 54, 66); sh[..., 3] = 255
    for i, f in enumerate(fr):
        a = f[..., 3:4] / 255.0
        sh[:, i * 174:(i + 1) * 174, :3] = (sh[:, i * 174:(i + 1) * 174, :3] * (1 - a) + f[..., :3] * a).astype(np.uint8)
    im = Image.fromarray(sh[..., :3]); im = im.resize((im.width * 2, im.height * 2), Image.NEAREST); im.save(os.path.join(HERE, "z_frames.png")); print(im.size)
