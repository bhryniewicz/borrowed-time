"""Farba i tusz: rysowanie postaci płaskimi kształtami (2D) – ton, fałdy, poszarpane przejścia, kontur, pędzel.
Współrzędne = piksele planszy 1920x1080. Używają tego main.py i mini.py."""
import numpy as np, cv2
from numba import njit
W, H = 1920, 1080
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
rs = np.random.default_rng(11)
c = lambda *v: np.array(v, np.float32)
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
gb = lambda a, s: cv2.GaussianBlur(a, (0, 0), max(.3, s))
blob = lambda x, y, rx, ry: np.exp(-(((xx - x) / rx)**2 + ((yy - y) / ry)**2))


def noise(sx, sy, seed=0, oct=3):
    r = np.random.default_rng(seed); o = np.zeros((H, W), np.float32); a = 1; t = 0
    for k in range(oct):
        nx, ny = max(2, round(W / sx * 2**k)), max(2, round(H / sy * 2**k)); g = r.random((ny + 3, nx + 3)).astype(np.float32)
        o += a * cv2.remap(g, xx / W * nx + .5, yy / H * ny + .5, cv2.INTER_CUBIC); t += a; a *= .5
    return o / t


_dry = {}
def dry(deg, ln=34, seed=3):
    """Suchy pędzel: szum rozciągnięty wzdłuż kierunku; średnia 0, odchylenie ok. 1."""
    key = (round(deg / 15) * 15 % 180, ln, seed)
    if key not in _dry:
        k = np.zeros((ln * 2 + 1,) * 2, np.float32); a = np.deg2rad(key[0]); d = c(np.cos(a), np.sin(a)) * ln
        cv2.line(k, tuple(int(v) for v in (ln - d).round()), tuple(int(v) for v in (ln + d).round()), 1., 1, cv2.LINE_AA)
        n = np.random.default_rng(seed).normal(size=(H, W)).astype(np.float32); n = cv2.filter2D(gb(n, 1.3), -1, k / k.sum())
        _dry[key] = np.clip((n - n.mean()) / n.std(), -2.5, 2.5)
    return _dry[key]


def curve(pts, step=5.):
    """Gładka krzywa przez punkty (Catmull-Rom)."""
    p = np.array(pts, np.float32)
    if len(p) < 3: p = np.array([p[0], p.mean(0), p[-1]], np.float32)
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); out = []
    for i in range(1, len(q) - 2):
        n = max(2, int(np.linalg.norm(q[i + 1] - q[i]) / step)); t = np.linspace(0, 1, n, endpoint=False, dtype=np.float32)[:, None]
        a, b, d, e = q[i - 1], q[i], q[i + 1], q[i + 2]
        out.append(.5 * (2 * b + (d - a) * t + (2 * a - 5 * b + 4 * d - e) * t**2 + (3 * b - a - 3 * d + e) * t**3))
    return np.vstack(out + [p[-1:]])


def path(*parts):
    """Obrys z odcinków; każdy odcinek gładki, na złączach zostają kąty."""
    return np.vstack([p if isinstance(p, np.ndarray) else curve(p) if len(p) > 2 else np.array(p, np.float32) for p in parts])


def tear(p, q, n, deep, seed=0):
    """Poszarpany brzeg tkaniny od p do q; strzępy o głębokości do `deep` w dół (poza kształt)."""
    r = np.random.default_rng(seed); p, q = c(*p), c(*q); u = (q - p) / np.linalg.norm(q - p); nr = c(-u[1], u[0]); nr = nr if nr[1] > 0 else -nr
    t = np.sort(np.r_[0, np.clip((np.arange(1, n) + r.uniform(-.38, .38, n - 1)) / n, .01, .99), 1]); out = []
    for i, v in enumerate(t):
        d = (r.uniform(.45, 1.) if i % 2 else r.uniform(-.25, .2)) * deep * (0 if i in (0, n) else 1)
        out.append(p + (q - p) * v + nr * d + u * r.uniform(-3, 3))
        if i % 2 and i < n: out.append(out[-1] + u * r.uniform(3, 8) - nr * r.uniform(1, deep * .3))
    return np.array(out, np.float32)


def poly(pts, hole=None):
    m = np.zeros((H, W), np.float32); cv2.fillPoly(m, [(np.array(pts) * 16).round().astype(np.int32)], 1., cv2.LINE_AA, 4)
    return m


