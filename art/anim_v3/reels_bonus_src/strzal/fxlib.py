"""Wspólne narzędzia: płótno na siatce piksela, iskry z fizyką, pierścienie, taśmy."""
import os, sys, math, types, numpy as np, cv2
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', '..'))
OUT = HERE + '/out'
FPS = 30


def hexc(h):
    h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


# krój liter z bonus_art/text.py (kopia w lib/) – podstawiamy minimalny moduł „base"
_b = types.ModuleType('base')
_b.__dict__.update(np=np, cv2=cv2, math=math, Image=Image, os=os, REPO=REPO, hexc=hexc, BONE=None)
sys.modules['base'] = _b
sys.path.insert(0, HERE + '/lib')
import text as TX
TX.G['B'] = (4.1, [[(0.5, 0), (0.5, 6)], [(0, 0), (2.6, 0), (3.5, 0.8), (3.5, 2.2), (2.6, 3.0), (0.5, 3.0)],
                   [(2.6, 3.0), (3.8, 3.9), (3.8, 5.1), (2.9, 6), (0, 6)]])

WHITE = hexc('#fff4c0')
GOLD = [hexc(c) for c in ('#fff4c0', '#f6d86a', '#e8a83a', '#d6702a', '#b8301f', '#7a1418')]
RED = [hexc(c) for c in ('#ffd8c8', '#f0806a', '#d6453c', '#b01d1d', '#8c181b', '#5e1418')]
BONEC = [hexc(c) for c in ('#ffffff', '#f3d8d8', '#d8b5b5', '#b18b8b', '#8a6a6c', '#5d4a52')]
VOID = hexc('#1b1a1d'); DEEP = hexc('#0d0c0f')
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], np.float32) / 16.0 + 1 / 32.0


def bayer(h, w):
    return np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]


def new(w, h): return np.zeros((h, w, 4), np.uint8)


def px(a, x, y, c):
    x = int(round(x)); y = int(round(y))
    if 0 <= x < a.shape[1] and 0 <= y < a.shape[0]: a[y, x, :3] = c; a[y, x, 3] = 255


def box(a, x, y, w, h, c):
    x = int(round(x)); y = int(round(y))
    x0, y0, x1, y1 = max(0, x), max(0, y), min(a.shape[1], x + w), min(a.shape[0], y + h)
    if x1 > x0 and y1 > y0: a[y0:y1, x0:x1, :3] = c; a[y0:y1, x0:x1, 3] = 255


def line(a, x0, y0, x1, y1, c):
    n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    xs = np.round(np.linspace(x0, x1, n)).astype(int); ys = np.round(np.linspace(y0, y1, n)).astype(int)
    ok = (xs >= 0) & (xs < a.shape[1]) & (ys >= 0) & (ys < a.shape[0])
    a[ys[ok], xs[ok], :3] = c; a[ys[ok], xs[ok], 3] = 255


def plus(a, x, y, r, c, core=WHITE):
    for d in range(-r, r + 1):
        px(a, x + d, y, c); px(a, x, y + d, c)
    px(a, x, y, core)


