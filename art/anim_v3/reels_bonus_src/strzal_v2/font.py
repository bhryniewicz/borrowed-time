"""Krój „Wielki Strzał v2": grube, pochylone litery z wielokątów (ścięte narożniki 45°, kolce), potrójny kontur,
płynące pasy koloru, twardy cień, poświata z ditheringu. Wszystko na siatce 1 lp = 3 px ekranu.
Litera = lista wielokątów w jednostkach (wysokość wersalika = 8 j., trzon = 2 j.); rasteryzacja przy dowolnej skali,
pochyleniu i schodkowym przechyle – każda klatka jest ostra (bez skalowania gotowych bitmap)."""
import math, numpy as np, cv2

SS = 8                                   # nadpróbkowanie przy rasteryzacji
SHEAR = 0.25                             # 1 piksel w prawo na 4 wiersze (~14°)


def hexc(h):
    h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


# ------------------------------------------------------------------ litery: (szerokość, [obrysy], [dziury], [kolce])
# kolec = (x, y, dx, dy, połowa podstawy): trójkąt o wierzchołku w (x+dx, y+dy)
def T(x, y, dx, dy, b=0.55): return (x, y, dx, dy, b)


GL = {
    'S': (6, [[(0.8, 0), (6, 0), (6, 3.0), (5.0, 2), (2, 2), (2, 3), (5.2, 3), (6, 3.8), (6, 7.2), (5.2, 8), (0, 8), (0, 5.0), (1.0, 6),
               (4, 6), (4, 5), (0.8, 5), (0, 4.2), (0, 0.8)]], [], [T(0.5, 0.5, -0.75, -0.75), T(5.5, 7.5, 0.75, 0.75)]),
    'T': (6, [[(0, 0), (6, 0), (6, 3.0), (5.0, 2), (4, 2), (4, 7.1), (3, 8.7), (2, 7.1), (2, 2), (1.0, 2), (0, 3.0)]], [],
          [T(3, 0.3, 0, -1.0, 0.6)]),
    'R': (6.2, [[(0, 0), (5.2, 0), (6, 0.8), (6, 4.2), (5.2, 5), (4.9, 5), (6.5, 8), (4.2, 8), (3.0, 5.6), (2, 5.6), (2, 8), (0, 8)]],
          [[(2, 2), (4, 2), (4, 3.2), (2, 3.2)]], [T(0.4, 0.4, -0.8, -0.8), T(1, 7.7, 0, 1.0, 0.6)]),
    'Z': (6, [[(0, 0), (6, 0), (6, 2), (2.9, 6), (5.0, 6), (6, 5.0), (6, 8), (0, 8), (0, 6), (3.1, 2), (1.0, 2), (0, 3.0)]], [],
          [T(5.6, 0.4, 0.8, -0.8), T(0.4, 7.6, -0.8, 0.8)]),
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
    'B': (6, [[(0, 0), (5.0, 0), (5.8, 0.8), (5.8, 3.3), (5.2, 3.9), (6, 4.7), (6, 7.2), (5.2, 8), (0, 8)]],
          [[(2, 2), (3.8, 2), (3.8, 3.1), (2, 3.1)], [(2, 4.9), (4, 4.9), (4, 6), (2, 6)]], [T(0.4, 0.4, -0.8, -0.8), T(0.4, 7.6, -0.8, 0.8)]),
    'G': (6, [[(0.8, 0), (6, 0), (6, 3.0), (5.0, 2), (2, 2), (2, 6), (4, 6), (4, 5.2), (3.1, 5.2), (3.1, 3.6), (6, 3.6), (6, 7.2), (5.2, 8),
               (0.8, 8), (0, 7.2), (0, 0.8)]], [], [T(5.5, 7.5, 0.75, 0.75)]),
    'H': (6, [[(0, 0), (2, 0), (2, 3), (4, 3), (4, 0), (6, 0), (6, 7.1), (5, 8.7), (4, 7.1), (4, 5), (2, 5), (2, 8), (0, 8)]], [],
          [T(0.4, 0.4, -0.8, -0.8), T(5.6, 0.4, 0.8, -0.8)]),
    'O': (6, [[(0.8, 0), (2.3, 0), (3, -1.0), (3.7, 0), (5.2, 0), (6, 0.8), (6, 7.2), (5.2, 8), (3.7, 8), (3, 9.0), (2.3, 8), (0.8, 8),
               (0, 7.2), (0, 0.8)]], [[(2, 2), (4, 2), (4, 6), (2, 6)]], []),
}


