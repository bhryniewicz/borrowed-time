"""Krój okrzyków – „młodsze rodzeństwo" napisu WIELKI STRZAŁ: gruby, pochylony w prawo, ścięte narożniki 45°,
małe kolce, zero zaokrągleń. Rysowany kodem (szkielet + prostokątne pióro ze ściętymi rogami), siatka 1 px grafiki.
Jednostka kroju: wysokość wersalika = 6 j. szkieletu + grubość poprzeczki."""
import math, numpy as np, cv2

W = 3.4                 # szerokość szkieletu zwykłej litery (j.)
NW, NH = 1.9, 1.5       # pióro: grubość trzonu (poziomo) i poprzeczki (pionowo)
CH = 0.5                # ścięcie rogu pióra
GAP = 1.1              # odstęp między literami (j.) – kontury się stykają
SLANT = 0.25            # 1 px w prawo na 4 wiersze (~14°)
SS = 6                  # nadpróbkowanie maski
CAP = 6 + NH            # pełna wysokość wersalika (j.)

_ac = lambda cx: [([(cx - 0.5, -2.0), (cx + 0.9, -3.1)], 0.72)]          # kreska (Ó Ś Ź Ć Ń)
_og = lambda x: [([(x, 6.5), (x - 0.7, 7.5), (x - 0.2, 8.3), (x + 0.9, 8.3)], 0.62)]   # ogonek (Ą Ę)

