"""Wspólne narzędzia podglądu „wygrane v2" (nowoczesna, gładka, mroczna prezentacja wygranych automatu).
Barwy wyłącznie z 21 tokenów palety (assets/palette/tokens.json) i ich przejść (lerp). Bez mieszania addytywnego –
każda poświata to przejście tła w kolor tokenu, więc wynik zawsze leży „między" tłem a paletą.
Podgląd do oceny, NIE trafia do gry (gra bierze taśmy z assets/anim/)."""
import json, math, os, subprocess
import numpy as np, cv2
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../../..'))
W, H, FPS = 1920, 1080, 60


def _tok():
    d = json.load(open(os.path.join(ROOT, 'assets/palette/tokens.json')))
    out = {}
    for t in d['color']['tokens']:
        v = t['value']
        if v.startswith('#'):
            out[t['name']] = np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255.0
    return out


P = _tok()


# ------------------------------------------------------------------ easing
def clamp01(x): return max(0.0, min(1.0, x))
def ease_out_expo(t): t = clamp01(t); return 1.0 if t >= 1 else 1 - 2 ** (-10 * t)
def ease_in_expo(t): t = clamp01(t); return 0.0 if t <= 0 else 2 ** (10 * t - 10)
def ease_out_cubic(t): t = clamp01(t); return 1 - (1 - t) ** 3
def ease_in_cubic(t): t = clamp01(t); return t ** 3
def ease_io(t): t = clamp01(t); return t * t * (3 - 2 * t)
def seg(t, a, b): return clamp01((t - a) / (b - a)) if b > a else float(t >= a)
def punch(t, t0, amp, tau):
    """Uderzenie bez sprężynowania: skok o amp w t0 i wykładniczy powrót (ciężko, bez odbić)."""
    return 0.0 if t < t0 else amp * math.exp(-(t - t0) / tau)


def ramp(v, stops):
    """v (dowolny kształt) → kolor; stops = [(pozycja, token), ...] – przejścia między tokenami."""
    v = np.asarray(v, np.float32)
    pos = np.array([s[0] for s in stops], np.float32); cols = np.stack([P[s[1]] if isinstance(s[1], str) else s[1] for s in stops])
    out = np.empty(v.shape + (3,), np.float32)
    for c in range(3): out[..., c] = np.interp(v, pos, cols[:, c])
    return out


# ------------------------------------------------------------------ kompozycja
def blend(canvas, color, alpha, x0=0, y0=0):
    """canvas[y0:,x0:] = lerp(canvas, color, alpha). color: (3,) albo (h,w,3); alpha (h,w) 0..1. Przycina do płótna."""
    h, w = alpha.shape[:2]; Hc, Wc = canvas.shape[:2]
    if h * w > 40000:
        # przytnij do niezerowej części maski (duże maski bywają prawie puste)
        rows = np.flatnonzero(alpha.max(1) > 0.002)
        if len(rows) == 0: return
        cols = np.flatnonzero(alpha[rows[0]:rows[-1] + 1].max(0) > 0.002)
        r0, r1, c0, c1 = rows[0], rows[-1] + 1, cols[0], cols[-1] + 1
        if (r1 - r0) * (c1 - c0) < h * w * 0.8:
            alpha = alpha[r0:r1, c0:c1]
            if np.ndim(color) != 1: color = color[r0:r1, c0:c1]
            x0 += c0; y0 += r0; h, w = alpha.shape[:2]
    ax0, ay0 = max(0, -x0), max(0, -y0); cx0, cy0 = max(0, x0), max(0, y0)
    cx1, cy1 = min(Wc, x0 + w), min(Hc, y0 + h)
    if cx1 <= cx0 or cy1 <= cy0: return
    a = alpha[ay0:ay0 + cy1 - cy0, ax0:ax0 + cx1 - cx0][..., None]
    col = color if np.ndim(color) == 1 else color[ay0:ay0 + cy1 - cy0, ax0:ax0 + cx1 - cx0]
    reg = canvas[cy0:cy1, cx0:cx1]
    reg += (col - reg) * a


