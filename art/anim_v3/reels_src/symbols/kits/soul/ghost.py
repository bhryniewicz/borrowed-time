"""Rysunek duszy (pixel art, 1 piksel logiczny = 3 px) – parametryczny, do klatek animacji."""
import sys, os, math
import numpy as np, cv2
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
SYMS = os.path.dirname(os.path.dirname(HERE)); MOCK = os.path.dirname(SYMS)
for p in (SYMS, MOCK):
    if p not in sys.path: sys.path.insert(0, p)
from kit import Sym, ramp, hexc, VOID, PX
import common as C

# rampa widmowej zieleni (COLOR = #60d684 jest tonem 3)
G = ramp('#123826', '#1d6a44', '#2fa664', '#60d684', '#a6f2b6')
GD = ramp('#0c241a', '#123826', '#1d6a44', '#2fa664')          # aura / tył
HOLE = hexc('#07160f')                                         # oczodoły i usta
HOLE2 = hexc('#0f2c1f')
WHITE = hexc('#ecffe9')
LW, LH = 57, 71                                                # kanwa logiczna klatek (171x213 px)
CX, CY = 27.0, 36.0                                            # kotwica = środek obwiedni pozy spoczynkowej

REST = dict(sy=1.0, lift=0.0, sway=0.0, tail=0.0, mouth=0.55, eyes=1.0, arms=0.0, aura=0.0, glow=0, flash=0.0, lean=0.0, seed=0, blink=False, sparks=1.0)