def ribbon(pts, w0, w1, mid=None, seed=0, rag=.18):
    """Pociągnięcie: wielokąt zwężający się od w0 przez mid do w1."""
    p = curve(pts, 4.); n = len(p); t = np.linspace(0, 1, n); mid = max(w0, w1) if mid is None else mid
    w = np.where(t < .5, w0 + (mid - w0) * np.sin(t * np.pi), w1 + (mid - w1) * np.sin(t * np.pi))
    r = np.random.default_rng(seed + n); j = np.interp(np.arange(n), np.arange(0, n + 5, 5), r.uniform(1 - rag, 1 + rag, len(np.arange(0, n + 5, 5))))
    g = np.gradient(p, axis=0); g /= np.linalg.norm(g, axis=1, keepdims=True) + 1e-5; nr = np.c_[-g[:, 1], g[:, 0]]; h = (w * j * .5)[:, None]
    return np.vstack([p + nr * h, (p - nr * h)[::-1]])


def side(pts, box):
    """Dla pikseli box: odległość ze znakiem od łamanej (+ = prawa strona kierunku) i położenie wzdłuż niej 0..1."""
    x0, y0, x1, y1 = box; X, Y = xx[y0:y1, x0:x1], yy[y0:y1, x0:x1]; p = curve(pts, 16.); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    bd = np.full(X.shape, 1e9, np.float32); sg = np.ones_like(bd); tt = np.zeros_like(bd)
    for i in range(len(p) - 1):
        a, d = p[i], p[i + 1] - p[i]; l2 = float(d @ d) + 1e-6; t = np.clip(((X - a[0]) * d[0] + (Y - a[1]) * d[1]) / l2, 0, 1)
        dx, dy = X - a[0] - t * d[0], Y - a[1] - t * d[1]; q = dx * dx + dy * dy; k = q < bd
        bd[k] = q[k]; sg[k] = np.sign(d[0] * dy - d[1] * dx)[k]; tt[k] = ((L[i] + t * (L[i + 1] - L[i])) / L[-1])[k]
    return np.sqrt(bd) * sg, tt


RAMP = dict(
    cloth=[(.034, .024, .042), (.084, .058, .092), (.158, .112, .154), (.260, .194, .238), (.40, .315, .345), (.56, .46, .46)],
    robe=[(.030, .022, .040), (.068, .049, .084), (.126, .091, .140), (.205, .154, .208), (.325, .255, .305), (.48, .39, .41)],
    pale=[(.055, .035, .060), (.150, .095, .130), (.285, .200, .235), (.430, .325, .345), (.580, .465, .460), (.70, .59, .56)],
    red=[(.050, .010, .022), (.150, .020, .040), (.300, .034, .055), (.470, .058, .070), (.640, .120, .100), (.78, .26, .19)],
    skin=[(.055, .034, .056), (.155, .095, .125), (.300, .195, .222), (.465, .325, .325), (.625, .475, .445), (.78, .64, .57)],
    bone=[(.058, .040, .054), (.165, .108, .126), (.310, .220, .226), (.470, .355, .335), (.620, .500, .450), (.76, .65, .57)],
    metal=[(.024, .024, .038), (.060, .060, .082), (.120, .118, .150), (.210, .205, .245), (.360, .350, .390), (.56, .54, .56)],
    hide=[(.040, .026, .050), (.100, .068, .116), (.190, .130, .196), (.315, .222, .292), (.480, .350, .400), (.66, .50, .51)],
)
INK = c(.030, .024, .044)


def ramp(name, t):
    r = np.array(RAMP[name] if isinstance(name, str) else name, np.float32); k = np.linspace(0, 1, len(r))
    return np.stack([np.interp(t, k, r[:, i]) for i in range(3)], -1).astype(np.float32)


def steps(t, rag, n=6., hard=.72):
    """Plamy farby zamiast przejść: ton w stopniach o poszarpanym brzegu."""
    q = np.clip(t, 0, 1) * n + rag * .30; f = np.floor(q); s = (f + ss(.36, .64, q - f)) / n
    return np.clip(t * (1 - hard) + s * hard, 0, 1)


