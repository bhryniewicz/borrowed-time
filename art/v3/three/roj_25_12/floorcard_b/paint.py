#!/usr/bin/env python3
"""floorcard_b: karta zlecenia (malowana). python3 paint.py <katalog z renderami> [nastroje]"""
import sys, os, json
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(HERE + '/../../../../..')
OUT = ROOT + '/assets/sprites/v3/roj/'; RAW = sys.argv[1]
W, H = 1920, 1080
F = ROOT + '/assets/fonts/'
PAPER = (330, 92, 1260, 896)            # x, y, w, h
VIG = (392, 196, 1136, 376)
RECTS = {'number': [400, 594, 760, 48], 'title': [400, 646, 1120, 112], 'subtitle': [400, 778, 720, 40],
         'note': [400, 832, 720, 96], 'stamp': [1172, 780, 340, 168], 'vignette': list(VIG), 'paper': list(PAPER)}
hx = lambda s: np.array([int(s[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255
VOID, DEEP, PANEL, SCAB, BLOOD = map(hx, ('#1b1a1d', '#0d0c0f', '#353441', '#6e1719', '#ac1717'))
rng = np.random.default_rng(1326)

def noise(h, w, cell, oct_=4, sx=1.0, seed=0):
    r = np.random.default_rng(seed); out = np.zeros((h, w), np.float32); a = 1; t = 0
    for i in range(oct_):
        c = max(cell / 2 ** i, 1); g = r.random((int(h / c) + 3, int(w / (c * sx)) + 3)).astype(np.float32)
        out += a * cv2.resize(g, (w, h), interpolation=cv2.INTER_CUBIC); t += a; a *= .5
    return out / t

def warp(im, amp, cell, seed=0):
    h, w = im.shape[:2]; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    return cv2.remap(im, xx + (noise(h, w, cell, 3, 1, seed) - .5) * 2 * amp,
                     yy + (noise(h, w, cell, 3, 1, seed + 9) - .5) * 2 * amp, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)

def kuwahara(im, r):
    """Osiem wycinkow, miekkie wazenie wariancja: plamy pedzla zamiast gladkiego renderu."""
    n = 2 * r + 1; yy, xx = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32); ang = np.arctan2(yy, xx); d = np.hypot(xx, yy)
    num = np.zeros_like(im); den = np.zeros(im.shape[:2], np.float32)
    for k in range(8):
        da = np.angle(np.exp(1j * (ang - k * np.pi / 4))); m = np.exp(-(da / .42) ** 2) * (d <= r + .3) * np.exp(-(d / r) ** 2)
        m = (m / m.sum()).astype(np.float32); a = cv2.filter2D(im, -1, m); v = (cv2.filter2D(im * im, -1, m) - a * a).clip(0).sum(2)
        wt = 1 / (1e-5 + v) ** 3; num += a * wt[..., None]; den += wt
    return num / den[..., None]

def over(dst, col, a): return dst * (1 - a[..., None]) + np.asarray(col, np.float32) * a[..., None]

def mask(draw, w, h, ss=2):
    m = Image.new('L', (w * ss, h * ss), 0); draw(ImageDraw.Draw(m), ss)
    return np.asarray(m.resize((w, h), Image.LANCZOS), np.float32) / 255

def brush(im, n, seed, size, tint=.05):
    """Suche pociagniecia: kolor spod spodu z lekko zmieniona wartoscia."""
    im = im.astype(np.float32); r = np.random.default_rng(seed); h, w = im.shape[:2]; o = im.copy()
    g = cv2.GaussianBlur(im.mean(2), (0, 0), 4); gx, gy = cv2.Sobel(g, 5, 1, 0), cv2.Sobel(g, 5, 0, 1)
    for _ in range(n):
        x, y = int(r.integers(w)), int(r.integers(h)); L = r.uniform(.5, 1.4) * size
        a = np.arctan2(gx[y, x], -gy[y, x]) if np.hypot(gx[y, x], gy[y, x]) > .015 else r.normal(0, .5)
        c = (im[y, x] * (1 + r.normal(0, tint * 3)) + r.normal(0, tint * .12)).clip(0, 1).tolist()
        dx, dy = np.cos(a) * L / 2, np.sin(a) * L / 2; bend = r.normal(0, L * .1)
        p = np.array([[x - dx, y - dy], [x - dy * 0 + bend * np.sin(a), y - bend * np.cos(a)], [x + dx, y + dy]])
        cv2.polylines(o, [np.round(p * 8).astype(np.int32)], False, c, int(r.integers(1, 4)), cv2.LINE_AA, 3)
    return o

def vignette(mood):
    w, h = VIG[2:]; load = lambda k: np.asarray(Image.open(f'{RAW}/{mood}_{k}.png').convert('RGB'), np.float32) / 255
    lit, nor = load('lit'), load('norm')
    lum = lit.mean(2, keepdims=True); im = lum + (lit - lum) * .68 * np.where(lit[..., :1] > lit[..., 1:2] * 1.25, 1.05, 1.0)        # stonowanie
    # tusz: krawedzie z normalnych
    e = np.zeros(nor.shape[:2], np.float32)
    for c in range(3): e = np.maximum(e, np.hypot(cv2.Sobel(nor[..., c], 5, 1, 0), cv2.Sobel(nor[..., c], 5, 0, 1)))
    e = np.clip(e * .55 - .15, 0, 1); e = cv2.GaussianBlur(cv2.dilate(e, np.ones((2, 2))), (0, 0), .9)
    e *= np.clip(noise(*e.shape, 60, 3, 1, 5) * 2.6 - .75, 0, 1)           # tusz rwie sie i zanika
    im *= (.72 + .6 * noise(*e.shape, 70, 5, 1.6, 21))[..., None]          # plamy na kamieniu
    im = warp(im, 3, 26, 3); e = warp(e, 3, 26, 3)
    im = kuwahara(im, 6); im = brush(im, 9000, 4, 24); im = kuwahara(im, 4)
    im = over(im, DEEP * .8, e * .8)
    hh, ww = e.shape; yy, xx = np.mgrid[0:hh, 0:ww].astype(np.float32); u, v = xx / ww * 2 - 1, yy / hh * 2 - 1
    # mgla przy ziemi i wokol bramy
    tint = {'base': (.24, .30, .29), 'green': (.24, .40, .28), 'red': (.42, .16, .17)}[mood]
    fog = np.clip(noise(hh, ww, 170, 5, 2.4, 31) * 2 - .75, 0, 1) * np.exp(-((v - .42) / .33) ** 2) * .55
    im = over(im, tint, fog)
    im = np.clip(im, 0, 1.2) ** 1.12 * (1.12 - .98 * np.clip(np.hypot(u * .92, v * .72), 0, 1.15) ** 2.4)[..., None]
    glow = np.exp(-((u / .1) ** 2 + ((v + .02) / .42) ** 2)); im += np.array(tint, np.float32) * glow[..., None] * .5
    im = cv2.resize(np.clip(im, 0, 1), (w, h), interpolation=cv2.INTER_AREA)
    im = np.clip(im + (rng.random((h, w, 1)) - .5) * .022, 0, 1).astype(np.float32)
    lo = DEEP * .9
    return lo + im * (1 - lo)

def background(mood):
    """Mroczne archiwum: luki, regaly, stosy akt, swiece. Brzegi schodza do void-deep."""
    g = {'base': (.20, .24, .25), 'green': (.24, .42, .27), 'red': (.44, .11, .12)}[mood]
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    im = np.ones((H, W, 3), np.float32) * VOID
    im = over(im, PANEL * .85, np.clip(noise(H, W, 300, 5, 1.4, 1) * 1.7 - .55, 0, 1) * .8)
    for x in (190, 1730): im = over(im, g, np.exp(-(((xx - x) / 210) ** 2 + ((yy - 330) / 330) ** 2)) * .85)
    r = np.random.default_rng(8)
    def arches(d, s):
        for x in (190, 1730):
            d.rectangle([(x - 200) * s, 0, (x + 200) * s, 640 * s], fill=255); d.rectangle([(x - 78) * s, 250 * s, (x + 78) * s, 640 * s], fill=0)
            d.ellipse([(x - 78) * s, 130 * s, (x + 78) * s, 370 * s], fill=0)
            for q in (-27, 27): d.rectangle([(x + q - 5) * s, 120 * s, (x + q + 5) * s, 640 * s], fill=255)
            for q in (240, 340, 440, 540): d.rectangle([(x - 90) * s, (q - 5) * s, (x + 90) * s, (q + 5) * s], fill=255)
    im = over(im, VOID * .8, cv2.GaussianBlur(mask(arches, W, H, 1), (0, 0), 3) * .82)
    ban = mask(lambda d, s: [d.polygon([(x * s, 0), ((x + 62) * s, 0), ((x + 62) * s, b * s), ((x + 46) * s, (b - 34) * s), ((x + 31) * s, (b + 24) * s), ((x + 16) * s, (b - 34) * s), (x * s, b * s)], fill=255)
                             for x, b in ((12, 420), (1846, 420), (288, 260), (1570, 260))], W, H, 1)
    im = over(im, hx('#6e1719') * .85, ban * np.clip(.35 + yy / 520, 0, 1) * .85)
    for depth, base, col in ((0, 560, .95), (1, 690, .62), (2, 860, .42)):
        def piles(d, s):
            x = -60
            while x < W:
                w = int(r.integers(90, 210)); top = base + int(r.integers(-90, 90)); y = H
                while y > top:
                    t = int(r.integers(16, 46)); o = int(r.integers(-14, 14)); k = int(r.integers(150, 256))
                    d.polygon([((x + o) * s, (y - t + 3) * s), ((x + o + w) * s, (y - t + int(r.integers(0, 6))) * s), ((x + o + w + 3) * s, y * s), ((x + o - 2) * s, y * s)], fill=k); y -= t
                x += w + int(r.integers(-10, 34))
        m = mask(piles, W, H, 1); im = over(im, VOID * col, np.minimum(m * 4, 1))
        im += (np.clip(m * 4, 0, 1) * (m - .75))[..., None] * PANEL * .55
        rim = np.clip(m - np.roll(m, 4, 0), 0, 1) * np.exp(-((yy - 480) / 300) ** 2); im = over(im, np.array(g) * 1.1 + .02, rim * .55)
        for x, y in (((232, 600), (1668, 560)), ((92, 742), (1806, 716)), ((262, 905), (1640, 930)))[depth]:
            im += hx('#c81a22') * (np.exp(-(((xx - x) / 85) ** 2 + ((yy - y) / 95) ** 2)) * .36)[..., None]
            im = over(im, hx('#4a2a30'), mask(lambda d, s: d.rectangle([(x - 9) * s, (y + 8) * s, (x + 9) * s, (y + 60) * s], fill=255), W, H, 1))
            fl = np.exp(-(((xx - x) / (7 * np.clip((yy - y + 34) / 34, .15, 1))) ** 4)) * ((yy > y - 34) & (yy < y + 9))
            im = over(im, hx('#ef3a28'), fl.astype(np.float32) * .95)
    im = over(im, np.array(g) * .55 + .06, np.clip(noise(H, W, 260, 5, 2.5, 44) * 2 - .85, 0, 1) * np.exp(-((yy - 700) / 230) ** 2) * .6)
    im = warp(im, 6, 24, 60); im = kuwahara(im.clip(0, 1).astype(np.float32), 8); im = cv2.GaussianBlur(im, (0, 0), 4); im = brush(im, 7000, 61, 60, .02); im = cv2.GaussianBlur(kuwahara(im.astype(np.float32), 6), (0, 0), 1.3)
    edge = np.clip(np.minimum(xx, W - 1 - xx) / 230, 0, 1); edge = edge * edge * (3 - 2 * edge)
    edge *= np.clip(.25 + np.minimum(yy, H - 1 - yy) / 210, 0, 1)
    im = DEEP + (im - DEEP) * edge[..., None]
    return im + (rng.random((H, W, 1)) - .5) * .012 * edge[..., None]

def torn(w, h, seed, amp=7):
    """Maska kartki z naddarta krawedzia; pole = calosc."""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); n = noise(h, w, 46, 5, 1, seed) * amp * 2.4
    fine = noise(h, w, 6, 2, 1, seed + 1) * 3
    d = np.minimum(np.minimum(xx, w - 1 - xx) - fine - n * .25, np.minimum(yy, h - 1 - yy) - n * .9 - fine)
    return d

def paper(mood):
    x, y, w, h = PAPER; d = torn(w, h, 70); a = np.clip(d + .5, 0, 1)
    c = np.ones((h, w, 3), np.float32) * hx('#d9cbc6')
    n1 = noise(h, w, 250, 5, 2.2, 71); n2 = noise(h, w, 90, 4, 3, 72); fib = noise(h, w, 5, 2, 9, 73); fib2 = noise(h, w, 5, 2, .12, 74)
    c *= (1 - np.clip(n1 * 2 - .8, 0, 1) * .30 - np.clip(n2 * 2 - .9, 0, 1) * .16 + (fib - .5) * .10 + (fib2 - .5) * .05)[..., None]
    c = over(c, hx('#7b5f60'), np.clip(noise(h, w, 210, 5, 1, 75) * 3.4 - 2.05, 0, 1) * .5)
    c = kuwahara(warp(c, 4, 40, 76), 4) * .75 + c * .25
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); u, v = xx / w * 2 - 1, yy / h * 2 - 1
    c *= (1.02 - .34 * np.clip(np.hypot(u * .85, v * .8), 0, 1.2) ** 3)[..., None]
    c *= (1 - .40 * np.exp(-np.clip(d, 0, 99) / 9))[..., None]; c = over(c, hx('#efe4df'), np.clip(1 - np.abs(d - 3) / 3, 0, 1) * .8)
    # slad po kubku z atramentem i piegi
    rr = np.hypot(xx - 1150, yy - 610); c = over(c, hx('#6b5056'), np.exp(-((rr - 78) / 2.6) ** 2) * np.clip(noise(h, w, 60, 3, 1, 77) * 3 - 1.1, 0, 1) * .38)
    for _ in range(120):
        px, py, q = rng.integers(w), rng.integers(h), rng.uniform(.6, 2.2); cv2.circle(c, (int(px), int(py)), int(np.ceil(q)), (hx('#8a7370')).tolist(), -1, cv2.LINE_AA)
    # fald w polowie karty
    for fy in (h * .545,): c *= (1 - .11 * np.exp(-((yy - fy - 1) / 2) ** 2) + .07 * np.exp(-((yy - fy + 4) / 3) ** 2))[..., None]
    # druk
    X = lambda q: q - x; Y = lambda q: q - y
    def ink(im, m, col=SCAB, k=.9, seed=80, solid=0.):
        m = warp(m, 1.1, 9, seed); m = m * np.clip(noise(h, w, 7, 3, 1, seed) * 2.4 + noise(h, w, 80, 2, 1, seed + 1) - .72 + solid, .15, 1)
        return over(im, im * .12 + col * .88, m * k)
    x0, x1 = X(VIG[0]), X(VIG[0] + VIG[2])
    def band(dr, s):
        dr.rectangle([x0 * s, 34 * s, x1 * s, 82 * s], fill=255); dr.rectangle([x0 * s, 87 * s, x1 * s, 89 * s], fill=255)
        f = ImageFont.truetype(F + 'BlackOpsOne-Regular.ttf', 34 * s); dr.text(((x0 + 20) * s, 58 * s), 'UNDEVIL INC.', font=f, fill=0, anchor='lm')
        for i in range(9): dr.rectangle([(x1 - 24 - i * 17) * s, 45 * s, (x1 - 24 - i * 17 + (9 if i % 3 else 4)) * s, 71 * s], fill=0)
    c = ink(c, mask(band, w, h), hx('#6a1b1e') * .92, .96, 80, .62)
    def lines(dr, s):
        L = lambda a, b, q, t=2: dr.rectangle([a * s, q * s, b * s, (q + t) * s - 1], fill=255)
        L(x0, x1, Y(766), 3); L(x0, x1, Y(773), 1)
        dr.line([26 * s, 20 * s, 26 * s, (h - 20) * s], fill=150, width=2 * s); dr.line([32 * s, 20 * s, 32 * s, (h - 20) * s], fill=150, width=s)
        L(x0, x0 + 740, Y(824), 1)
    c = ink(c, mask(lines, w, h), hx('#6a1b1e'), .8, 90)
    sx, sy, sw, sh = RECTS['stamp']
    def dash(dr, s):
        for q in range(0, sw, 16):
            for yy_ in (Y(sy), Y(sy + sh)): dr.rectangle([(X(sx) + q) * s, yy_ * s, (X(sx) + min(q + 9, sw)) * s, (yy_ + 2) * s], fill=255)
        for q in range(0, sh, 16):
            for xx_ in (X(sx), X(sx + sw)): dr.rectangle([xx_ * s, (Y(sy) + q) * s, (xx_ + 2) * s, (Y(sy) + min(q + 9, sh)) * s], fill=255)
    c = ink(c, mask(dash, w, h), hx('#6a1b1e'), .55, 95)
    # winieta wklejona jak odbitka: naddarty brzeg farby, cien, zszywki
    vx, vy, vw, vh = X(VIG[0]), Y(VIG[1]), VIG[2], VIG[3]; vg = vignette(mood)
    e = torn(vw, vh, 99, 5); va = np.clip((e - 1) / 2, 0, 1) * np.clip(.35 + noise(vh, vw, 16, 3, 3, 98) * 1.5 + np.clip(e, 0, 30) / 14, 0, 1)
    full = np.zeros((h, w), np.float32); full[vy:vy + vh, vx:vx + vw] = va
    c *= (1 - .35 * cv2.GaussianBlur(np.roll(full, (5, 4), (0, 1)), (0, 0), 6))[..., None]
    sub = c[vy:vy + vh, vx:vx + vw]; c[vy:vy + vh, vx:vx + vw] = sub * (1 - va[..., None]) + vg * va[..., None]
    return c, a

def board():
    """Ciemna podkladka z klamra pod kartka."""
    x, y, w, h = PAPER; p = 30; W2, H2 = w + 2 * p, h + 2 * p
    d = torn(W2, H2, 120, 3); a = np.clip(d - 3, 0, 1); c = np.ones((H2, W2, 3), np.float32) * hx('#2c2430')
    c *= (.72 + .55 * noise(H2, W2, 60, 5, 7, 121))[..., None]; c = kuwahara(warp(c, 6, 30, 122).astype(np.float32), 4)
    c = over(c, hx('#6a5f74'), np.clip(1 - np.abs(d - 7) / 3, 0, 1) * np.clip(1.1 - np.mgrid[0:H2, 0:W2][0] / 500, .12, 1) * .7)
    return c, a.astype(np.float32), p

def clip_():
    """Zelazna klamra u gory (ilustracja z cieniowaniem)."""
    w, h = 420, 120; m = mask(lambda d, s: (d.rounded_rectangle([10 * s, 52 * s, 410 * s, 106 * s], 12 * s, fill=255), d.polygon([(110 * s, 56 * s), (150 * s, 16 * s), (270 * s, 16 * s), (310 * s, 56 * s)], fill=255), d.ellipse([194 * s, 24 * s, 226 * s, 50 * s], fill=0)), w, h, 3)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); dt = cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5)
    hgt = np.minimum(dt, 14) / 14; hgt = cv2.GaussianBlur(hgt, (0, 0), 2); lx, ly = cv2.Sobel(hgt, 5, 1, 0), cv2.Sobel(hgt, 5, 0, 1)
    v = .20 + (lx * .5 + ly) * .42 + .10 * np.clip(1 - np.abs(yy - 74) / 9, 0, 1); v *= .7 + .6 * noise(h, w, 26, 5, 2.5, 131)
    c = np.stack([v * .95, v * .92, v * 1.10], 2).clip(0, 1).astype(np.float32)
    for q in (42, 378):
        r = np.hypot(xx - q, yy - 80); c = over(c, DEEP, np.clip(12 - r, 0, 1)); c = over(c, hx('#5b5866') * .9, np.clip(9 - r, 0, 1)); c = over(c, hx('#a9a2b4'), np.exp(-(((xx - q + 3) ** 2 + (yy - 77) ** 2) / 7)) * .7)
    c = over(c, hx('#5a2a26'), np.clip(noise(h, w, 34, 4, 1, 133) * 3 - 1.75, 0, 1) * .55)
    c = brush(kuwahara(warp(c, 2, 14, 132), 3), 500, 134, 16); o = np.clip(1 - dt / 2.5, 0, 1); return over(c, DEEP * .7, o * m), m