def draw(p=None, canvas=(LW, LH), anchor=(CX, CY)):
    q = dict(REST);
    if p: q.update(p)
    s = Sym(canvas[0], canvas[1], seed=3)
    ax, ay = anchor
    sy = q['sy']; sx = 1.0 / math.sqrt(sy)
    ly = ay + q['lift']
    lean = q['lean']
    def P(x, y, r):       # lokalne -> kanwa, ze ściskaniem względem dołu ciała (y=+18)
        yy = 18 + (y - 18) * sy
        return (ax + x * sx + lean * (18 - y) / 36.0 * 6, ly + yy, r * (sx if abs(x) > 3 or True else 1))
    tw = q['tail']
    spine = [(-2, -8, 10.6), (-1.2, 1.5, 8.6), (1.5 + tw * 0.6, 9.5, 5.6), (6.5 + tw * 1.8, 15.2, 3.0), (11.0 + tw * 2.6, 17.2 - abs(tw) * 0.4, 1.7), (13.8 + tw * 3.0, 15.6 - tw * 0.8, 0.85)]
    body = s.chain([P(*v) for v in spine])
    body |= s.chain([P(0.5, -17.0, 2.6), P(3.2 + tw * 0.5, -19.6, 1.3), P(5.6 + tw * 0.9, -20.4, 0.55)])            # czubek-płomyk
    body |= s.chain([P(7.2, 3.5, 2.2), P(10.2 + tw * 0.6, 6.6, 0.6)]) | s.chain([P(-9.6, 3.0, 1.8), P(-11.4, 6.2, 0.5)])   # strzępy
    # aura – płomienne języki za ciałem
    if q['aura'] > 0.02:
        rs = np.random.RandomState(100 + q['seed'])
        a = q['aura']; m = np.zeros_like(body)
        sw = q['sway']
        for i, (bx, by, ln, w) in enumerate(((-10.5, -9, 7, 3.4), (-6.5, -15.5, 11, 3.8), (-1, -18, 8, 3.2), (4.5, -15.5, 12, 3.9), (8, -8, 7, 3.2), (-9.5, 2, 6, 2.8), (7.5, 3, 7, 2.9))):
            L = ln * a * rs.uniform(0.6, 1.15); dx = (bx * 0.12 + sw * 2.2 + rs.uniform(-1.2, 1.2)) * a
            m |= s.chain([P(bx, by + 2, w * (0.55 + 0.45 * a)), P(bx + dx * 0.5, by - L * 0.55, w * 0.55 * (0.5 + 0.5 * a)), P(bx + dx * 1.6, by - L, 0.5)])
        m &= ~body
        s.part(m | body, GD, R=5, bulge=0.8, l=(-0.3, -0.5, 0.8), th=[0.2, 0.55, 0.85])
    # ręce
    if q['arms'] > 0.02:
        a = q['arms']
        for side in (-1, 1):
            sh = (-2 + side * 8.5, 0.5); el = (sh[0] + side * (3.5 + 1.5 * a), sh[1] - 1 - 5.5 * a); hd = (el[0] + side * (1.0 - 0.5 * a), el[1] - 2 - 4.5 * a)
            body |= s.chain([P(sh[0], sh[1], 3.0), P(el[0], el[1], 2.1), P(hd[0], hd[1], 1.25)])
    s.part(body, G, R=9.5, bulge=0.95, noise=0.05, l=(-0.42, -0.56, 0.72), th=[0.16, 0.45, 0.70, 0.92])
    # jaśniejszy rdzeń wokół twarzy
    core = s.chain([P(-2.6, -9, 5.4), P(-2.0, 0, 3.4)])
    s.shift(core, +1)
    # cień pod głową (zaznaczenie „szyi”) i ciemny ogon
    s.shift(s.chain([P(3.5, 3.5, 3.2), P(6.5, 9.5, 2.2)]), -1)
    s.shift(s.chain([P(-6.5, 4.5, 1.0), P(-3.5, 10.5, 0.9), P(2.5 + tw, 14.0, 0.8)]), +1)          # smuga światła po brzuchu do ogona
    # twarz
    e = q['eyes']; mo = q['mouth']
    hx, hy = P(-2.6, -9.5, 0)[:2]
    k = sx; ky = sy
    if q['blink']:
        for side in (-1, 1):
            s.fill(s.rect(hx + side * 4.2 * k - 2.2 * k, hy - 0.5, hx + side * 4.2 * k + 2.2 * k, hy + 0.5), HOLE)
    else:
        for side in (-1, 1):
            ex = hx + side * 4.2 * k; ey = hy + (0.6 if side > 0 else 0.0)
            m = s.rot(s.ellipse(ex, ey, 2.25 * e * k, 3.1 * e * min(ky, 1.25)), -side * 14, ex, ey)     # smutny skos
            s.fill(m, HOLE)
            s.fill(m & s.rect(ex - 4, ey + 1.5 * e, ex + 4, ey + 6), HOLE2)
            s.fill(s.rot(s.ellipse(ex, ey - 0.4, 1.55 * e * k, 2.3 * e * min(ky, 1.25)), -side * 14, ex, ey), HOLE)
    my = hy + 7.4 * max(ky, 1.0) ** 1.6 + mo * 1.6 + (3.1 * e * min(ky, 1.25) - 3.1)
    if mo < 0.12:
        s.fill(s.rect(hx - 2.2 * k, my - 0.5, hx + 2.2 * k, my + 0.5), HOLE)
    else:
        s.fill(s.ellipse(hx + 0.2, my, (1.7 + 1.2 * mo) * k, (1.2 + 3.4 * mo) * min(ky, 1.3)), HOLE)
        if mo > 0.9: s.fill(s.ellipse(hx + 0.2, my + 1.2 * mo, (0.9 + 0.5 * mo) * k, 1.4 * mo), HOLE2)
    # błysk na czole (światło z lewej-góry)
    fx, fy = P(-8.2, -14.0, 0)[:2]
    s.px([(int(round(fx)), int(round(fy))), (int(round(fx)) + 1, int(round(fy)) - 1), (int(round(fx)) - 1, int(round(fy)) + 1)], G[4])
    s.px([(int(round(fx)), int(round(fy)) - 1)], WHITE)
    # iskry – oderwane strzępy
    if q['sparks'] > 0:
        for (x, y, big) in ((12.5, -7.0, 1), (-13.0, 9.5, 0), (10.5, -14.5, 0)):
            px_, py_ = P(x, y, 0)[:2]; px_, py_ = int(round(px_)), int(round(py_))
            if big: s.px([(px_, py_), (px_ + 1, py_), (px_, py_ + 1), (px_ + 1, py_ + 1)], G[3]); s.px([(px_, py_)], G[4])
            else: s.px([(px_, py_)], G[3])
    if q['glow']:
        s.shift(np.ones((canvas[1], canvas[0]), bool), q['glow'])
    if q['flash'] > 0:
        sel = s.a.copy()
        hol = (s.rgb == np.array(HOLE, np.uint8)).all(-1) | (s.rgb == np.array(HOLE2, np.uint8)).all(-1)
        f = q['flash']
        col = np.array(WHITE, np.float32)
        s.rgb[sel & ~hol] = (s.rgb[sel & ~hol] * (1 - f) + col * f).astype(np.uint8)
    return s