class Canvas:
    def __init__(self, rgb=None, a=None):
        self.rgb = np.zeros((H, W, 3), np.float32) if rgb is None else rgb.astype(np.float32).copy()      # bez premultiplikacji
        self.a = np.zeros((H, W), np.float32) if a is None else a.astype(np.float32).copy()
        self.ink = np.zeros((H, W), np.float32); self.glow = np.zeros((H, W, 3), np.float32); self.fine = np.zeros((H, W), np.float32)

    def part(self, pts, col, base=.35, light=(-.5, -.8), lift=.22, folds=(), dirn=80, ink=4., spots=(), seed=0, soft=0., amp=1., n=6., bulge=0., shade=None):
        """Kształt z tonem: podstawa + światło w poprzek kształtu + fałdy [(punkty, szer., siła)] + plamy [(x,y,rx,ry,siła)]."""
        m = poly(pts); m = gb(m, soft) if soft else m; p = np.array(pts); x0, y0 = np.maximum(p.min(0).astype(int) - 14, 0); x1, y1 = np.minimum(p.max(0).astype(int) + 15, (W, H))
        s = np.s_[y0:y1, x0:x1]; X, Y = xx[s], yy[s]; cx, cy = p.mean(0); hx, hy = np.maximum(np.ptp(p, 0) / 2, 1)
        t = base + lift * (light[0] * (X - cx) / hx + light[1] * (Y - cy) / hy)
        if bulge:
            d = cv2.distanceTransform((m[s] > .5).astype(np.uint8), cv2.DIST_L2, 5); t -= bulge * np.exp(-d / (min(hx, hy) * .30))
        for f in folds:
            q, w, k = f[:3]; d, u = side(q, (x0, y0, x1, y1)); w = w * (.45 + .75 * u) if len(f) < 4 else w * np.interp(u, [0, 1], f[3]); e = ss(0, .10, u) * ss(1.0, .9, u)
            r = d / w; t += k * e * (-1.05 * np.exp(-((r - .28) / .42)**2) + .62 * np.exp(-((r + .75) / .62)**2) - .22 * np.exp(-((r - 1.3) / .8)**2))
        for a in spots: t += a[4] * np.exp(-(((X - a[0]) / a[2])**2 + ((Y - a[1]) / a[3])**2))
        if shade is not None: t += shade[s]
        rag = dry(dirn, seed=3 + seed % 3)[s]; t = t + rag * .026 * amp + (BIG[s] - .5) * .34
        v = ramp(col, steps(t, rag, n)); hue = (NZ[s] - .5)[..., None] * c(.05, -.01, .03) * (.25 + v.mean(2, keepdims=True) * 1.6); v = np.clip(v + hue, 0, 1)
        mm = m[s][..., None]; self.rgb[s] = self.rgb[s] * (1 - mm) + v * mm; self.a[s] = np.maximum(self.a[s], m[s])
        self.ink *= 1 - m; self.fine *= 1 - m; self.glow *= (1 - m)[..., None]
        if ink: self.outline(pts, ink, seed)
        return m

    def outline(self, pts, w, seed=0, loose=.35):
        """Kontur tuszem: zmienna grubość, przerwy, gdzieniegdzie druga kreska obok."""
        p = np.array(pts, np.float32); p = np.vstack([p, p[:1]]); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
        n = int(d[-1] / 4) + 2; u = np.linspace(0, d[-1], n); q = np.c_[np.interp(u, d, p[:, 0]), np.interp(u, d, p[:, 1])]; r = np.random.default_rng(seed + n)
        i = 0
        while i < n - 6:
            k = min(int(r.integers(26, 80)), n - i); z = q[i:i + k:4] + r.normal(0, .5, (len(q[i:i + k:4]), 2))
            if len(z) > 2:
                self.stroke(z, w * .35, w * .30, w * r.uniform(.75, 1.4), 1., seed + i)
                if r.random() < loose: self.stroke(z + r.uniform(-w, w, 2) * 1.0 + np.linspace(-1, 1, len(z))[:, None] * r.uniform(-3, 3, 2), .4, .4, w * .38, .75, seed + i + 1)
            i += k - 5

    def stroke(self, pts, w0, w1, mid=None, a=1., seed=0, clip=None):
        m = poly(ribbon(pts, w0, w1, mid, seed)) * a; self.ink = np.maximum(self.ink, m if clip is None else m * clip)

    def put(self, o, k, deg, at):
        """Wkleja inne płótno pomniejszone k razy i obrócone wokół punktu."""
        M = cv2.getRotationMatrix2D(at, deg, k); f = lambda q: cv2.warpAffine(q.astype(np.float32), M, (W, H), flags=cv2.INTER_AREA)
        a = np.clip(f(o.a), 0, 1); rgb = f(o.rgb * o.a[..., None]); i = np.maximum(a, f(o.ink)); b = a[..., None]
        self.rgb = self.rgb * (1 - b) + rgb; self.a = np.maximum(self.a, a); self.glow = self.glow * (1 - b) + f(o.glow)
        self.ink = np.maximum(self.ink * (1 - i), f(o.ink)); self.fine = np.maximum(self.fine * (1 - a), f(o.fine)); return M

    def lines(self, ls, clip=None, seed=0):
        for i, l in enumerate(ls): self.stroke(l[0], .5, .4, l[1], l[2] if len(l) > 2 else .9, seed + i, clip)

    def hatch(self, p, q, n, ln, deg, w=1.6, a=.75, clip=None, seed=0):
        """Szraf: n krótkich kresek od p do q."""
        r = np.random.default_rng(seed); e = np.deg2rad(deg)
        for t in np.linspace(0, 1, n):
            b = c(*p) * (1 - t) + c(*q) * t + r.normal(0, 1.5, 2); g = c(np.cos(e), np.sin(e)) * ln * r.uniform(.6, 1.15); nr = c(-g[1], g[0]) * r.uniform(.04, .12)
            self.stroke([b - g / 2, b + nr, b + g / 2], .5, .3, w * r.uniform(.7, 1.3), a, seed, clip)

    def light(self, pts, w0, w1, mid, col, a=.9, seed=0, clip=None):
        """Kryjące pociągnięcie jasnej farby (na wierzchu)."""
        m = poly(ribbon(pts, w0, w1, mid, seed, .3)) * a * np.clip(.75 + dry(40, 18)[...] * .35, 0, 1); m = m if clip is None else m * clip
        self.rgb = self.rgb * (1 - m[..., None]) + c(*col) * m[..., None]; self.ink *= 1 - m; self.fine = np.maximum(self.fine, m * .7)