G = {
    'A': (W, [[(0, 6), (0, 1.2), (1.2, 0), (W - 1.2, 0), (W, 1.2), (W, 6)], [(0, 3.7), (W, 3.7)]]),
    'B': (W, [[(0, 0), (0, 6)], [(0, 0), (W - 1.3, 0), (W - 0.4, 0.9), (W - 0.4, 2.1), (W - 1.3, 3), (0, 3)],
              [(W - 1.3, 3), (W, 4), (W, 5), (W - 1, 6), (0, 6)]]),
    'C': (W, [[(W, 1.0), (W - 1.0, 0), (1, 0), (0, 1), (0, 5), (1, 6), (W - 1.0, 6), (W, 5.0)]]),
    'D': (W, [[(0, 0), (0, 6)], [(0, 0), (W - 1.2, 0), (W, 1.2), (W, 4.8), (W - 1.2, 6), (0, 6)]]),
    'E': (W - 0.4, [[(0, 0), (0, 6)], [(0, 0), (W - 0.4, 0)], [(0, 3), (W - 1.1, 3)], [(0, 6), (W - 0.4, 6)]]),
    'F': (W - 0.4, [[(0, 0), (0, 6)], [(0, 0), (W - 0.4, 0)], [(0, 3), (W - 1.1, 3)]]),
    'G': (W, [[(W, 1.0), (W - 1.0, 0), (1, 0), (0, 1), (0, 5), (1, 6), (W - 1.0, 6), (W, 5.0), (W, 3.3), (1.9, 3.3)]]),
    'H': (W, [[(0, 0), (0, 6)], [(W, 0), (W, 6)], [(0, 3), (W, 3)]]),
    'I': (0, [[(0, 0), (0, 6)]]),
    'J': (2.8, [[(2.8, 0), (2.8, 5), (1.8, 6), (0.9, 6), (0, 5.1), (0, 4.3)]]),
    'K': (W, [[(0, 0), (0, 6)], [(W, 0), (0.5, 3.1), (W, 6)]]),
    'L': (W - 0.5, [[(0, 0), (0, 6), (W - 0.5, 6)]]),
    'M': (4.8, [[(0, 6), (0, 0), (2.4, 3.7), (4.8, 0), (4.8, 6)]]),
    'N': (W + 0.3, [[(0, 6), (0, 0), (W + 0.3, 6), (W + 0.3, 0)]]),
    'O': (W, [[(1, 0), (W - 1, 0), (W, 1), (W, 5), (W - 1, 6), (1, 6), (0, 5), (0, 1), (1, 0)]]),
    'P': (W, [[(0, 0), (0, 6)], [(0, 0), (W - 1, 0), (W, 1), (W, 2.4), (W - 1, 3.4), (0, 3.4)]]),
    'R': (W, [[(0, 0), (0, 6)], [(0, 0), (W - 1, 0), (W, 1), (W, 2.3), (W - 1, 3.3), (0, 3.3)], [(1.5, 3.3), (W, 6)]]),
    'S': (W, [[(W, 1.0), (W - 1.0, 0), (1.0, 0), (0, 1.0), (0, 2.0), (1.0, 3), (W - 1.0, 3), (W, 4.0), (W, 5.0),
               (W - 1.0, 6), (1.0, 6), (0, 5.0)]]),
    'T': (W, [[(0, 0), (W, 0)], [(W / 2, 0), (W / 2, 6)]]),
    'U': (W, [[(0, 0), (0, 5), (1, 6), (W - 1, 6), (W, 5), (W, 0)]]),
    'V': (W, [[(0, 0), (0, 2.4), (W / 2, 6), (W, 2.4), (W, 0)]]),
    'W': (5.0, [[(0, 0), (0.5, 6), (2.5, 2.0), (4.5, 6), (5.0, 0)]]),
    'Y': (W, [[(0, 0), (0, 1.5), (W / 2, 3.3), (W, 1.5), (W, 0)], [(W / 2, 3.3), (W / 2, 6)]]),
    'Z': (W, [[(0, 0), (W, 0), (0, 6), (W, 6)]]),
    '!': (0, [[(0, -0.2), (0, 3.3)], [(0, 5.7), (0, 6.0)]]),
    ' ': (0.9, []),
}
G['Ą'] = (W, G['A'][1] + _og(W + 0.1))
G['Ę'] = (G['E'][0], G['E'][1] + _og(W - 1.1))
G['Ó'] = (W, G['O'][1] + _ac(W / 2))
G['Ś'] = (W, G['S'][1] + _ac(W / 2))
G['Ź'] = (W, G['Z'][1] + _ac(W / 2))
G['Ć'] = (W, G['C'][1] + _ac(W / 2))
G['Ń'] = (G['N'][0], G['N'][1] + _ac(G['N'][0] / 2))
G['Ż'] = (W, G['Z'][1] + [([(W / 2, -2.2), (W / 2 + 0.1, -2.5)], 0.8)])
G['Ł'] = (W + 0.1, [[(0.6, 0), (0.6, 6), (W + 0.1, 6)], ([(-0.7, 4.3), (2.0, 2.0)], 0.7)])
# cyfry i znaki licznika (eskalacja okrzyków, 17.12.2026) – dopisane; litery wyżej bez zmian (stare taśmy bajt w bajt)
G['0'] = (W, [[(1, 0), (W - 1, 0), (W, 1), (W, 5), (W - 1, 6), (1, 6), (0, 5), (0, 1), (1, 0)]])
G['1'] = (1.6, [[(0, 1.2), (1.6, 0), (1.6, 6)]])
G['2'] = (W, [[(0, 1.0), (1.0, 0), (W - 1.0, 0), (W, 1.0), (W, 2.2), (0, 6), (W, 6)]])
G['3'] = (W, [[(0, 0), (W, 0), (1.4, 2.7), (W - 1, 2.7), (W, 3.7), (W, 5), (W - 1, 6), (1, 6), (0, 5)]])
G['4'] = (W, [[(W - 0.8, 6), (W - 0.8, 0), (0, 4.0), (W, 4.0)]])
G['5'] = (W, [[(W, 0), (0.2, 0), (0, 2.8), (W - 1, 2.8), (W, 3.8), (W, 5), (W - 1, 6), (1, 6), (0, 5)]])
G['6'] = (W, [[(W - 0.6, 0), (1, 0), (0, 1), (0, 5), (1, 6), (W - 1, 6), (W, 5), (W, 3.8), (W - 1, 2.8), (0, 2.8)]])
G['7'] = (W, [[(0, 0), (W, 0), (W, 1), (1.2, 6)]])
G['8'] = (W, [[(1, 0), (W - 1, 0), (W, 1), (W, 2), (W - 1, 3), (1, 3), (0, 4), (0, 5), (1, 6), (W - 1, 6), (W, 5), (W, 4),
              (W - 1, 3), (1, 3), (0, 2), (0, 1), (1, 0)]])
G['9'] = (W, [[(0.6, 6), (W - 1, 6), (W, 5), (W, 1), (W - 1, 0), (1, 0), (0, 1), (0, 2.2), (1, 3.2), (W, 3.2)]])
G['×'] = (3.0, [[(0.2, 1.6), (2.8, 4.6)], [(2.8, 1.6), (0.2, 4.6)]])
G['+'] = (3.4, [[(1.7, 1.3), (1.7, 4.7)], [(0, 3), (3.4, 3)]])