_GC = {}


def glyph_mask(ch, u, pad=4):
    k = (ch, round(u, 4))
    if k not in _GC: _GC[k] = _glyph_mask(ch, u, pad)
    return _GC[k]


def _glyph_mask(ch, u, pad=4):
    """Maska litery przy u lp na jednostkę. Zwraca (maska bool, ox, oy): piksel maski (0,0) leży w (ox, oy) względem
    lewego-górnego rogu pola litery (x = 0 na linii bazowej z lewej, y = 0 na górze wersalika)."""
    w, polys, holes, thorns = GL[ch]
    x0, x1 = -1.6 * u - pad, (w + 8 * SHEAR + 1.4) * u + pad
    y0, y1 = -1.4 * u - pad, 9.4 * u + pad
    X0, Y0 = int(math.floor(x0)), int(math.floor(y0)); W, H = int(math.ceil(x1)) - X0, int(math.ceil(y1)) - Y0
    im = np.zeros((H * SS, W * SS), np.uint8)

    def tr(p): return [((p[0] + SHEAR * (8 - p[1])) * u - X0) * SS, (p[1] * u - Y0) * SS]
    for pl in polys: cv2.fillPoly(im, [np.array([tr(p) for p in pl], np.float32).round().astype(np.int32)], 255)
    for (x, y, dx, dy, b) in thorns:
        n = math.hypot(dx, dy); px_, py_ = -dy / n * b, dx / n * b
        cv2.fillPoly(im, [np.array([tr((x + px_, y + py_)), tr((x - px_, y - py_)), tr((x + dx, y + dy))], np.float32).round().astype(np.int32)], 255)
    for pl in holes: cv2.fillPoly(im, [np.array([tr(p) for p in pl], np.float32).round().astype(np.int32)], 0)
    m = im.reshape(H, SS, W, SS).mean((1, 3)) > 127
    return m, X0, Y0


# ------------------------------------------------------------------ układ napisu
BIG_H, SMALL_H = 45.0, 20.0              # wysokości wersalików w lp przy skali 1
WORDS = {'pl': ('WIELKI', 'STRZAŁ!'), 'en': ('BIG', 'SHOT!')}


def layout(lang, S=1.0, tilt=4.0, jit=None, bob=None, squash=1.0):
    """Litery napisu wokół środka (0,0). Zwraca listę dict(m, x, y, top, h, big, i).
    tilt – przechył w stopniach (schodkami: każda litera wyżej), jit – {indeks: (dx, dy)}, bob – {indeks: dy}."""
    small, big = WORDS[lang]; out = []; tn = math.tan(math.radians(tilt))
    ub, us = BIG_H / 8 * S, SMALL_H / 8 * S
    gb, gs = 4.0 * S / ub, 4.0 * S / us          # odstęp między wypełnieniami: 4 lp
    wb = sum(GL[c][0] for c in big) + gb * (len(big) - 1)
    ws = sum(GL[c][0] for c in small) + gs * (len(small) - 1)
    bx0 = -(wb * ub + 8 * SHEAR * ub) / 2.0; by0 = -BIG_H * S * 0.36
    sx0 = bx0 + 2.4 * ub + (0 if lang == 'pl' else -1.0 * ub); sy0 = by0 - SMALL_H * S - 5.0 * S
    idx = 0
    for (word, u, x, y0, g, isbig) in ((small, us, sx0, sy0, gs, False), (big, ub, bx0, by0, gb, True)):
        for c in word:
            w = GL[c][0]
            m, ox, oy = glyph_mask(c, u)
            xc = x + w * u / 2.0
            dy = -int(round(xc * tn))
            jx, jy = (jit or {}).get(idx, (0, 0)); jy += (bob or {}).get(idx, 0)
            out.append(dict(m=m, x=int(round(x)) + ox + jx, y=int(round(y0)) + oy + dy + jy, top=int(round(y0)) + dy + jy,
                            h=8 * u, big=isbig, i=idx, ch=c, S=S))
            x += (w + g) * u; idx += 1
    return out