def star(a, x, y, r, c, core=WHITE, diag=True):
    """Gwiazda błysku: długie ramiona poziom/pion, krótsze skosy, jasny rdzeń."""
    for d in range(-r, r + 1):
        px(a, x + d, y, c); px(a, x, y + d, c)
    if diag:
        for d in range(-(r // 2), r // 2 + 1):
            px(a, x + d, y + d, c); px(a, x + d, y - d, c)
    for d in range(-(r // 2), r // 2 + 1):
        px(a, x + d, y, core); px(a, x, y + d, core)
    box(a, x - 1, y - 1, 3, 3, core) if r >= 4 else None


def blit(a, s, x, y):
    """Alfa-kompozycja „over" sprite'a s (RGBA uint8) w (x,y); przycina."""
    x = int(round(x)); y = int(round(y)); h, w = s.shape[:2]
    x0, y0 = max(0, x), max(0, y); x1, y1 = min(a.shape[1], x + w), min(a.shape[0], y + h)
    if x1 <= x0 or y1 <= y0: return
    src = s[y0 - y:y1 - y, x0 - x:x1 - x]; dst = a[y0:y1, x0:x1]
    sa = src[..., 3:4].astype(np.float32) / 255.0
    if a.shape[2] == 3:
        dst[...] = (src[..., :3] * sa + dst * (1 - sa) + 0.5).astype(np.uint8); return
    da = dst[..., 3:4].astype(np.float32) / 255.0
    oa = sa + da * (1 - sa)
    rgb = (src[..., :3] * sa + dst[..., :3] * da * (1 - sa)) / np.maximum(oa, 1e-6)
    dst[..., :3] = (rgb + 0.5).astype(np.uint8); dst[..., 3:4] = (oa * 255 + 0.5).astype(np.uint8)


def silh(s, c):
    """Sylwetka: nieprzezroczyste piksele w jednym kolorze (cienie znikają)."""
    o = np.zeros_like(s); m = s[..., 3] == 255; o[m, :3] = c; o[m, 3] = 255; return o


def rescale(s, sx, sy):
    h, w = s.shape[:2]; nw, nh = max(1, int(round(w * sx))), max(1, int(round(h * sy)))
    return np.asarray(Image.fromarray(s, 'RGBA').resize((nw, nh), Image.NEAREST))


def up(a, k):
    return a.repeat(k, 0).repeat(k, 1)


def ease_out(t): t = min(1.0, max(0.0, t)); return 1 - (1 - t) ** 3
def ease_in(t): t = min(1.0, max(0.0, t)); return t ** 3
def lerp(a, b, t): return a + (b - a) * t


class Sparks:
    """Iskry z fizyką na siatce piksela. Każda: pozycja, prędkość (lp/klatkę), narodziny, życie, rampa barw, rozmiar."""
    def __init__(s, g=0.3, drag=0.97, seed=1):
        s.p = []; s.g = g; s.drag = drag; s.rs = np.random.RandomState(seed)
    def add(s, x, y, vx, vy, born, life, ramp=GOLD, size=1, g=None, trail=1):
        s.p.append(dict(x=x, y=y, vx=vx, vy=vy, b=born, life=life, ramp=ramp, size=size, g=s.g if g is None else g, hist=[], trail=trail))
    def burst(s, x, y, n, born, sp=(2, 7), ang=(0, 360), life=(8, 16), ramp=GOLD, size=1, g=None, spread=0, trail=1, red=0.0, jit=1):
        rs = s.rs
        for i in range(n):
            a = math.radians(rs.uniform(*ang)); v = rs.uniform(*sp)
            r = RED if rs.rand() < red else ramp
            s.add(x + rs.uniform(-spread, spread), y + rs.uniform(-spread, spread), v * math.cos(a), v * math.sin(a),
                  born + (rs.randint(0, jit + 1) if jit else 0), rs.randint(life[0], life[1] + 1), r, size, g, trail)
    def step_draw(s, a, f):
        for p in s.p:
            age = f - p['b']
            if age < 0 or age > p['life']: continue
            if age > 0:
                p['hist'].append((p['x'], p['y']))
                p['vy'] += p['g']; p['vx'] *= s.drag; p['vy'] *= s.drag
                p['x'] += p['vx']; p['y'] += p['vy']
            t = age / max(1, p['life']); rp = p['ramp']
            ci = min(len(rp) - 1, int(t ** 1.4 * len(rp)))
            hs = p['hist'][-p['trail']:]
            pts = hs + [(p['x'], p['y'])]
            for k in range(len(pts) - 1):
                cc = rp[min(len(rp) - 1, ci + (len(pts) - 1 - k))]
                line(a, pts[k][0], pts[k][1], pts[k + 1][0], pts[k + 1][1], cc)
            if p['size'] == 2 and t < 0.8:
                box(a, p['x'] - 1, p['y'] - 1, 2, 2, rp[ci]); px(a, p['x'] - 1, p['y'] - 1, rp[max(0, ci - 1)])
            elif p['size'] >= 3 and t < 0.8:
                box(a, p['x'] - 1, p['y'] - 1, 3, 3, rp[ci]); plus(a, p['x'], p['y'], 2 if t < 0.4 else 1, rp[ci], rp[max(0, ci - 1)])
            else:
                px(a, p['x'], p['y'], rp[max(0, ci - (1 if t < 0.3 else 0))])
            if t > 0.8 and (age + int(p['x'])) % 2: px(a, p['x'], p['y'], rp[-1])


def _hash2(ix, iy, seed=0):
    v = (ix * 73856093) ^ (iy * 19349663) ^ (seed * 83492791)
    return ((v * 2654435761) & 0xffffffff) / 4294967296.0


def ring(a, cx, cy, r, asp, th, cols, dens=1.0, seed=0, amin=None, amax=None, nseg=90):
    """Eliptyczny pierścień fali: pasy barw od czoła (cols[0]) do ogona, rwany na odcinki przy dens<1."""
    h, w = a.shape[:2]
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    dx = X - cx; dy = (Y - cy) / asp
    e = np.sqrt(dx * dx + dy * dy)
    ang = np.arctan2(dy, dx)
    seg = ((ang + math.pi) / (2 * math.pi) * nseg).astype(int)
    hv = ((seg * 2654435761 + seed * 40503) & 0xffff) / 65536.0
    keep = hv < dens
    if amin is not None: keep &= (ang >= amin) & (ang <= amax)
    n = len(cols)
    for i, c in enumerate(cols):
        r1 = r - th * i / n; r0 = r - th * (i + 1) / n
        m = (e <= r1) & (e > r0) & keep
        if i >= 1: m &= (hv < dens * (1 - 0.25 * i))
        a[m, :3] = c; a[m, 3] = 255


def atlas(frames, path, cols=None):
    """Zapis taśmy: klatki stałego rozmiaru w siatce (wierszami), atlas ≤ 4096 px."""
    h, w = frames[0].shape[:2]; n = len(frames)
    if cols is None: cols = min(n, 4096 // w)
    rows = (n + cols - 1) // cols
    assert cols * w <= 4096 and rows * h <= 4096, (path, cols * w, rows * h)
    A = np.zeros((rows * h, cols * w, 4), np.uint8)
    for i, f in enumerate(frames):
        A[(i // cols) * h:(i // cols + 1) * h, (i % cols) * w:(i % cols + 1) * w] = f
    Image.fromarray(A, 'RGBA').save(path)
    return dict(file=os.path.basename(path), frame=[w, h], frames=n, grid=[cols, rows], atlas=[cols * w, rows * h],
                mb=round(cols * w * rows * h * 4 / 1e6, 2))