def over_rgba(canvas, rgba, x0, y0, alpha_mul=1.0):
    """Nałożenie warstwy RGBA (straight, float 0..1)."""
    blend(canvas, rgba[..., :3], np.clip(rgba[..., 3] * alpha_mul, 0, 1), int(round(x0)), int(round(y0)))


def over_rgba_center(canvas, rgba, cx, cy, alpha_mul=1.0, scale=1.0):
    if abs(scale - 1.0) > 1e-3:
        rgba = resize_rgba(rgba, scale)
    h, w = rgba.shape[:2]
    # przesunięcie podpikselowe – gładki ruch
    fx, fy = cx - w / 2.0, cy - h / 2.0
    ix, iy = math.floor(fx), math.floor(fy)
    rgba = shift_sub(rgba, fx - ix, fy - iy)
    over_rgba(canvas, rgba, ix, iy, alpha_mul)


def shift_sub(rgba, dx, dy):
    if abs(dx) < 1e-3 and abs(dy) < 1e-3: return rgba
    pm = premul(rgba)
    M = np.float32([[1, 0, dx], [0, 1, dy]])
    h, w = pm.shape[:2]
    pm = cv2.warpAffine(pm, M, (w + 1, h + 1), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT, borderValue=0)
    return unpremul(pm)


def premul(rgba):
    o = rgba.copy(); o[..., :3] *= o[..., 3:4]; return o


def unpremul(pm):
    o = pm.copy(); a = np.maximum(o[..., 3:4], 1e-5); o[..., :3] = np.where(o[..., 3:4] > 1e-5, o[..., :3] / a, 0); return o


def resize_rgba(rgba, s):
    h, w = rgba.shape[:2]
    nw, nh = max(1, int(round(w * s))), max(1, int(round(h * s)))
    interp = cv2.INTER_AREA if s < 1 else cv2.INTER_CUBIC
    pm = cv2.resize(premul(rgba), (nw, nh), interpolation=interp)
    pm = np.clip(pm, 0, None); pm[..., 3] = np.clip(pm[..., 3], 0, 1)
    return unpremul(pm)


def glow(canvas, mask, x0, y0, sigma, color, strength):
    """Miękka poświata: rozmyta maska → przejście tła w kolor tokenu."""
    pad = int(sigma * 3)
    m = np.pad(mask.astype(np.float32), pad)
    g = cv2.GaussianBlur(m, (0, 0), sigma)
    blend(canvas, P[color] if isinstance(color, str) else color, np.clip(g * strength, 0, 1), x0 - pad, y0 - pad)


_VIG = {}
def vignette(canvas, strength, cx=W / 2, cy=H / 2, inner=0.25, outer=0.95, color='void-deep'):
    k = (int(cx), int(cy), inner, outer)
    if k not in _VIG:
        Y, X = np.mgrid[0:H, 0:W].astype(np.float32)
        d = np.sqrt(((X - cx) / (W * 0.62)) ** 2 + ((Y - cy) / (H * 0.62)) ** 2)
        _VIG[k] = np.clip((d - inner) / (outer - inner), 0, 1) ** 1.6
    blend(canvas, P[color], _VIG[k] * strength)


_GLUT = None
GRADE = [(0.0, 'void-deep'), (0.10, 'scab-deep'), (0.22, 'scab-dark'), (0.40, 'scab'), (0.62, 'flesh-dark'), (0.85, 'bone-shade'), (1.0, 'bone')]
def grade(canvas, s, region=None):
    """Mroczne „zwolnienie": luminancja → rampa tokenów (czerń → bordo → kość), przejście o s."""
    if s <= 0: return
    x0, y0, x1, y1 = region or (0, 0, W, H)
    reg = canvas[y0:y1, x0:x1]
    global _GLUT
    if _GLUT is None: _GLUT = ramp(np.clip(np.arange(256, dtype=np.float32) / 255 * 1.15, 0, 1), GRADE)
    lum = reg @ np.array([0.3, 0.55, 0.15], np.float32)
    tgt = _GLUT[np.clip(lum * 255, 0, 255).astype(np.uint8)]
    reg += (tgt - reg) * s


