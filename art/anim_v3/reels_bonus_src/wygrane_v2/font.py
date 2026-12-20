"""(wygrane_v2 – kopia z ../wygrane_v2_podglad/font.py, dopisane M G V P B Ą Ć . : k; `style` zwraca też lico i pióro.)
Krój „ostrze" – gładka (antyaliasing) wersja liter Wielkiego Strzału v2 (strzal_v2/font.py: wielokąty, ścięte
narożniki 45°, kolce) + dopisane C, D, N, U, Ź, cyfry i „+". Wysokość wersalika = 8 j., trzon = 2 j., pochylenie 14°.
Styl: kość → bordo (podział „ostrza"), fazowanie od lewej-góry, obrys void + krwawa obwódka, cień – tylko tokeny palety."""
import math, numpy as np, cv2
from PIL import Image, ImageDraw
import json, os

_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../../..'))


def _tok():
    d = json.load(open(os.path.join(_ROOT, 'assets/palette/tokens.json')))
    return {t['name']: np.array([int(t['value'][i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255.0
            for t in d['color']['tokens'] if t['value'].startswith('#')}


P = _tok()


def ramp(v, stops):
    """v → kolor; stops = [(pozycja, token), ...] – przejścia między tokenami."""
    v = np.asarray(v, np.float32)
    pos = np.array([s[0] for s in stops], np.float32); cols = np.stack([P[s[1]] for s in stops])
    out = np.empty(v.shape + (3,), np.float32)
    for c in range(3): out[..., c] = np.interp(v, pos, cols[:, c])
    return out

SHEAR = 0.25
def T(x, y, dx, dy, b=0.55): return (x, y, dx, dy, b)

GL = {
    'S': (6, [[(0.8, 0), (6, 0), (6, 3.0), (5.0, 2), (2, 2), (2, 3), (5.2, 3), (6, 3.8), (6, 7.2), (5.2, 8), (0, 8), (0, 5.0), (1.0, 6),
               (4, 6), (4, 5), (0.8, 5), (0, 4.2), (0, 0.8)]], [], [T(0.5, 0.5, -0.75, -0.75), T(5.5, 7.5, 0.75, 0.75)]),
    'T': (6, [[(0, 0), (6, 0), (6, 3.0), (5.0, 2), (4, 2), (4, 7.1), (3, 8.7), (2, 7.1), (2, 2), (1.0, 2), (0, 3.0)]], [], [T(3, 0.3, 0, -1.0, 0.6)]),
    'R': (6.2, [[(0, 0), (5.2, 0), (6, 0.8), (6, 4.2), (5.2, 5), (4.9, 5), (6.5, 8), (4.2, 8), (3.0, 5.6), (2, 5.6), (2, 8), (0, 8)]],
          [[(2, 2), (4, 2), (4, 3.2), (2, 3.2)]], [T(0.4, 0.4, -0.8, -0.8), T(1, 7.7, 0, 1.0, 0.6)]),
    'Z': (6, [[(0, 0), (6, 0), (6, 2), (2.9, 6), (5.0, 6), (6, 5.0), (6, 8), (0, 8), (0, 6), (3.1, 2), (1.0, 2), (0, 3.0)]], [],
          [T(5.6, 0.4, 0.8, -0.8), T(0.4, 7.6, -0.8, 0.8)]),
    'Ź': (6, [[(0, 0), (6, 0), (6, 2), (2.9, 6), (5.0, 6), (6, 5.0), (6, 8), (0, 8), (0, 6), (3.1, 2), (1.0, 2), (0, 3.0)],
              [(2.2, -1.0), (4.6, -3.1), (6.0, -2.3), (3.4, -0.6)]], [], [T(0.4, 7.6, -0.8, 0.8)]),
    'A': (6, [[(1.6, 0), (2.3, 0), (3, -1.0), (3.7, 0), (4.4, 0), (6, 1.6), (6, 8), (4, 8), (4, 6), (2, 6), (2, 8), (0, 8), (0, 1.6)]],
          [[(2.4, 2), (3.6, 2), (4, 2.4), (4, 4), (2, 4), (2, 2.4)]], [T(1, 7.7, 0, 1.0, 0.6), T(5, 7.7, 0, 1.0, 0.6)]),
    'Ł': (5.6, [[(0, 0), (2, 0), (2, 2.9), (3.6, 1.7), (3.6, 3.5), (2, 4.7), (2, 6), (4.6, 6), (5.6, 5.0), (5.6, 8), (0, 8), (0, 6.2),
                 (-1.0, 6.9), (-1.0, 5.1), (0, 4.4)]], [], [T(0.4, 0.4, -0.8, -0.8)]),
    'L': (5.2, [[(0, 0), (2, 0), (2, 6), (4.2, 6), (5.2, 5.0), (5.2, 8), (0, 8)]], [], [T(0.4, 0.4, -0.8, -0.8)]),
    '!': (2.4, [[(0, 0), (2.4, 0), (1.8, 5.2), (0.6, 5.2)], [(1.2, 5.7), (2.4, 6.9), (1.2, 8.1), (0, 6.9)]], [], []),
    'W': (9, [[(0, 0), (2, 0), (2, 5.4), (3.5, 4.2), (3.5, 1.6), (5.5, 1.6), (5.5, 4.2), (7, 5.4), (7, 0), (9, 0), (9, 6.6), (7.6, 8), (6.4, 8),
               (4.5, 6.4), (2.6, 8), (1.4, 8), (0, 6.6)]], [], [T(0.4, 0.4, -0.8, -0.8), T(8.6, 0.4, 0.8, -0.8)]),
    'I': (2, [[(0, 0), (2, 0), (2, 8), (0, 8)]], [], [T(0.4, 0.4, -0.8, -0.8), T(1.6, 7.6, 0.8, 0.8)]),
    'E': (5.2, [[(0, 0), (5.2, 0), (5.2, 3.0), (4.2, 2), (2, 2), (2, 3), (4.2, 3), (4.2, 5), (2, 5), (2, 6), (4.2, 6), (5.2, 5.0), (5.2, 8),
                 (0, 8)]], [], [T(0.4, 0.4, -0.8, -0.8)]),
    'K': (6.2, [[(0, 0), (2, 0), (2, 2.8), (4.0, 0), (6.4, 0), (3.9, 3.7), (6.5, 8), (4.1, 8), (2, 4.8), (2, 8), (0, 8)]], [],
          [T(0.4, 0.4, -0.8, -0.8), T(1, 7.7, 0, 1.0, 0.6)]),
    'H': (6, [[(0, 0), (2, 0), (2, 3), (4, 3), (4, 0), (6, 0), (6, 7.1), (5, 8.7), (4, 7.1), (4, 5), (2, 5), (2, 8), (0, 8)]], [],
          [T(0.4, 0.4, -0.8, -0.8), T(5.6, 0.4, 0.8, -0.8)]),
    'O': (6, [[(0.8, 0), (2.3, 0), (3, -1.0), (3.7, 0), (5.2, 0), (6, 0.8), (6, 7.2), (5.2, 8), (3.7, 8), (3, 9.0), (2.3, 8), (0.8, 8),
               (0, 7.2), (0, 0.8)]], [[(2, 2), (4, 2), (4, 6), (2, 6)]], []),
    'C': (6, [[(0.8, 0), (6, 0), (6, 3.0), (5.0, 2), (2, 2), (2, 6), (5.0, 6), (6, 5.0), (6, 8), (0.8, 8), (0, 7.2), (0, 0.8)]], [],
          [T(5.6, 0.4, 0.8, -0.8)]),
    'N': (6, [[(0, 0), (2, 0), (4, 4.0), (4, 0), (6, 0), (6, 8), (4, 8), (2, 4.0), (2, 8), (0, 8)]], [], [T(0.4, 0.4, -0.8, -0.8), T(5.6, 7.6, 0.8, 0.8)]),
    'U': (6, [[(0, 0), (2, 0), (2, 6), (4, 6), (4, 0), (6, 0), (6, 7.2), (5.2, 8), (0.8, 8), (0, 7.2)]], [], [T(0.4, 0.4, -0.8, -0.8), T(5.6, 0.4, 0.8, -0.8)]),
    'D': (6, [[(0, 0), (5, 0), (6, 1), (6, 7), (5, 8), (0, 8)]], [[(2, 2), (4, 2), (4, 6), (2, 6)]], [T(0.4, 0.4, -0.8, -0.8)]),
    '0': (6, [[(0.8, 0), (5.2, 0), (6, 0.8), (6, 7.2), (5.2, 8), (0.8, 8), (0, 7.2), (0, 0.8)]], [[(2, 2), (4, 2), (4, 6), (2, 6)]], []),
    '1': (5, [[(1.6, 0), (3.6, 0), (3.6, 6), (5, 6), (5, 8), (0, 8), (0, 6), (1.6, 6), (1.6, 2.8), (0.2, 3.6), (0.2, 1.4)]], [], []),
    '2': (6, [[(0.8, 0), (5.2, 0), (6, 0.8), (6, 3.6), (5.2, 4.4), (2.8, 6), (6, 6), (6, 8), (0, 8), (0, 5.8), (0.8, 5.0), (4, 3.0), (4, 2),
               (2, 2), (2, 3), (0, 3), (0, 0.8)]], [], []),
    '3': (6, [[(0, 0), (5.2, 0), (6, 0.8), (6, 3.2), (5.4, 4), (6, 4.8), (6, 7.2), (5.2, 8), (0, 8), (0, 6), (4, 6), (4, 5), (1.6, 5),
               (1.6, 3), (4, 3), (4, 2), (0, 2)]], [], []),
    '4': (6.4, [[(0, 0), (2, 0), (2, 4), (3.6, 4), (3.6, 1.6), (5.6, 1.6), (5.6, 4), (6.4, 4), (6.4, 6), (5.6, 6), (5.6, 8), (3.6, 8),
                 (3.6, 6), (0, 6)]], [], []),
    '5': (6, [[(0, 0), (6, 0), (6, 2), (2, 2), (2, 3), (5.2, 3), (6, 3.8), (6, 7.2), (5.2, 8), (0, 8), (0, 6), (4, 6), (4, 5), (0, 5)]], [], []),
    '6': (6, [[(0.8, 0), (5.6, 0), (5.6, 2), (2, 2), (2, 3), (5.2, 3), (6, 3.8), (6, 7.2), (5.2, 8), (0.8, 8), (0, 7.2), (0, 0.8)]],
          [[(2, 5), (4, 5), (4, 6), (2, 6)]], []),
    '7': (6, [[(0, 0), (6, 0), (6, 2.2), (3.6, 8), (1.4, 8), (3.8, 2), (0, 2)]], [], []),
    '8': (6, [[(0.8, 0), (5.2, 0), (6, 0.8), (6, 3.2), (5.4, 4), (6, 4.8), (6, 7.2), (5.2, 8), (0.8, 8), (0, 7.2), (0, 4.8), (0.6, 4),
               (0, 3.2), (0, 0.8)]], [[(2, 1.8), (4, 1.8), (4, 3.1), (2, 3.1)], [(2, 4.9), (4, 4.9), (4, 6.2), (2, 6.2)]], []),
    '9': (6, [[(0.8, 0), (5.2, 0), (6, 0.8), (6, 7.2), (5.2, 8), (0.4, 8), (0.4, 6), (4, 6), (4, 5), (0.8, 5), (0, 4.2), (0, 0.8)]],
          [[(2, 2), (4, 2), (4, 3), (2, 3)]], []),
    '+': (6, [[(2, 1.5), (4, 1.5), (4, 3), (5.6, 3), (5.6, 5), (4, 5), (4, 6.5), (2, 6.5), (2, 5), (0.4, 5), (0.4, 3), (2, 3)]], [], []),
    '×': (6, [[(0.4, 2.0), (1.8, 1.4), (3, 2.8), (4.2, 1.4), (5.6, 2.0), (4.2, 4.0), (5.6, 6.0), (4.2, 6.6), (3, 5.2), (1.8, 6.6), (0.4, 6.0),
               (1.8, 4.0)]], [], []),
    'J': (5.6, [[(3.6, 0), (5.6, 0), (5.6, 7.2), (4.8, 8), (0.8, 8), (0, 7.2), (0, 5), (2, 5), (2, 6), (3.6, 6)]], [], [T(5.2, 0.4, 0.8, -0.8)]),
    'Ę': (5.2, [[(0, 0), (5.2, 0), (5.2, 3.0), (4.2, 2), (2, 2), (2, 3), (4.2, 3), (4.2, 5), (2, 5), (2, 6), (4.2, 6), (5.2, 5.0), (5.2, 8),
                 (4.4, 8), (3.6, 9.0), (4.6, 10.2), (3.2, 10.2), (2.4, 9.0), (3.0, 8), (0, 8)]], [], [T(0.4, 0.4, -0.8, -0.8)]),
    'Y': (6.2, [[(0, 0), (2, 0), (3.1, 2.6), (4.2, 0), (6.2, 0), (4.1, 4.4), (4.1, 8), (2.1, 8), (2.1, 4.4)]], [], [T(3.1, 7.7, 0, 1.0, 0.6)]),
    'M': (7.4, [[(0, 0), (2, 0), (3.7, 3.0), (5.4, 0), (7.4, 0), (7.4, 8), (5.4, 8), (5.4, 4.0), (3.7, 6.6), (2, 4.0), (2, 8), (0, 8)]], [],
          [T(0.4, 0.4, -0.8, -0.8), T(7.0, 7.6, 0.8, 0.8)]),
    'G': (6, [[(0.8, 0), (6, 0), (6, 3.0), (5.0, 2), (2, 2), (2, 6), (4, 6), (4, 5.2), (3, 5.2), (3, 3.6), (6, 3.6), (6, 7.2), (5.2, 8),
               (0.8, 8), (0, 7.2), (0, 0.8)]], [], [T(5.6, 0.4, 0.8, -0.8)]),
    'V': (6.4, [[(0, 0), (2, 0), (3.2, 5.0), (4.4, 0), (6.4, 0), (4.4, 8), (2.0, 8)]], [], [T(0.4, 0.4, -0.8, -0.8), T(6.0, 0.4, 0.8, -0.8)]),
    'P': (6, [[(0, 0), (5.2, 0), (6, 0.8), (6, 4.2), (5.2, 5), (2, 5), (2, 8), (0, 8)]], [[(2, 2), (4, 2), (4, 3.2), (2, 3.2)]],
          [T(1, 7.7, 0, 1.0, 0.6)]),
    'B': (6, [[(0, 0), (5.2, 0), (6, 0.8), (6, 3.2), (5.4, 4), (6, 4.8), (6, 7.2), (5.2, 8), (0, 8)]],
          [[(2, 1.8), (4, 1.8), (4, 3.1), (2, 3.1)], [(2, 4.9), (4, 4.9), (4, 6.2), (2, 6.2)]], [T(0.4, 0.4, -0.8, -0.8)]),
    'Ą': (6, [[(1.6, 0), (2.3, 0), (3, -1.0), (3.7, 0), (4.4, 0), (6, 1.6), (6, 8), (4, 8), (4, 6), (2, 6), (2, 8), (0, 8), (0, 1.6)],
              [(4.4, 7.6), (5.8, 7.6), (5.0, 9.0), (6.0, 10.2), (4.6, 10.2), (3.9, 9.0)]],
          [[(2.4, 2), (3.6, 2), (4, 2.4), (4, 4), (2, 4), (2, 2.4)]], [T(1, 7.7, 0, 1.0, 0.6)]),
    'Ć': (6, [[(0.8, 0), (6, 0), (6, 3.0), (5.0, 2), (2, 2), (2, 6), (5.0, 6), (6, 5.0), (6, 8), (0.8, 8), (0, 7.2), (0, 0.8)],
              [(2.2, -1.0), (4.6, -3.1), (6.0, -2.3), (3.4, -0.6)]], [], []),
    '.': (2, [[(0, 6), (2, 6), (2, 8), (0, 8)]], [], []),
    ':': (2, [[(0, 1.8), (2, 1.8), (2, 3.8), (0, 3.8)], [(0, 6), (2, 6), (2, 8), (0, 8)]], [], []),
    'k': (5.6, [[(0, 0), (1.9, 0), (1.9, 4.6), (3.6, 2.6), (5.6, 2.6), (3.4, 4.9), (5.7, 8), (3.5, 8), (1.9, 5.7), (1.9, 8), (0, 8)]], [], []),
    ' ': (3.2, [], [], []),
}
GAP = 1.15


def text_mask(s, cap, ss=4, gap=GAP):
    """Maska napisu (float 0..1) w rozdzielczości 2× (do stylu); zwraca (maska, skala_2x, lp_na_jednostkę_2x, x_lewy, y_góry)."""
    u = cap / 8.0 * 2 * ss       # px na jednostkę w nadpróbkowaniu
    wid = sum(GL[c][0] for c in s) + gap * (len(s) - 1)
    pad = 2.2 * u
    Wd = int((wid + 8 * SHEAR + 2.5) * u + 2 * pad); Hd = int(12.5 * u + 2 * pad)
    Wd += (-Wd) % (2 * ss); Hd += (-Hd) % (2 * ss)
    im = Image.new('L', (Wd, Hd)); d = ImageDraw.Draw(im)
    ox, oy = pad + 1.0 * u, pad + 3.2 * u
    x = 0.0
    for c in s:
        w, polys, holes, thorns = GL[c]
        def tr(p, x=x): return ((x + p[0] + SHEAR * (8 - p[1])) * u + ox, p[1] * u + oy)
        for pl in polys: d.polygon([tr(p) for p in pl], fill=255)
        for (tx, ty, dx, dy, b) in thorns:
            n = math.hypot(dx, dy); px_, py_ = -dy / n * b, dx / n * b
            d.polygon([tr((tx + px_, ty + py_)), tr((tx - px_, ty - py_)), tr((tx + dx, ty + dy))], fill=255)
        # dziury tylko w obrębie własnej litery
        if holes:
            hm = Image.new('L', (Wd, Hd)); hd = ImageDraw.Draw(hm)
            for pl in holes: hd.polygon([tr(p) for p in pl], fill=255)
            im.paste(0, mask=hm)
        x += w + gap
    m = np.asarray(im.resize((Wd // ss, Hd // ss), Image.BOX), np.float32) / 255.0
    return m, oy / ss, u / ss, ox / ss


def style(s, cap, kind='blood', sweep=None, hot=0.0, outline=True, glow=0.0, grunge=0.45, meta=False):
    """Napis w stylu „ostrze" → RGBA float (straight) w skali 1. kind: 'blood' (kość→krew), 'bone' (kość→flesh, chłodniejszy),
    'souls' (kość→zieleń łaski – tylko Dusze). sweep: pozycja połysku 0..1 (albo None). hot: 0..1 rozżarzenie (przejście do kości)."""
    M, top, u, pen0 = text_mask(s, cap)
    h, w = M.shape
    B = (M > 0.5).astype(np.uint8)
    dout = cv2.distanceTransform(1 - B, cv2.DIST_L2, 5)
    def cov(r, dx=0, dy=0):
        d = dout
        if dx or dy:
            d = cv2.warpAffine(dout, np.float32([[1, 0, dx], [0, 1, dy]]), (w, h), borderMode=cv2.BORDER_REPLICATE)
        return np.clip(r - d + 0.5, 0, 1)
    Y = (np.arange(h, dtype=np.float32)[:, None] - top) / (8 * u)
    Y = np.repeat(Y, w, 1)
    pm = np.zeros((h, w, 4), np.float32)
    def lay(col, a):
        a = a[..., None]; c = np.broadcast_to(col, (h, w, 3)) if np.ndim(col) == 1 else col
        pm[..., :3] = pm[..., :3] * (1 - a) + c * a; pm[..., 3:4] = pm[..., 3:4] * (1 - a) + a
    rim = {'blood': ('blood', 'scab'), 'bone': ('scab', 'scab-dark'), 'souls': ('grace-dark', 'scab-deep'), 'sand': ('flesh-dark', 'scab-deep')}[kind]
    if outline:
        lay(P['void-deep'], cov(1.05 * u, 0.45 * u, 0.6 * u) * 0.85)          # cień w prawo-dół
        lay(P['void-deep'], cov(0.95 * u))
        lay(ramp(Y, [(0.0, rim[0]), (1.0, rim[1])]), cov(0.62 * u))
        lay(P['ink'], cov(0.2 * u))
    stops = {'blood': [(-0.2, 'bone'), (0.3, 'bone'), (0.7, 'bone-shade'), (0.95, 'flesh'), (1.15, 'flesh-dark')],
             'bone': [(-0.2, 'bone'), (0.45, 'bone'), (0.52, 'bone-shade'), (0.56, 'flesh'), (1.1, 'flesh-dark')],
             'souls': [(-0.2, 'bone'), (0.4, 'bone'), (0.52, 'bone-shade'), (0.56, 'grace'), (1.1, 'grace-dark')],
             'sand': [(-0.2, 'bone'), (0.45, 'bone'), (0.52, 'bone-shade'), (0.56, 'flesh'), (1.1, 'flesh-dark')]}[kind]
    fill = ramp(Y, stops)
    if kind == 'blood':
        # krew spływa z góry liter: brzeg z zaciekami (gładki, antyaliasing)
        rng = np.random.default_rng(len(s) * 13 + 5)
        X = np.arange(w, dtype=np.float32) / (8 * u)
        b = 0.34 + 0.025 * np.sin(X * 9.0) + 0.015 * np.sin(X * 23.0 + 1.3)
        for _ in range(int(X[-1] * 2.2) + 3):
            xi = rng.uniform(0, X[-1]); wi = rng.uniform(0.035, 0.08); Li = rng.uniform(0.12, 0.55)
            b = b + Li * np.sqrt(np.clip(1 - ((X - xi) / wi) ** 2, 0, 1))
        bm = np.clip((b[None, :] - Y) * 8 * u + 0.5, 0, 1)
        wet = ramp(Y, [(-0.2, 'scab-dark'), (0.2, 'scab'), (0.55, 'blood'), (1.0, 'blood')])
        # jaśniejszy brzeg zacieku (mokra krew)
        edge = np.clip(1 - np.abs((b[None, :] - Y) * 8 * u - 1.5) / 1.5, 0, 1)
        wet = wet + (P['alarm'] - wet) * (edge * 0.35)[..., None]
        fill = fill + (wet - fill) * bm[..., None]
    if grunge > 0:
        # rysy i zabrudzenia (kość porysowana, nie gładki plastik): szum o wysokiej częstotliwości + ukośne rysy
        rng = np.random.default_rng(len(s) * 7 + int(cap))
        n = rng.random((h // 3 + 2, w // 3 + 2)).astype(np.float32)
        n = cv2.resize(n, (w, h), interpolation=cv2.INTER_CUBIC)
        sc_ = np.zeros((h, w), np.uint8)
        for _ in range(int(w * h / 9000) + 4):
            x0_, y0_ = rng.uniform(0, w), rng.uniform(0, h); L_ = rng.uniform(0.6, 2.2) * u; a_ = rng.uniform(-0.5, 0.3)
            cv2.line(sc_, (int(x0_ * 16), int(y0_ * 16)), (int((x0_ + math.cos(a_) * L_) * 16), int((y0_ + math.sin(a_) * L_) * 16)), 255, 1, cv2.LINE_AA, 4)
        dirt = np.clip((n - 0.62) * 3, 0, 1) * 0.5 + sc_ / 255.0 * 0.8
        fill = fill + (P['scab-dark'] - fill) * (dirt * grunge)[..., None]
    # fazowanie: normalna z rozmytej maski, światło z lewej-góry
    bl = cv2.GaussianBlur(M, (0, 0), max(0.8, 0.35 * u))
    gy, gx = np.gradient(bl)
    sh = (gx * 0.6 + gy * 0.8)          # >0: krawędź od strony światła
    sh = sh / (np.abs(sh).max() + 1e-6)
    hi = np.clip(sh * 2.2, 0, 1)[..., None]; lo = np.clip(-sh * 2.2, 0, 1)[..., None]
    fill = fill + (P['bone'] - fill) * hi * 0.85
    fill = fill + (P['scab-deep'] - fill) * lo * 0.8
    if sweep is not None:
        X = np.arange(w, dtype=np.float32)[None, :]
        dd = (X + (np.arange(h, dtype=np.float32)[:, None] - top) * 0.5) / w - (sweep * 1.4 - 0.2)
        band = np.clip(1 - np.abs(dd) / 0.045, 0, 1) ** 1.5
        fill = fill + (P['bone'] - fill) * band[..., None] * 0.9
    if hot > 0:
        fill = fill + (P['bone'] - fill) * hot
    lay(fill, M)
    if hot > 0 and outline:
        # rozżarzony obrys w chwili uderzenia
        e = np.clip(cov(0.62 * u) - M, 0, 1)
        lay(P['alarm'] if hot < 0.7 else P['bone'], e * hot)
    pm[..., :3] *= pm[..., 3:4]
    pm = cv2.resize(pm, (w // 2, h // 2), interpolation=cv2.INTER_AREA)
    a = pm[..., 3:4]; out = pm.copy(); out[..., :3] = np.where(a > 1e-5, pm[..., :3] / np.maximum(a, 1e-5), 0)
    # przytnij do zawartości
    ys, xs = np.where(out[..., 3] > 0.003)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    ya, xa = max(0, y0 - 2), max(0, x0 - 2)
    rgba = np.ascontiguousarray(out[ya:y1 + 2, xa:x1 + 2])
    if not meta:
        return rgba
    # lico liter (bez obrysu) w tej samej skali i kadrze; pióro = początek tekstu na linii bazowej (przed pochyleniem)
    face = cv2.resize(M, (w // 2, h // 2), interpolation=cv2.INTER_AREA)[ya:y1 + 2, xa:x1 + 2]
    pen = (pen0 / 2.0 - xa, (top + 8 * u) / 2.0 - ya)
    return rgba, np.ascontiguousarray(face), pen



def silhouette(rgba, color):
    o = rgba.copy(); o[..., :3] = P[color]; return o


if __name__ == '__main__':
    import sys
    import sys; sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'wygrane_v2_podglad')); from lib import over_rgba_center
    c = np.zeros((420, 1500, 3), np.float32); c[:] = P['void-2']
    over_rgba_center(c, style('WIELKI STRZAŁ!', 64), 750, 70)
    over_rgba_center(c, style('CIACH! RZEŹ!', 48, sweep=0.4), 750, 170)
    over_rgba_center(c, style('+0123456789 KRWI', 40, kind='bone'), 750, 260)
    over_rgba_center(c, style('2 LINIE NARAZ JĘK SKOWYT! DUSZ', 32, kind='souls', hot=0.3), 750, 350)
    Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(sys.argv[1])
