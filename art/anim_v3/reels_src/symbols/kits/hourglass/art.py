"""Rysunek klepsydry (pixel art, 1 px logiczny = 3 px źródła). Parametry: obrót, ilość piasku u góry."""
import sys, os, math
import numpy as np, cv2
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
SYMS = os.path.dirname(os.path.dirname(HERE)); MOCK = os.path.dirname(SYMS)
for p in (SYMS, MOCK):
    if p not in sys.path: sys.path.insert(0, p)
from kit import Sym, ramp, hexc, VOID, PX, SS

N = 52                      # płótno logiczne (kwadrat, środek = oś obrotu)
CX = CY = N / 2.0
COPPER = ramp('#2c1410', '#5c2a16', '#94481e', '#c8702c', '#f0a45a')
COPPER_D = ramp('#24100e', '#4a2012', '#783818', '#a85822')
GLASS = ramp('#1c1618', '#2a2022', '#3a2c2a', '#584238', '#8e6c50')
SAND = ramp('#8a3c10', '#c25a16', '#ec802c', '#ffb050', '#ffe2a4')
SAND_HOT = ramp('#b04c12', '#dc6e1e', '#ff9634', '#ffc06a', '#ffe8b8')
SAND_WHITE = ramp('#c85c14', '#f48428', '#ffac48', '#ffd890', '#fff2d0')
GLOWS = [SAND, SAND_HOT, SAND_WHITE]
HI = hexc('#ffd9a0'); SPEC = hexc('#fff3d6')
BULB_TOP = (11.0, 26.0); BULB_BOT = (26.0, 41.0)     # zakres y bańek
INNER_TOP = (12.4, 24.4); INNER_BOT = (27.6, 39.8)    # zakres y wnętrza (piasek)

def _masks(s, top, bot, dip=1.0):
    """Lista (maska_hi, rodzaj, parametry) w kolejności malowania; wszystko w układzie nieobróconym."""
    yy, xx = np.mgrid[0:N * SS, 0:N * SS].astype(np.float32) / SS
    up = s.ellipse(CX, 15.2, 7.9, 10.6) & s.rect(0, BULB_TOP[0], N, 26)
    lo = s.ellipse(CX, 36.8, 7.9, 10.6) & s.rect(0, 26, N, BULB_BOT[1])
    neck = s.rect(CX - 1.4, 23.5, CX + 1.4, 28.5)
    glass = up | lo | neck
    k = np.ones((2 * SS + 1, 2 * SS + 1), np.uint8)
    inner = cv2.erode(glass.astype(np.uint8), k) > 0
    L = []
    # słupki toczone (za szkłem)
    for sx in (-1, 1):
        x = CX + sx * 10.3
        prof = [(x, 9.5, 1.5), (x, 12.2, 0.9), (x, 14.4, 1.75), (x, 16.6, 0.9), (x, 23.4, 1.1), (x, 26, 1.95),
                (x, 28.6, 1.1), (x, 35.4, 0.9), (x, 37.6, 1.75), (x, 39.8, 0.9), (x, 42.5, 1.5)]
        L.append((s.chain(prof), 'part', dict(rp=COPPER, R=1.5, bias=0.02)))
    L.append((glass, 'part', dict(rp=GLASS, R=6, bulge=0.7, bias=0.06)))
    rim = glass & ~inner
    L.append((rim & (xx < CX - 0.5) & (yy > 12.0), 'fill', dict(col=GLASS[4])))
    L.append((rim & (xx >= CX + 0.5), 'fill', dict(col=GLASS[2])))
    # piasek górny: spoczywa przy szyjce, lejek pośrodku
    if top > 0.01:
        H = INNER_TOP[1] - INNER_TOP[0]
        ys = INNER_TOP[1] - H * (top ** 0.72)
        surf = ys + dip * 2.2 * np.clip(1 - np.abs(xx - CX) / 4.2, 0, 1)
        L.append((inner & (yy < 26) & (yy > surf), 'part', dict(rp=SAND, R=3.5, bulge=0.6, bias=0.12, tag='sand')))
    # piasek dolny: kopiec na dnie
    if bot > 0.01:
        H = INNER_BOT[1] - INNER_BOT[0]
        yp = INNER_BOT[1] - H * (bot ** 0.62) - 0.6
        surf = yp + 0.62 * np.abs(xx - CX)
        L.append((inner & (yy > 26) & (yy > surf), 'part', dict(rp=SAND, R=3.5, bulge=0.6, bias=0.10, tag='sand')))
    # odblaski szkła (lewa-góra) i cień po prawej
    for pts in ([(CX - 6.6, 13.0), (CX - 5.6, 13.0), (CX - 5.6, 17.2), (CX - 6.6, 17.2)], [(CX - 5.4, 11.9), (CX - 3.6, 11.9), (CX - 3.6, 12.9), (CX - 5.4, 12.9)],
                [(CX - 6.4, 32.6), (CX - 5.4, 32.6), (CX - 5.4, 35.6), (CX - 6.4, 35.6)]):
        L.append((s.poly(pts), 'fill', dict(col=HI)))
    L.append((s.rect(CX - 6.6, 13.0, CX - 5.6, 14.0), 'fill', dict(col=SPEC)))
    # głowice: talerz + pierścień od strony szkła
    for sy in (-1, 1):
        yc = CY + sy * 17.6; yr = CY + sy * 14.7
        L.append((s.rect(CX - 9.6, yr - 0.95, CX + 9.6, yr + 0.95), 'part', dict(rp=COPPER_D, R=1.0, seam=VOID)))
        L.append((s.chain([(CX - 11.6, yc, 2.25), (CX + 11.6, yc, 2.25)]), 'part', dict(rp=COPPER, R=2.3, seam=VOID, bias=0.08, noise=0.04)))
        for dx in (-9.5, 0.0, 9.5):          # nity
            L.append((s.rect(CX + dx - 0.5, yc - 0.5, CX + dx + 0.5, yc + 0.5), 'fill', dict(col=COPPER[4] if sy < 0 else COPPER[3])))
    return L