NZ = noise(150, 150, 21); BIG = noise(95, 150, 27)


@njit(cache=True)
def _strokes(cv, ref, ang, px, py, ln, wd, jit, tex, seed, op):
    np.random.seed(seed); h, w, ch = cv.shape; th, tw = tex.shape; r = np.zeros(4)
    for i in range(len(px)):
        x, y = int(px[i]), int(py[i])
        if ref[y, x, 3] < .02 and cv[y, x, 3] < .02: continue
        a = ang[y, x] + jit[i, 0]; l = ln * (1 + jit[i, 1]); b = wd * (1 + jit[i, 2] * .6)
        ca, sa = np.cos(a), np.sin(a); R = int(max(l, b)) + 2; k = 1 + jit[i, 3] * .16; hue = jit[i, 4] * .018 * ref[y, x, 3]
        r[0] = ref[y, x, 0] * k + hue; r[1] = ref[y, x, 1] * k; r[2] = ref[y, x, 2] * k - hue; r[3] = ref[y, x, 3]
        cu = jit[i, 5] * .30 / l; ty = np.random.randint(th); tx = np.random.randint(tw)
        for q in range(max(0, y - R), min(h, y + R + 1)):
            for p in range(max(0, x - R), min(w, x + R + 1)):
                u = (p - x) * ca + (q - y) * sa; v = -(p - x) * sa + (q - y) * ca - cu * u * u
                du = 1 - abs(u) / l; dv = 1 - abs(v) / b
                if du <= 0 or dv <= 0: continue
                t = tex[(ty + int(v * 1.3 + 500)) % th, (tx + int(u * .28 + 500)) % tw]
                m = min(1., du * 3.2) * min(1., dv * b * .8); m = m * op * min(1., max(0., t * 1.9 + du * .9 - .55)); s = 1 + (t - .5) * .18
                for j in range(3): cv[q, p, j] += (r[j] * s - cv[q, p, j]) * m
                cv[q, p, 3] += (r[3] - cv[q, p, 3]) * m