def bounds(L):
    return (min(l['x'] for l in L), min(l['y'] for l in L), max(l['x'] + l['m'].shape[1] for l in L), max(l['y'] + l['m'].shape[0] for l in L))


# ------------------------------------------------------------------ styl
BONE = hexc('#f3e6d8'); INK = hexc('#0d0c0f'); BLOOD = hexc('#b01d1d'); BORDO = hexc('#4a0e14'); HOT = hexc('#fff4c0')
# pasy (od góry w dół), cykliczne: kość → złoto → krew → głęboka krew → krew → złoto
BANDS = [hexc(c) for c in ('#fff1c9', '#f6d86a', '#e8a83a', '#d6702a', '#c4421f', '#a81c1c', '#7a1418', '#a81c1c', '#dc7a2c')]
BAND_H = 3; PERIOD = len(BANDS) * BAND_H          # 27 lp
LIGHT = {BANDS[i]: BANDS[max(0, i - 1)] if i < 7 else BANDS[i + 1 if i + 1 < len(BANDS) else 0] for i in range(len(BANDS))}
K4 = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8); K8 = np.ones((3, 3), np.uint8)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], np.float32) / 16.0 + 1 / 32.0


def dil(m, n=1, k=K8):
    return cv2.dilate(m.astype(np.uint8), k, iterations=n) > 0 if n > 0 else m


def paste_masks(L, W, H, cx, cy):
    """Unia masek + mapa „V" (współrzędna pasów, w lp dużej litery licząc od góry wersalika) + numer litery."""
    U = np.zeros((H, W), bool); V = np.zeros((H, W), np.float32); ID = np.full((H, W), -1, np.int16)
    for l in L:
        m = l['m']; x, y = cx + l['x'], cy + l['y']; h, w = m.shape
        x0, y0, x1, y1 = max(0, x), max(0, y), min(W, x + w), min(H, y + h)
        if x1 <= x0 or y1 <= y0: continue
        sub = m[y0 - y:y1 - y, x0 - x:x1 - x]
        U[y0:y1, x0:x1] |= sub
        yy = (np.arange(y0, y1) - (cy + l['top'])).astype(np.float32) / l.get('S', 1.0) + (0 if l['big'] else 4)
        V[y0:y1, x0:x1][sub] = np.repeat(yy[:, None], x1 - x0, 1)[sub]
        ID[y0:y1, x0:x1][sub] = l['i']
    return U, V, ID