def _nib(k=1.0):
    w, h, c = NW * k / 2, NH * k / 2, CH * k
    return [(-w + c, -h), (w - c, -h), (w, -h + c), (w, h - c), (w - c, h), (-w + c, h), (-w, h - c), (-w, -h + c)]


def layout(txt, rise=1.0, unit=1.0):
    """Zwraca listę wielokątów wypukłych (w j. kroju, przed pochyleniem) + szerokość; rise = px grafiki w górę na literę."""
    polys = []; x = NW / 2; n = 0
    letters = []
    for ch in txt:
        w, strokes = G[ch]
        dy = -round(n * rise) / unit
        lp = []
        for st in strokes:
            k = 1.0
            if isinstance(st, tuple): st, k = st
            nb = _nib(k)
            for (xa, ya), (xb, yb) in zip(st, st[1:]):
                lp.append([(x + px + cx, py + cy + dy) for (px, py) in ((xa, ya), (xb, yb)) for cx, cy in nb])
            # kolce: lewy górny róg trzonu skrajnie lewego, prawy dolny – skrajnie prawego
            for (xa, ya), (xb, yb) in zip(st, st[1:]):
                if k == 1.0 and xa == xb and abs(yb - ya) >= 4.5:
                    yt, yb_ = min(ya, yb), max(ya, yb)
                    if xa <= 0.61 and yt <= 0.01:
                        lp.append([(x + xa - NW / 2 + 0.05, yt - NH / 2 + dy), (x + xa - NW / 2 - 0.75, yt - NH / 2 + dy),
                                   (x + xa - NW / 2 + 0.05, yt - NH / 2 + 1.25 + dy)])
                    if xa >= w - 0.01 and yb_ >= 5.99 and ch not in 'J':
                        lp.append([(x + xa + NW / 2 - 0.05, yb_ + NH / 2 + dy), (x + xa + NW / 2 + 0.75, yb_ + NH / 2 + dy),
                                   (x + xa + NW / 2 - 0.05, yb_ + NH / 2 - 1.25 + dy)])
        if ch != ' ': n += 1
        letters.append((x - NW / 2, x + w + NW / 2, dy, lp))
        polys += lp
        x += w + NW + GAP
    width = x - GAP - NW / 2
    return polys, width, letters


class Word:
    """Napis: geometria w j. kroju, środek = środek pola wersalików. render() daje maskę bool w px grafiki."""
    def __init__(s, txt, cap_px, rise=1.0):
        s.txt = txt; s.unit = cap_px / CAP; s.cap = cap_px
        s.polys, s.width, s.letters = layout(txt, rise, s.unit)
        nl = sum(1 for c in txt if c != ' ')
        s.rise_total = round((nl - 1) * rise)               # px grafiki
        s.cx = s.width / 2; s.cy = 3.0 - s.rise_total / s.unit / 2
        s.w_px = s.width * s.unit + CAP * s.unit * SLANT    # szerokość po pochyleniu
        s.h_px = cap_px + s.rise_total

    def xf(s, pts, cx, cy, scale=1.0, rot=0.0, sx=1.0, sy=1.0):
        """j. kroju -> px grafiki (z pochyleniem, skalą, obrotem wokół środka)."""
        a = math.radians(rot); ca, sa = math.cos(a), math.sin(a)
        out = []
        for x, y in pts:
            u = (x - s.cx) * s.unit; v = (y - s.cy) * s.unit
            u -= SLANT * v
            u *= scale * sx; v *= scale * sy
            out.append((cx + u * ca - v * sa, cy + u * sa + v * ca))
        return out

    def render(s, fw, fh, cx, cy, extra=(), **kw):
        im = np.zeros((fh * SS, fw * SS), np.uint8)
        for p in list(s.polys) + list(extra):
            pts = np.array(s.xf(p, cx, cy, **kw), np.float32) * SS
            cv2.fillConvexPoly(im, cv2.convexHull(pts).astype(np.int32), 255)
        return im.reshape(fh, SS, fw, SS).mean((1, 3)) > 127

    def render_polys(s, fw, fh, cx, cy, polys, convex=True, **kw):
        im = np.zeros((fh * SS, fw * SS), np.uint8)
        for p in polys:
            pts = (np.array(s.xf(p, cx, cy, **kw), np.float32) * SS)
            if convex: cv2.fillConvexPoly(im, cv2.convexHull(pts).astype(np.int32), 255)
            else: cv2.fillPoly(im, [pts.astype(np.int32)], 255)
        return im.reshape(fh, SS, fw, SS).mean((1, 3)) > 127