class Frame:
    """Klatka w niskiej rozdzielczości: rgb, alfa (z obrysem i cieniem), maska i indeks piasku."""
    __slots__ = ('rgb', 'a', 'sand', 'sidx', 'body')

def render(rot=0.0, top=0.75, bot=0.25, dip=1.0, shadow=True):
    s = Sym(N, N, seed=7)
    sand_lm = np.zeros((N, N), bool)
    for m, kind, kw in _masks(s, top, bot, dip):
        if rot: m = s.rot(m, rot, CX, CY)
        if kind == 'part':
            kw = dict(kw); tag = kw.pop('tag', None); rp = kw.pop('rp')
            lm = s.part(m, rp, **kw)
            if tag == 'sand': sand_lm |= lm
            else: sand_lm &= ~lm
        else:
            lm = s.fill(m, kw['col']); sand_lm &= ~lm
    a = s.a.astype(np.uint8); pad = 2
    A = np.pad(a, pad); RGB = np.pad(s.rgb, ((pad, pad), (pad, pad), (0, 0)))
    out = cv2.dilate(A, np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)) > 0
    res = np.zeros(A.shape + (4,), np.uint8)
    if shadow:
        sh = np.roll(np.roll(out, 1, 0), 1, 1); res[sh] = (0x0d, 0x0c, 0x0f, 110)
    res[out] = VOID + (255,)
    res[A > 0, :3] = RGB[A > 0]; res[A > 0, 3] = 255
    f = Frame(); f.rgb = res[..., :3].copy(); f.a = res[..., 3].copy()
    f.sand = np.pad(sand_lm, pad); f.sidx = np.pad(s.idx, pad); f.body = A > 0
    return f

def grade(hi, sat=0.92, tint=(0.97, 0.94, 0.98), soften=0.6, pad=1):
    """Ta sama obróbka końcowa co draw.py:grade (przygaszenie, fioletowy ton, zmiękczenie)."""
    a = np.asarray(hi).astype(np.float32)
    a = np.pad(a, ((pad, pad), (pad, pad), (0, 0)))
    g = a[..., :3].mean(-1, keepdims=True)
    a[..., :3] = (g + (a[..., :3] - g) * sat) * np.array(tint, np.float32)
    pm = a.copy(); pm[..., :3] *= pm[..., 3:4] / 255.0
    pm = cv2.GaussianBlur(pm, (0, 0), soften)
    al = np.clip(pm[..., 3:4], 1e-3, 255)
    pm[..., :3] = pm[..., :3] / (al / 255.0)
    return np.clip(pm + 0.5, 0, 255).astype(np.uint8)

def compose(f, glow=0, flash=0.0, stream=None, sat=0.92):
    """Frame -> RGBA w px źródła (N+4)*3+2. glow 0..2 = rampa piasku, flash 0..1 = wybielenie całej sylwetki,
    stream = lista (x, y, idx) pikseli logicznych strugi (w układzie płótna, bez pad)."""
    rgb = f.rgb.copy(); a = f.a
    if glow:
        cols = np.array(GLOWS[glow], np.uint8); rgb[f.sand] = cols[f.sidx[f.sand]]
    if stream:
        cols = np.array(GLOWS[min(glow + 1, 2)], np.uint8)
        for x, y, i in stream:
            x += 2; y += 2
            if 0 <= x < rgb.shape[1] and 0 <= y < rgb.shape[0] and f.body[y, x]: rgb[y, x] = cols[i]
    if flash > 0:
        b = f.body
        rgb[b] = (rgb[b].astype(np.float32) * (1 - flash) + np.array((255, 222, 168), np.float32) * flash).astype(np.uint8)
    lo = np.dstack([rgb, a])
    hi = np.repeat(np.repeat(lo, PX, 0), PX, 1)
    return grade(hi, sat=sat)

def crop(rgba):
    ys, xs = np.where(rgba[..., 3] > 0)
    return rgba[ys.min():ys.max() + 1, xs.min():xs.max() + 1], (xs.min() + xs.max() + 1) / 2.0, (ys.min() + ys.max() + 1) / 2.0

if __name__ == '__main__':
    tiles = []
    for rot, top in ((0, 0.75), (0, 0.25), (0, 0.5), (0, 1.0), (30, 0.75), (60, 0.75), (90, 0.75), (135, 0.75)):
        im = compose(render(rot, top, 1 - top))
        bg = np.zeros(im.shape[:2] + (3,), np.uint8); bg[:] = (62, 56, 66)
        al = im[..., 3:4] / 255.0; bg = (bg * (1 - al) + im[..., :3] * al).astype(np.uint8)
        tiles.append(cv2.resize(bg, None, fx=3, fy=3, interpolation=cv2.INTER_NEAREST))
    Image.fromarray(np.vstack([np.hstack(tiles[:4]), np.hstack(tiles[4:])])).save(os.path.join(HERE, 'art_test.png'))
    b, cx, cy = crop(compose(render()))
    print('base', b.shape, cx, cy)
