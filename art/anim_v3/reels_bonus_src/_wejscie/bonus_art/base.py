"""Wspólne narzędzia szkiców maszyny bonusowej (poza repo)."""
import sys, os, math, numpy as np, cv2
from PIL import Image
MOCK = os.path.join(os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', '..', '..')), 'art', 'anim_v3', 'reels_src')   # dawniej scratchpad/mock (kit.py identyczny)
sys.path.insert(0, MOCK + '/symbols'); sys.path.insert(0, MOCK)
from kit import Sym, ramp, hexc, VOID, PX, SS
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', '..', '..'))
OUT = os.path.dirname(os.path.abspath(__file__))
SRC = REPO + '/art/boczny.png'
W, H = 869, 1810

BONE = ramp('#5d4a52', '#8a6a6c', '#b18b8b', '#d8b5b5', '#f3d8d8')
IVORY = ramp('#4a3c3e', '#7a655e', '#a89080', '#d2bea6', '#f0e4cc')
BLOOD = ramp('#2e0f13', '#5e1418', '#8c181b', '#b01d1d', '#d6453c')
GOLD = ramp('#35241a', '#64431f', '#93692b', '#c0963f', '#e4c877')
GOLDB = ramp('#3e2a14', '#7a5420', '#b0822e', '#dcb048', '#f8e490')
STEEL = ramp('#2c2b37', '#4b4a5a', '#77758a', '#a7a5b8', '#d6d4e0')
IRON = ramp('#17161b', '#24232a', '#353441', '#4b4a5a', '#6d6b7e')
WAX = ramp('#330a1a', '#5c0f26', '#8a1432', '#b51e3e', '#dc4d5c')
WAXR = ramp('#3a0a0e', '#6e1214', '#9c1a18', '#c42a20', '#e8604a')
FIRE = ramp('#b8201f', '#e2571e', '#f59a2a', '#fbd35a', '#fff4c0')
HORN = ramp('#120c0e', '#2a1a1c', '#4a2a28', '#7a4a3a', '#b08060')
OBS = ramp('#0e0a0c', '#1e1216', '#3a1a1c', '#642420', '#98382a')
SOUL = ramp('#56615c', '#8fa594', '#c2d4bf', '#e6efdd', '#f8fbf0')
GREEN = ramp('#2f5a34', '#4f8a4c', '#74b563', '#9ad37f', '#c9f0a8')
WOOD = ramp('#241619', '#3a2024', '#553034', '#70433f', '#8e5c50')
GLASS = ramp('#1f1e27', '#2c2b37', '#3c3b4b', '#57566a', '#8a889c')
SAND = ramp('#7a5a4a', '#b08a6a', '#d8b58a', '#f0d8b0')
PARCH = ramp('#5a4634', '#8a6e4e', '#b89a6c', '#d8c090', '#f0e0b8')
DEEP = hexc('#0d0c0f')


def fin(s, shadow=True, outline=True):
    """Jak Sym.finish, ale zwraca też przesunięcie (logiczne) lewego górnego rogu."""
    a = s.a.astype(np.uint8)
    k4 = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)
    pad = 2
    A = np.pad(a, pad); RGB = np.pad(s.rgb, ((pad, pad), (pad, pad), (0, 0)))
    out = cv2.dilate(A, k4) > 0 if outline else A > 0
    res = np.zeros(A.shape + (4,), np.uint8)
    if shadow:
        sh = np.roll(np.roll(out, 1, 0), 1, 1)
        res[sh] = (0x0d, 0x0c, 0x0f, 110)
    res[out] = VOID + (255,)
    res[A > 0, :3] = RGB[A > 0]; res[A > 0, 3] = 255
    ys, xs = np.where(res[..., 3] > 0)
    res = res[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    im = Image.fromarray(res, 'RGBA')
    return im, (xs.min() - pad, ys.min() - pad)


def up(im, k=PX):
    return im.resize((im.width * k, im.height * k), Image.NEAREST)


def place(canvas, s, lx, ly, shadow=True, flip=False, k=PX, outline=True):
    """Wkleja Sym (układ lokalny) tak, by lokalne (0,0) trafiło w logiczne (lx,ly) płótna (×k px)."""
    im, (ox, oy) = fin(s, shadow, outline)
    if flip:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
        ox = s.lw - (ox + im.width)
    canvas.alpha_composite(up(im, k), (int((lx + ox) * k), int((ly + oy) * k)))


def pix(rows, pal):
    """Mapa znakowa -> RGBA (logiczne)."""
    h = len(rows); w = max(len(r) for r in rows)
    a = np.zeros((h, w, 4), np.uint8)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch in pal:
                c = pal[ch]; a[y, x] = tuple(c) + (255,)
    return Image.fromarray(a, 'RGBA')


def gradmap(rgb, stops, cols):
    L = rgb.astype(np.float32) @ np.array([.299, .587, .114], np.float32)
    cols = np.array(cols, np.float32)
    out = np.stack([np.interp(L, stops, cols[:, i]) for i in range(3)], -1)
    return out


def glow(a, cx, cy, r, col, strength=1.0, levels=5, k=PX):
    """Posteryzowana poświata na siatce k px (dodawana). a: float HxWx3."""
    h, w = a.shape[:2]
    y0, y1, x0, x1 = max(0, int(cy - r)), min(h, int(cy + r) + 1), max(0, int(cx - r)), min(w, int(cx + r) + 1)
    yy, xx = np.mgrid[y0:y1, x0:x1]
    yy = (yy // k) * k + k / 2; xx = (xx // k) * k + k / 2
    d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / r
    f = np.clip(1 - d, 0, 1) ** 2
    f = np.floor(f * levels + 0.35) / levels
    a[y0:y1, x0:x1] += f[..., None] * np.array(col, np.float32) * strength
    return a


def mini_skull(s, cx, cy, rp=BONE, eye=None, sc=1.0):
    """Mała czaszka ~11x12 lp na Sym s (środek cx,cy)."""
    m = s.ellipse(cx, cy - 1.2 * sc, 5.2 * sc, 4.8 * sc) | s.rect(cx - 3.2 * sc, cy + 1 * sc, cx + 3.2 * sc, cy + 5.6 * sc)
    s.part(m, rp, R=4 * sc, bulge=0.8, noise=0.1)
    for sg in (-1, 1):
        s.fill(s.ellipse(cx + sg * 2.3 * sc, cy - 0.3 * sc, 1.6 * sc, 1.7 * sc), DEEP)
        if eye is not None:
            s.px([(int(cx + sg * 2.3 * sc - 0.5), int(cy - 0.3 * sc))], eye)
    s.fill(s.poly([(cx, cy + 1.2 * sc), (cx + 0.9 * sc, cy + 2.8 * sc), (cx - 0.9 * sc, cy + 2.8 * sc)]), DEEP)
    for dx in (-1.6, 0.0, 1.6):
        x = int(round(cx + dx * sc - 0.5))
        s.px([(x, int(cy + 4 * sc)), (x, int(cy + 5 * sc))], DEEP)


def big_skull(s, ox=0, oy=0, rp=BONE, eye=('#6e1719', '#ac1717'), sc=1.0):
    """Czaszka z draw.py (40x46) przesunięta o (ox,oy) i skalowana sc."""
    X = lambda x: ox + x * sc
    Y = lambda y: oy + y * sc
    P = lambda pts: [(X(x), Y(y)) for x, y in pts]
    m = s.ellipse(X(20), Y(17), 14.5 * sc, 13 * sc) | s.ellipse(X(20), Y(25), 12.6 * sc, 6.5 * sc) | s.poly(P([(11.5, 27), (28.5, 27), (27, 37.2), (13, 37.2)])) | s.poly(P([(13.6, 36), (26.4, 36), (26.4, 41), (13.6, 41)]))
    s.part(m, rp, R=11 * sc, bulge=0.8, noise=0.16, nscale=5)
    s.shift(s.rect(X(0), Y(31.2), X(40), Y(46)) & m, -1)
    s.shift((s.poly(P([(5, 24), (11, 27.5), (12.5, 33), (9, 33)])) | s.poly(P([(35, 24), (29, 27.5), (27.5, 33), (31, 33)]))) & m, -1)
    for sg in (-1, 1):
        cx = 20 + sg * 6.6
        e = s.ellipse(X(cx), Y(21.0), 5.3 * sc, 5.4 * sc) & ~s.poly(P([(cx - sg * 9, 10), (cx + sg * 7, 10), (cx + sg * 7, 18.4), (cx - sg * 9, 15.6)]))
        s.fill(e, DEEP)
        if eye:
            ex = int(X(cx - 0.5 + sg * 0.5)); ey = int(Y(22))
            s.px([(ex, ey - 1), (ex, ey), (ex, ey + 1)], hexc(eye[0])); s.px([(ex, ey)], hexc(eye[1]))
    s.fill(s.poly(P([(20, 25.6), (23, 31), (17, 31)])), DEEP)
    for x in (15, 18, 21, 24):
        xx = int(round(X(x + 1)))
        s.px([(xx, y) for y in range(int(Y(36)), int(Y(41)))], DEEP)
    return m


def flame(s, cx, by, h=14, w=4.2):
    m = s.chain([(cx, by - w * 0.9, w), (cx + 0.6, by - h * 0.55, w * 0.55), (cx - 0.4, by - h, 0.5)])
    s.part(m, FIRE[:3], R=w, bulge=0.6, th=[-9, 0.2])
    c = s.chain([(cx, by - w * 0.8, w * 0.55), (cx + 0.3, by - h * 0.45, w * 0.25)])
    s.fill(c, FIRE[3])
    s.px([(int(cx), int(by - w * 0.8)), (int(cx), int(by - w * 0.8) - 1)], FIRE[4])


def candle(s, cx, by, h=30, w=5.5, rp=WAXR, fl=14):
    body = s.rect(cx - w, by - h, cx + w, by) | s.ellipse(cx, by - h, w, 1.6)
    drip = s.chain([(cx - w + 1.2, by - h, 1.6), (cx - w + 1.2, by - h + 9, 1.3)]) | s.chain([(cx + w - 2.4, by - h, 1.5), (cx + w - 2.4, by - h + 15, 1.2)]) | s.chain([(cx + 0.5, by - h, 1.4), (cx + 0.5, by - h + 5, 1.1)])
    pud = s.ellipse(cx, by, w + 3.5, 2.6)
    s.part(body | pud, rp, R=w, bulge=0.9, noise=0.04, l=(-0.75, -0.3, 0.5))
    s.part(drip, rp, R=1.6, bulge=1.0, bias=0.12)
    s.px([(int(cx), int(by - h) - 2), (int(cx), int(by - h) - 3)], DEEP)
    flame(s, cx + 0.5, by - h - 2, fl)


def chain_links(s, pts, rp=GOLD, step=5.0, r=2.7):
    """Łańcuch wzdłuż łamanej: na zmianę ogniwo płaskie (pierścień) i bokiem (kapsuła)."""
    seg = []
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        d = math.hypot(x1 - x0, y1 - y0); n = max(1, int(d / 0.5))
        for i in range(n): seg.append((x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n))
    seg.append(pts[-1])
    acc = 0.0; last = seg[0]; k = 0; ring = None; bar = None
    pos = [seg[0]]
    for p in seg[1:]:
        acc += math.hypot(p[0] - last[0], p[1] - last[1]); last = p
        if acc >= step: pos.append(p); acc = 0.0
    for i, (x, y) in enumerate(pos):
        j = min(i + 1, len(pos) - 1); i0 = max(i - 1, 0)
        ang = math.atan2(pos[j][1] - pos[i0][1], pos[j][0] - pos[i0][0])
        dx, dy = math.cos(ang), math.sin(ang)
        if i % 2 == 0:
            m = s.chain([(x - dx * r * 0.55, y - dy * r * 0.55, r * 0.8), (x + dx * r * 0.55, y + dy * r * 0.55, r * 0.8)]) & ~s.chain([(x - dx * r * 0.45, y - dy * r * 0.45, r * 0.3), (x + dx * r * 0.45, y + dy * r * 0.45, r * 0.3)])
            ring = m if ring is None else ring | m
        else:
            m = s.chain([(x - dx * r * 0.9, y - dy * r * 0.9, 0.75), (x + dx * r * 0.9, y + dy * r * 0.9, 0.75)])
            bar = m if bar is None else bar | m
    if bar is not None: s.part(bar, rp, R=1.0, bias=0.15)
    if ring is not None: s.part(ring, rp, R=1.2, bulge=1.0, bias=0.05)


def drip(s, x, y0, ln, r=1.6, rp=BLOOD):
    m = s.chain([(x, y0, r * 0.7), (x, y0 + ln - r, r * 0.75), (x, y0 + ln, r)])
    s.part(m, rp, R=r, bulge=1.0, bias=0.1)
    s.px([(int(x - 0.6), int(y0 + ln - 0.5))], rp[4])


class KSym(Sym):
    """Sym ze skalą k: współrzędne masek podawane w układzie bazowym."""
    def __init__(s, lw, lh, k=1.0, seed=1):
        Sym.__init__(s, int(math.ceil(lw * k)), int(math.ceil(lh * k)), seed); s.k = k
    def ellipse(s, cx, cy, rx, ry=None):
        k = s.k; ry = rx if ry is None else ry
        return Sym.ellipse(s, cx * k, cy * k, rx * k, ry * k)
    def poly(s, pts):
        return Sym.poly(s, [(x * s.k, y * s.k) for x, y in pts])
    def chain(s, pts):
        return Sym.chain(s, [(x * s.k, y * s.k, r * s.k) for x, y, r in pts])
    def px(s, pts, col):
        Sym.px(s, [(int(x * s.k), int(y * s.k)) for x, y in pts], col)