def style(L, W, H, cx, cy, flow=0, shine=None, halo=4, mode='n', glow_seed=0, shadow=3, hot=()):
    """Rysuje napis na płótnie W×H (RGBA uint8), środek napisu w (cx, cy).
    flow – przesunięcie pasów w lp (płyną w górę), shine – pozycja ukośnego połysku (x na wysokości środka) albo None,
    halo – promień poświaty w lp (0 = brak), mode: 'n' kolor, 'ink' czarna sylwetka, 'bone' sylwetka w kości, 'hot' rozjaśniony,
    hot – numery liter rozżarzonych (jaśniejsze pasy)."""
    a = np.zeros((H, W, 4), np.uint8)
    U, V, ID = paste_masks(L, W, H, cx, cy)
    if mode in ('ink', 'bone'):
        c = INK if mode == 'ink' else BONE
        a[U, :3] = c; a[U, 3] = 255; return a
    E1 = dil(U, 1, K8); E2 = dil(dil(E1, 1, K4), 1, K8); E3 = dil(E2, 1, K4)
    SH = np.zeros_like(U)
    for k in range(1, shadow + 1): SH[k:, k:] |= E3[:-k, :-k]
    ALL = E3 | SH; OUTL = dil(ALL, 1, K4)
    if halo > 0:
        B = np.tile(BAYER, (H // 4 + 1, W // 4 + 1))[:H, :W]
        d = cv2.distanceTransform((~OUTL).astype(np.uint8), cv2.DIST_L2, 3)
        r = float(halo)
        hm = (~OUTL) & (d <= r) & (B < np.clip(1.15 - d / r, 0, 1) * 0.9)
        a[hm, :3] = BLOOD; a[hm, 3] = 255
        hm2 = (~OUTL) & (d <= r * 0.45) & (B < 0.5)
        a[hm2, :3] = hexc('#d6453c'); a[hm2, 3] = 255
    a[OUTL, :3] = INK; a[OUTL, 3] = 255
    a[SH, :3] = BORDO; a[E3, :3] = BLOOD; a[E2, :3] = INK; a[E1, :3] = BONE
    # wypełnienie: pasy
    bi = (np.floor((V + flow) / BAND_H).astype(int)) % len(BANDS)
    pal = np.array(BANDS, np.uint8); fill = pal[bi]
    # faza: 1 lp jasna krawędź u góry i z lewej wewnątrz litery, 1 lp cień u dołu i z prawej
    up = np.zeros_like(U); up[1:] = U[:-1]; lf = np.zeros_like(U); lf[:, 1:] = U[:, :-1]
    dn = np.zeros_like(U); dn[:-1] = U[1:]; rt = np.zeros_like(U); rt[:, :-1] = U[:, 1:]
    hi = U & ~up; lo = U & (~dn | ~rt) & ~hi
    pl2 = np.array([LIGHT[c] for c in BANDS], np.uint8)
    fill[hi | (U & ~lf & ~lo)] = pl2[bi][hi | (U & ~lf & ~lo)]
    fill[lo] = hexc('#5e1418')
    if hot:
        hm_ = np.isin(ID, list(hot)) & U
        fill[hm_] = (fill[hm_].astype(np.float32) * 0.45 + np.array(HOT, np.float32) * 0.55).astype(np.uint8)
    if mode == 'hot':
        fill = (fill.astype(np.float32) * 0.35 + np.array(HOT, np.float32) * 0.65).astype(np.uint8)
    if shine is not None:
        Y, X = np.mgrid[0:H, 0:W]
        d = X + (Y - cy) * 0.6 - (cx + shine)
        s1 = U & (d >= 0) & (d < 7); s2 = U & (d >= -6) & (d < -3)
        fill[s1] = HOT; fill[s2] = (fill[s2].astype(np.float32) * 0.4 + np.array(hexc('#f6d86a'), np.float32) * 0.6).astype(np.uint8)
        e = E1 & ~U & (d >= -2) & (d < 9); a[e, :3] = (255, 255, 255)
    a[U, :3] = fill[U]
    if mode == 'hot': a[E1 & ~U, :3] = (255, 255, 255)
    return a


if __name__ == '__main__':
    from PIL import Image
    rows = []
    for lang in ('pl', 'en'):
        L = layout(lang); print(lang, bounds(L))
        for fl in (0, 9):
            a = style(L, 320, 124, 160, 60, flow=fl, shine=20 if fl else None)
            bg = np.zeros((124, 320, 3), np.uint8); bg[:] = (30, 26, 34)
            al = a[..., 3:4] / 255.0; rows.append((a[..., :3] * al + bg * (1 - al)).astype(np.uint8))
    im = np.concatenate(rows, 0).repeat(3, 0).repeat(3, 1)
    Image.fromarray(im[:744]).save('tmp/ft1.png'); Image.fromarray(im[744:]).save('tmp/ft2.png')