def finish_full(s, shadow=True):
    """Jak Sym.finish, ale bez przycinania (stała kanwa -> stała kotwica)."""
    a = s.a.astype(np.uint8)
    k4 = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)
    out = cv2.dilate(a, k4) > 0
    res = np.zeros(a.shape + (4,), np.uint8)
    if shadow:
        sh = np.roll(np.roll(out, 1, 0), 1, 1); res[sh] = (0x0d, 0x0c, 0x0f, 110)
    res[out] = VOID + (255,)
    res[a > 0, :3] = s.rgb[a > 0]; res[a > 0, 3] = 255
    return res

def grade(hi, sat=0.97, tint=(0.97, 0.97, 0.97), soften=0.6, pad=1):
    """Obróbka końcowa jak grade() w draw.py (zmiękczenie krawędzi jak w boczny.png); zieleń zostaje nasycona."""
    a = np.asarray(hi).astype(np.float32)
    a = np.pad(a, ((pad, pad), (pad, pad), (0, 0)))
    g = a[..., :3].mean(-1, keepdims=True)
    a[..., :3] = (g + (a[..., :3] - g) * sat) * np.array(tint, np.float32)
    pm = a.copy(); pm[..., :3] *= pm[..., 3:4] / 255.0
    pm = cv2.GaussianBlur(pm, (0, 0), soften)
    al = np.clip(pm[..., 3:4], 1e-3, 255)
    pm[..., :3] = pm[..., :3] / (al / 255.0)
    return np.clip(pm + 0.5, 0, 255).astype(np.uint8)

def render(p=None, crop=False):
    lo = finish_full(draw(p))
    hi = grade(np.repeat(np.repeat(lo, PX, 0), PX, 1))          # pad=1 -> przesunięcie o 1 px
    if crop:                                                    # przycięcie PO obróbce: identyczne piksele jak na pełnej kanwie
        ys, xs = np.where(lo[..., 3] > 0)
        hi = hi[ys.min() * PX:(ys.max() + 1) * PX + 2, xs.min() * PX:(xs.max() + 1) * PX + 2]
    return hi

if __name__ == "__main__":
    import time
    render(); t = time.time(); b = render(None, crop=True); print('base', b.shape, '%.0f ms' % ((time.time() - t) * 1000))
    lo = finish_full(draw()); ys, xs = np.where(lo[..., 3] > 0)
    print('bbox logical x', xs.min(), xs.max(), 'y', ys.min(), ys.max(), 'center', (xs.min() + xs.max() + 1) / 2, (ys.min() + ys.max() + 1) / 2, 'canvas center', LW / 2, LH / 2)
    poses = [None, dict(blink=True), dict(sy=0.8, mouth=0.05, eyes=0.8), dict(sy=1.2, lift=-7, mouth=1.5, eyes=1.3, arms=1, aura=1, flash=0.0), dict(sy=1.2, lift=-7, mouth=1.5, eyes=1.3, arms=1, aura=1, flash=0.8),
             dict(sy=1.1, lift=-4, mouth=1.1, arms=0.7, aura=0.6, tail=1, seed=2), dict(sy=1.05, lift=-4, mouth=0.8, arms=0.4, aura=0.5, tail=-1, seed=5), dict(glow=1)]
    tile = np.asarray(Image.open(C.SRC).convert('RGB'))[590:770, 352:514]
    sh = np.zeros((700, len(poses) * 3 * 0 + len(poses) * 380, 3), np.uint8) + 30
    for i, p in enumerate(poses):
        im = render(p)
        bg = cv2.resize(tile, (380, 420), interpolation=cv2.INTER_NEAREST).copy()
        big = cv2.resize(im, (im.shape[1] * 2, im.shape[0] * 2), interpolation=cv2.INTER_NEAREST)
        C.blit_rgba(bg, big, 190 - big.shape[1] / 2, 210 - big.shape[0] / 2)
        sh[:420, i * 380:(i + 1) * 380] = bg[:420]
        bg2 = tile.copy(); C.blit_rgba(bg2, im, 81 - im.shape[1] / 2, 90 - im.shape[0] / 2)
        sh[440:440 + 180, i * 380:i * 380 + 162] = bg2
        sm = cv2.resize(bg2, (97, 108), interpolation=cv2.INTER_AREA); sh[440:548, i * 380 + 180:i * 380 + 277] = sm
    Image.fromarray(sh[:660]).save(os.path.join(HERE, 'poses.png'))