def paste(im, c, a, x, y, sh=0, off=(0, 0), k=.7):
    h, w = a.shape
    if sh:
        f = np.zeros(im.shape[:2], np.float32); f[y + off[1]:y + off[1] + h, x + off[0]:x + off[0] + w] = a
        im *= (1 - k * cv2.GaussianBlur(f, (0, 0), sh))[..., None]
    s = im[y:y + h, x:x + w]; im[y:y + h, x:x + w] = s * (1 - a[..., None]) + c * a[..., None]

def save(a, p): Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(p, optimize=True); print(p)

def stamp(txt, name):
    """Odbicie pieczeci (osobny sprite, zeby gra mogla je przybic): styl assets/ui/stamp."""
    w, h, s = 640, 300, 2
    def dr(d, s):
        d.rectangle([20 * s, 20 * s, 620 * s, 280 * s], fill=255); d.rectangle([32 * s, 32 * s, 608 * s, 268 * s], fill=0)
        d.rectangle([40 * s, 40 * s, 600 * s, 260 * s], fill=255); d.rectangle([46 * s, 46 * s, 594 * s, 254 * s], fill=0)
        z = 130 * s
        while True:
            f = ImageFont.truetype(F + 'BlackOpsOne-Regular.ttf', z); b = d.textbbox((0, 0), txt, font=f)
            if b[2] - b[0] <= 510 * s: break
            z -= 2
        d.text((w * s / 2, 128 * s), txt, font=f, fill=255, anchor='mm')
        d.rectangle([64 * s, 206 * s, 576 * s, 218 * s], fill=255); d.rectangle([64 * s, 226 * s, 576 * s, 232 * s], fill=255)
    m = mask(dr, w, h); m = warp(m, 3.2, 26, 140)
    wear = np.clip(noise(h, w, 34, 5, 1, 141) * 6 - 1.35, 0, 1) * np.clip(noise(h, w, 5, 2, 1, 142) * 5 - .5, 0, 1)
    a = m * wear; c = hx('#ac1717') * (.8 + .35 * noise(h, w, 50, 3, 1, 143))[..., None]
    save(np.dstack([c, a * .95]), OUT + name)

if __name__ == '__main__':
    moods = sys.argv[2:] or ['base', 'green', 'red']; bc, ba, p = board(); kc, ka = clip_()
    for md in moods:
        im = background(md).astype(np.float32); x, y, w, h = PAPER
        paste(im, bc, ba, x - p, y - p, 26, (10, 18), .8)
        pc, pa = paper(md); paste(im, pc, pa, x, y, 7, (4, 7), .6); paste(im, kc, ka, 750, 14, 6, (3, 8), .7)
        warm = {'base': (1, 1, 1), 'green': (.955, 1.0, .955), 'red': (1.0, .95, .945)}[md]
        im = DEEP + (im - DEEP) * np.array(warm, np.float32)
        save(im, OUT + 'floorcard_b' + ('' if md == 'base' else '_' + md) + '.png')
    stamp('PRZYJĘTO', 'floorcard_b_stamp_pl.png'); stamp('ACCEPTED', 'floorcard_b_stamp_en.png')