BR = [(18, 54, 10, 0, .9), (10, 34, 6, .018, .9), (5.5, 21, 3.8, .028, .9), (3, 12, 2.3, .042, .9), (1.7, 7, 1.5, .07, .85)]
def brush(src, layers=BR, seed=11):
    """Ten sam pędzel co tła plansz (bosscard_main/paint.py): całość złożona z pociągnięć, src = RGBA premultiplikowane."""
    f = src[..., :3].mean(2) + src[..., 3] * .15; gr = gb(f, 2); gx, gy = cv2.Sobel(gr, cv2.CV_32F, 1, 0), cv2.Sobel(gr, cv2.CV_32F, 0, 1)
    J = [gb(q, 7) for q in (gx * gx, gy * gy, gx * gy)]; base = (noise(300, 240, 12) - .5) * 3.2; bw = 1.2e-4
    ang = .5 * np.arctan2(-2 * J[2] + bw * np.sin(2 * base), (J[1] - J[0]) + bw * np.cos(2 * base)).astype(np.float32)
    tex = cv2.GaussianBlur(rs.random((256, 256)).astype(np.float32), (0, 0), sigmaX=2.2, sigmaY=.7); tex = np.clip((tex - tex.mean()) / tex.std() * .24 + .5, 0, 1)
    cvs = gb(src, 10).copy()
    for i, (wd, ln, step, thr, op) in enumerate(layers):
        ref = cv2.GaussianBlur(src, (0, 0), max(.3, wd * .34)); err = cv2.GaussianBlur(np.abs(cvs - ref).sum(2) / (ref[..., :3].mean(2) * 2.2 + .15), (0, 0), wd * .4)
        a, b = np.meshgrid(np.arange(0, W, step), np.arange(0, H, step)); px = np.clip(a.ravel() + rs.uniform(-.6, .6, a.size) * step, 0, W - 1); py = np.clip(b.ravel() + rs.uniform(-.6, .6, a.size) * step, 0, H - 1)
        keep = err[py.astype(int), px.astype(int)] > thr; px, py = px[keep], py[keep]; o = rs.permutation(len(px)); jit = np.clip(rs.normal(0, .33, (len(px), 6)), -.65, .65); jit[:, 0] *= .5
        _strokes(cvs, ref.astype(np.float32), ang, px[o], py[o], float(ln), float(wd), jit, tex, seed + i, op)
    return cvs


def finish(cv, ink_a=.9, wob=5., keep=.25, relief=.45):
    """Pędzel, potem tusz i światła na wierzch; zwraca RGBA premultiplikowane."""
    src = np.dstack([cv.rgb * cv.a[..., None], cv.a]).astype(np.float32); dx = (noise(120, 120, 1) - .5) * wob; dy = (noise(120, 120, 3) - .5) * wob
    mv = lambda q: cv2.remap(q.astype(np.float32), xx + dx, yy + dy, cv2.INTER_LINEAR)
    src, ink, fine, glow = mv(src), mv(cv.ink), mv(cv.fine), mv(cv.glow); p = brush(src); k = (keep + (1 - keep) * fine * .8)[..., None]; p = p * (1 - k) + src * k
    r = p[..., :3].mean(2); rel = np.clip(r - gb(r, 1.6), -.12, .12); p[..., :3] += (np.roll(rel, (1, 1), (0, 1)) * -relief + rel * relief)[..., None]
    p[..., 3] = np.clip((p[..., 3] - .06) / .88, 0, 1); p[..., :3] = np.minimum(np.maximum(p[..., :3], 0), 1)
    grain = np.clip(.95 + dry(60, 10, 8) * .16, .35, 1); i = np.clip(ink * grain * ink_a, 0, 1)[..., None]
    p = p * (1 - i) + np.concatenate([INK, [1.]]).astype(np.float32) * i; p[..., :3] = np.clip(p[..., :3] + glow, 0, 1); p[..., 3] = np.maximum(p[..., 3], np.clip(glow.max(2) * 1.3, 0, 1) * 0 + p[..., 3])
    return np.clip(p, 0, 1).astype(np.float32)


def load(path):
    from PIL import Image
    return np.asarray(Image.open(path).convert('RGBA'), np.float32) / 255


def pre(q): return np.dstack([q[..., :3] * q[..., 3:4], q[..., 3]])


def save(p, path, rgb=False):
    from PIL import Image
    a = p[..., 3:4]; q = np.dstack([np.where(a > .004, p[..., :3] / np.maximum(a, .004), p[..., :3]), a])
    q = (np.clip(q, 0, 1) * 255 + rs.uniform(-.5, .5, (H, W, 1))).round().clip(0, 255).astype(np.uint8); q[..., 3][a[..., 0] < .004] = 0
    Image.fromarray(q[..., :3] if rgb else q).save(path, optimize=True)


def whole(stare, name, boss):
    """Cała plansza: nietknięte tło, dym i przód + nowa postać."""
    full = pre(load(f'{stare}/{name}_tlo.png'))
    for t in (boss, pre(load(f'{stare}/{name}_dym.png')), pre(load(f'{stare}/{name}_przod.png'))): full = t + full * (1 - t[..., 3:4])
    return full