def darken(canvas, s, color='void-deep', region=None):
    x0, y0, x1, y1 = region or (0, 0, W, H)
    reg = canvas[y0:y1, x0:x1]; reg += (P[color] - reg) * s


def shake_region(canvas, dx, dy, region=None):
    x0, y0, x1, y1 = region or (0, 0, W, H)
    if abs(dx) < 0.05 and abs(dy) < 0.05: return
    reg = canvas[y0:y1, x0:x1]
    M = np.float32([[1, 0, dx], [0, 1, dy]])
    canvas[y0:y1, x0:x1] = cv2.warpAffine(reg, M, (x1 - x0, y1 - y0), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)


# ------------------------------------------------------------------ szum (dym)
def fractal_noise(h, w, seed, octaves=5, base=6):
    rng = np.random.default_rng(seed); acc = np.zeros((h, w), np.float32); amp = 1.0; tot = 0
    for o in range(octaves):
        n = base * 2 ** o
        r = rng.random((max(2, h * n // w + 2), n + 2)).astype(np.float32)
        acc += cv2.resize(r, (w, h), interpolation=cv2.INTER_CUBIC) * amp; tot += amp; amp *= 0.5
    acc /= tot; acc = (acc - acc.min()) / (acc.max() - acc.min() + 1e-6)
    return acc


# ------------------------------------------------------------------ cząsteczki
class Particles:
    """kind: 'ember' (żar: alarm→blood→scab, unosi się), 'blood' (krople: blood→scab, grawitacja), 'ash' (popiół: ash-light,
    opada z kołysaniem), 'spark' (iskra cięcia: bone→alarm→blood, krótka smuga)."""
    def __init__(self, seed):
        self.rng = np.random.default_rng(seed)
        self.p = np.zeros((0, 2), np.float32); self.v = np.zeros((0, 2), np.float32)
        self.age = np.zeros(0, np.float32); self.life = np.zeros(0, np.float32)
        self.kind = np.zeros(0, np.int8); self.size = np.zeros(0, np.float32); self.ph = np.zeros(0, np.float32)

    KINDS = {'ember': 0, 'blood': 1, 'ash': 2, 'spark': 3}

    def emit(self, n, pos, vel, spread, speed, life, kind, size, pos_jit=(0, 0)):
        r = self.rng
        ang = math.atan2(vel[1], vel[0]) + r.uniform(-spread, spread, n)
        sp = r.uniform(speed[0], speed[1], n)
        v = np.stack([np.cos(ang) * sp, np.sin(ang) * sp], 1).astype(np.float32)
        p = np.array(pos, np.float32)[None] + np.stack([r.uniform(-pos_jit[0], pos_jit[0], n), r.uniform(-pos_jit[1], pos_jit[1], n)], 1)
        self.p = np.concatenate([self.p, p.astype(np.float32)]); self.v = np.concatenate([self.v, v])
        self.age = np.concatenate([self.age, np.zeros(n, np.float32)])
        self.life = np.concatenate([self.life, r.uniform(life[0], life[1], n).astype(np.float32)])
        self.kind = np.concatenate([self.kind, np.full(n, self.KINDS[kind], np.int8)])
        self.size = np.concatenate([self.size, r.uniform(size[0], size[1], n).astype(np.float32)])
        self.ph = np.concatenate([self.ph, r.uniform(0, 6.28, n).astype(np.float32)])

    def emit_line(self, n, a, b, normal_spread, speed, life, kind, size):
        r = self.rng; t = r.random(n)
        pts = np.array(a)[None] * (1 - t[:, None]) + np.array(b)[None] * t[:, None]
        d = np.array(b, np.float32) - np.array(a, np.float32); d /= (np.linalg.norm(d) + 1e-6); nrm = np.array([-d[1], d[0]])
        for i in range(n):
            s = 1 if r.random() < 0.5 else -1
            self.emit(1, pts[i], (nrm * s + d * r.uniform(-0.6, 0.6)).tolist(), normal_spread, speed, life, kind, size)

    def step(self, dt):
        if len(self.age) == 0: return
        k = self.kind
        g = np.where(k == 1, 1500.0, np.where(k == 0, -60.0, np.where(k == 2, 35.0, 500.0))).astype(np.float32)
        drag = np.where(k == 2, 2.2, np.where(k == 0, 1.6, np.where(k == 3, 3.5, 0.6))).astype(np.float32)
        self.v[:, 1] += g * dt
        self.v *= np.exp(-drag * dt)[:, None]
        sway = np.where(k == 2, np.sin(self.age * 3 + self.ph) * 25, np.where(k == 0, np.sin(self.age * 6 + self.ph) * 18, 0)).astype(np.float32)
        self.p[:, 0] += (self.v[:, 0] + sway) * dt; self.p[:, 1] += self.v[:, 1] * dt
        self.age += dt
        keep = self.age < self.life
        for n in ('p', 'v', 'age', 'life', 'kind', 'size', 'ph'): setattr(self, n, getattr(self, n)[keep])

    def draw(self, canvas, alpha_mul=1.0):
        if len(self.age) == 0: return
        # warstwy: jedna maska na przedział koloru, rysowane cv2 z antyaliasingiem i podpikselem (shift=4)
        buckets = {}
        k = self.kind; u = self.age / self.life
        for i in range(len(u)):
            kind = k[i]; ui = float(u[i])
            if kind == 0:   # żar
                col = 'alarm' if ui < 0.25 else ('blood' if ui < 0.6 else 'scab')
                a = (1 - ui) * (0.6 + 0.4 * math.sin(self.age[i] * 30 + self.ph[i]) ** 2)
                tail = 0.035
            elif kind == 1:  # krew
                col = 'blood' if ui < 0.55 else 'scab'; a = 1.0 - ease_in_cubic(ui); tail = 0.022
            elif kind == 2:  # popiół
                col = 'ash-light' if self.ph[i] < 3.5 else 'flesh-dark'; a = 0.85 * (1 - ui) * min(1, ui * 6); tail = 0.0
            else:            # iskra
                col = 'bone' if ui < 0.2 else ('alarm' if ui < 0.55 else 'blood'); a = 1 - ui; tail = 0.03
            a *= alpha_mul
            if a <= 0.02: continue
            buckets.setdefault((col, round(a * 8) / 8), []).append((i, tail))
        for (col, a), items in buckets.items():
            xs = [self.p[i, 0] for i, _ in items]; ys = [self.p[i, 1] for i, _ in items]
            x0, y0 = int(min(xs)) - 40, int(min(ys)) - 40; x1, y1 = int(max(xs)) + 40, int(max(ys)) + 40
            x0, y0 = max(x0, -40), max(y0, -40); x1, y1 = min(x1, W + 40), min(y1, H + 40)
            if x1 <= x0 or y1 <= y0: continue
            m = np.zeros((y1 - y0, x1 - x0), np.uint8)
            for i, tail in items:
                px, py = self.p[i] - (x0, y0); s = float(self.size[i])
                if tail > 0:
                    qx, qy = px - self.v[i, 0] * tail, py - self.v[i, 1] * tail
                    cv2.line(m, (int(px * 16), int(py * 16)), (int(qx * 16), int(qy * 16)), 255, max(1, int(round(s))), cv2.LINE_AA, 4)
                else:
                    cv2.circle(m, (int(px * 16), int(py * 16)), int(s * 8), 255, -1, cv2.LINE_AA, 4)
            blend(canvas, P[col], m.astype(np.float32) / 255.0 * a, x0, y0)


# ------------------------------------------------------------------ pęknięcia
def make_cracks(seed, origin, n, length, spread=math.pi, base_ang=0.0, branch=0.35):
    """Lista polilinii (punkty + długość narastająca) – rozgałęzione pęknięcia od punktu."""
    r = np.random.default_rng(seed); out = []
    def walk(p, ang, L, depth):
        pts = [p]; acc = [0.0]; step = 7.0; tot = 0.0
        while tot < L:
            ang += r.normal(0, 0.35); q = (pts[-1][0] + math.cos(ang) * step, pts[-1][1] + math.sin(ang) * step)
            pts.append(q); tot += step; acc.append(tot)
            if depth < 2 and r.random() < branch * step / 40:
                walk(q, ang + r.choice([-1, 1]) * r.uniform(0.4, 0.9), (L - tot) * r.uniform(0.3, 0.6), depth + 1)
        out.append((np.array(pts, np.float32), np.array(acc, np.float32), depth))
    for i in range(n):
        walk(origin, base_ang + (i / n - 0.5) * 2 * spread + r.normal(0, 0.2), length * r.uniform(0.6, 1.0), 0)
    return out


def draw_cracks(canvas, cracks, grow, alpha=1.0, ember=0.0, thick=1):
    """grow 0..1 – odsłonięta część; ember – żar w szczelinie (blood/alarm)."""
    if alpha <= 0: return
    allp = np.concatenate([c[0] for c in cracks]); x0, y0 = int(allp[:, 0].min()) - 12, int(allp[:, 1].min()) - 12
    x1, y1 = int(allp[:, 0].max()) + 12, int(allp[:, 1].max()) + 12
    mk = np.zeros((y1 - y0, x1 - x0), np.uint8); me = np.zeros_like(mk)
    for pts, acc, depth in cracks:
        lim = grow * acc[-1] * (1.0 if depth == 0 else 0.9)
        k = int(np.searchsorted(acc, lim)) + 1
        if k < 2: continue
        q = ((pts[:k] - (x0, y0)) * 16).astype(np.int32)
        th = (2 if depth == 0 else 1) * thick
        cv2.polylines(mk, [q], False, 255, th, cv2.LINE_AA, 4)
        if ember > 0 and depth < 2: cv2.polylines(me, [q], False, 255, max(1, thick - 1) if depth == 0 else 1, cv2.LINE_AA, 4)
    mf = mk.astype(np.float32) / 255
    if ember > 0:
        glow(canvas, me.astype(np.float32) / 255, x0, y0, 4, 'blood', 0.9 * ember * alpha)
    blend(canvas, P['ink'], mf * alpha, x0, y0)
    if ember > 0:
        blend(canvas, P['alarm'] if ember > 0.6 else P['blood'], me.astype(np.float32) / 255 * ember * alpha, x0, y0)


# ------------------------------------------------------------------ dym
class Smoke:
    def __init__(self, seed, n, center, radius, spread, color='ash-light', up=-40):
        r = np.random.default_rng(seed)
        self.noise = fractal_noise(256, 256, seed + 7, 4, 3)
        self.blobs = [dict(x=center[0] + r.uniform(-spread[0], spread[0]), y=center[1] + r.uniform(-spread[1], spread[1]),
                           r=radius * r.uniform(0.6, 1.2), vx=r.uniform(-30, 30), vy=up * r.uniform(0.5, 1.2),
                           ph=r.uniform(0, 1)) for _ in range(n)]
        self.color = color
        Y, X = np.mgrid[0:256, 0:256].astype(np.float32)
        self.g = np.clip(1 - np.sqrt((X - 128) ** 2 + (Y - 128) ** 2) / 128, 0, 1) ** 1.5

    def draw(self, canvas, t, alpha):
        if alpha <= 0.01: return
        for b in self.blobs:
            rr = b['r'] * (1 + 0.5 * t); x = b['x'] + b['vx'] * t; y = b['y'] + b['vy'] * t
            s = int(rr * 2)
            if s < 4: continue
            off = int((b['ph'] + t * 0.15) * 256) % 256
            base = self.g * (0.35 + 0.9 * np.roll(self.noise, off, 0))
            m = cv2.resize(base, (s, s), interpolation=cv2.INTER_LINEAR) * alpha * 0.45
            blend(canvas, P[self.color], np.clip(m, 0, 1), int(x - s / 2), int(y - s / 2))


# ------------------------------------------------------------------ łańcuch
def draw_chain(canvas, x, y_top, y_bot, sway=0.0, pitch=26, phase=0.0):
    """Łańcuch z ogniw (żelazo: panel/ash-light/void), od y_top do y_bot, kołysanie = kąt w radianach wokół y_top."""
    L = y_bot - y_top
    if L <= 4: return
    pad = 30
    wbox = int(abs(math.sin(sway)) * L) + 2 * pad + 20
    x0, y0 = int(x - wbox / 2), int(y_top - pad)
    hh = int(L + 2 * pad)
    pm = np.zeros((hh, wbox, 4), np.float32)
    n = int(L / pitch) + 2
    lay_fill = np.zeros((hh, wbox), np.uint8); lay_out = np.zeros_like(lay_fill); lay_hi = np.zeros_like(lay_fill)
    for i in range(n):
        s = (i * pitch + (phase % 1) * 0) / max(L, 1)
        d = i * pitch
        if d > L + pitch * 0.3: break
        cx = x + math.sin(sway) * d - x0; cy = y_top + math.cos(sway) * d - y0
        ang = math.degrees(sway) + 90
        c = (int(cx * 16), int(cy * 16))
        if i % 2 == 0:
            cv2.ellipse(lay_out, c, (int(17 * 16), int(10 * 16)), ang, 0, 360, 255, 9, cv2.LINE_AA, 4)
            cv2.ellipse(lay_fill, c, (int(17 * 16), int(10 * 16)), ang, 0, 360, 255, 5, cv2.LINE_AA, 4)
            cv2.ellipse(lay_hi, (c[0] - 16 * 2, c[1] - 16 * 2), (int(15 * 16), int(8 * 16)), ang, 200, 300, 255, 2, cv2.LINE_AA, 4)
        else:
            cv2.ellipse(lay_out, c, (int(17 * 16), int(4 * 16)), ang, 0, 360, 255, 8, cv2.LINE_AA, 4)
            cv2.ellipse(lay_fill, c, (int(16 * 16), int(3 * 16)), ang, 0, 360, 255, 4, cv2.LINE_AA, 4)
    blend(canvas, P['void-deep'], lay_out / 255.0, x0, y0)
    blend(canvas, P['panel'], lay_fill / 255.0, x0, y0)
    blend(canvas, P['flesh-dark'], lay_hi / 255.0 * 0.9, x0, y0)


# ------------------------------------------------------------------ wyjście
class Video:
    def __init__(self, path, fps=FPS):
        self.p = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(fps),
                                   '-i', '-', '-c:v', 'libx264', '-preset', 'medium', '-crf', '17', '-pix_fmt', 'yuv420p',
                                   '-movflags', '+faststart', path], stdin=subprocess.PIPE)

    def write(self, canvas):
        self.p.stdin.write(to_u8(canvas).tobytes())

    def close(self):
        self.p.stdin.close(); self.p.wait()


def to_u8(canvas): return (np.clip(canvas, 0, 1) * 255 + 0.5).astype(np.uint8)


def load(path): return np.asarray(Image.open(path).convert('RGB'), np.float32) / 255.0


_CAP = {}
def caption(canvas, text, x=24, y=1040, size=22, alpha=0.9):
    """Podpis podglądu (opis sceny, nie element gry)."""
    from PIL import ImageFont
    k = (text, size)
    if k not in _CAP:
        f = ImageFont.truetype('/usr/share/fonts/opentype/inter/Inter-SemiBold.otf', size)
        bb = f.getbbox(text); im = Image.new('L', (bb[2] + 8, bb[3] + 8)); ImageDraw.Draw(im).text((4, 4), text, 255, font=f)
        _CAP[k] = np.asarray(im, np.float32) / 255
    m = _CAP[k]
    blend(canvas, P['void-deep'], np.clip(cv2.GaussianBlur(m, (0, 0), 2) * 2.5, 0, 1) * 0.8 * alpha, x, y)
    blend(canvas, P['bone-shade'], m * alpha, x, y)
