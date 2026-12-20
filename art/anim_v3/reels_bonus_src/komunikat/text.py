"""Napisy ozdobne (własny krój „łamany" rysowany szerokim piórem) + ornamenty z kutego żelaza. Siatka: 1 lp = P px."""
from base import *
from PIL import ImageDraw, ImageFont
FONT = REPO + '/assets/fonts/BTSilkscreenPL.ttf'
P = 4
SSX = 8

OG = [[(3.6, 6), (3.0, 7.0), (3.4, 7.7), (4.4, 7.7)]]
G = {
    'S': (4, [[(3.9, 0.9), (2.9, 0), (1.2, 0), (0.4, 1), (0.4, 2.1), (3.6, 3.9), (3.6, 5), (2.8, 6), (1.1, 6), (0.1, 5.1)]]),
    'A': (4.2, [[(0.2, 6), (0.5, 3), (2.1, 0), (3.7, 3), (4.0, 6)], [(0.7, 3.9), (3.6, 3.9)]]),
    'D': (4.2, [[(0.5, 0), (0.5, 6)], [(0, 0), (2.6, 0), (3.9, 1.4), (3.9, 4.6), (2.6, 6), (0, 6)]]),
    'C': (4, [[(3.9, 1.0), (2.8, 0), (1.6, 0), (0.5, 1.4), (0.5, 4.6), (1.6, 6), (2.8, 6), (3.9, 5.0)]]),
    'Z': (4, [[(0.2, 0), (3.8, 0), (0.3, 6), (3.9, 6)], [(1.1, 3), (3.0, 3)]]),
    'E': (3.8, [[(0.5, 0), (0.5, 6)], [(0, 0), (3.6, 0)], [(0.5, 3), (2.9, 3)], [(0, 6), (3.7, 6)]]),
    'K': (4.1, [[(0.5, 0), (0.5, 6)], [(3.8, 0), (0.7, 3.2), (3.9, 6)]]),
    'I': (1.4, [[(0.7, 0), (0.7, 6)]]),
    'G': (4.1, [[(3.9, 1.0), (2.8, 0), (1.6, 0), (0.5, 1.4), (0.5, 4.6), (1.6, 6), (2.9, 6), (3.9, 5.0), (3.9, 3.3), (2.3, 3.3)]]),
    'N': (4.3, [[(0.5, 6), (0.5, 0), (3.8, 6), (3.8, 0)]]),
    'J': (3.4, [[(2.8, 0), (2.8, 4.8), (1.8, 6), (0.9, 6), (0.1, 5.1)]]),
    'W': (5.6, [[(0.1, 0), (1.2, 6), (2.8, 1.6), (4.3, 6), (5.4, 0)]]),
    'H': (4.3, [[(0.5, 0), (0.5, 6)], [(3.8, 0), (3.8, 6)], [(0.5, 3), (3.8, 3)]]),
    'L': (3.6, [[(0.5, 0), (0.5, 6), (3.5, 6)]]),
    'T': (4, [[(0, 0), (4, 0)], [(2, 0), (2, 6)]]),
    'R': (4.2, [[(0.5, 0), (0.5, 6)], [(0, 0), (2.9, 0), (3.8, 0.9), (3.8, 2.2), (2.9, 3.1), (0.5, 3.1)], [(2.0, 3.1), (4.0, 6)]]),
    'O': (4.2, [[(1.6, 0), (2.7, 0), (3.8, 1.4), (3.8, 4.6), (2.7, 6), (1.6, 6), (0.5, 4.6), (0.5, 1.4), (1.6, 0)]]),
    'Y': (4.2, [[(0.2, 0), (2.1, 3.1), (4.0, 0)], [(2.1, 3.1), (2.1, 6)]]),
    'U': (4.2, [[(0.5, 0), (0.5, 4.7), (1.6, 6), (2.8, 6), (3.8, 4.7), (3.8, 0)]]),
    'P': (4.0, [[(0.5, 0), (0.5, 6)], [(0, 0), (2.9, 0), (3.8, 0.9), (3.8, 2.4), (2.9, 3.3), (0.5, 3.3)]]),
    'M': (5.2, [[(0.5, 6), (0.5, 0), (2.6, 4.2), (4.7, 0), (4.7, 6)]]),
    '!': (1.4, [[(0.7, 0), (0.7, 3.9)], [(0.7, 5.7), (0.7, 6.0)]]),
    ' ': (2.4, []),
}
# --- litery dodane w wersji animowanej (EN + pełny zestaw PL)
G['V'] = (4.2, [[(0.2, 0), (2.1, 6), (4.0, 0)]])
G['B'] = (4.1, [[(0.5, 0), (0.5, 6)], [(0, 0), (2.7, 0), (3.5, 0.8), (3.5, 2.2), (2.7, 3.0), (0.5, 3.0)], [(2.7, 3.0), (3.8, 3.9), (3.8, 5.1), (2.9, 6), (0, 6)]])
G['F'] = (3.7, [[(0.5, 0), (0.5, 6)], [(0, 0), (3.6, 0)], [(0.5, 3), (2.9, 3)]])
G['X'] = (4.2, [[(0.3, 0), (3.9, 6)], [(3.9, 0), (0.3, 6)]])
G['Q'] = (4.2, G['O'][1] + [[(2.4, 4.4), (4.1, 6.6)]])
G['?'] = (3.6, [[(0.3, 1.0), (1.3, 0), (2.4, 0), (3.3, 1.0), (3.3, 2.0), (1.8, 3.2), (1.8, 4.1)], [(1.8, 5.7), (1.8, 6.0)]])
ACUTE = lambda x: [[(x - 0.4, -1.0), (x + 0.7, -2.0)]]
G['Ą'] = G['A']; G['Ę'] = G['E']
G['Ł'] = (G['L'][0] + 0.3, [[(0.9, 0), (0.9, 6), (3.9, 6)], [(-0.1, 4.0), (2.2, 2.2)]])
G['Ó'] = (G['O'][0], G['O'][1] + ACUTE(2.1))
G['Ć'] = (G['C'][0], G['C'][1] + ACUTE(2.2))
G['Ń'] = (G['N'][0], G['N'][1] + ACUTE(2.1))
G['Ś'] = (G['S'][0], G['S'][1] + ACUTE(2.0))
G['Ź'] = (G['Z'][0], G['Z'][1] + ACUTE(2.0))
G['Ż'] = (G['Z'][0], G['Z'][1] + [[(1.8, -1.5), (2.2, -1.5)]])
# ogonki: osobna, cieńsza kreska (haczyk wyraźnie zawinięty w prawo) – nie zlewa się z zaciekiem krwi
TAIL = {
    'Ą': [(3.7, 6.2), (3.15, 6.9), (3.15, 7.6), (3.75, 8.05), (4.75, 7.85)],
    'Ę': [(3.1, 6.2), (2.55, 6.9), (2.55, 7.6), (3.15, 8.05), (4.15, 7.85)],
}
TAIL_NIB = 0.62


def letter_masks(txt, unit, gap=1.25, nib=(1.25, 0.62), ang=-32, pad=6):
    """Lista masek bool (lp), po jednej na znak (wspólne płótno), maski ogonków, linia bazowa, x-zakresy znaków."""
    adv = sum(G[c][0] + gap for c in txt) - gap
    wl = int(math.ceil(adv * unit)) + 2 * pad; hl = int(math.ceil(10.9 * unit)) + 2 * pad
    ca, sa = math.cos(math.radians(ang)), math.sin(math.radians(ang))
    x = 0.0; y0 = 2.4
    k = unit * SSX
    res = []; tails = []
    def pen(im, st, sc):
        nw, nt = nib[0] / 2 * sc, nib[1] / 2 * sc
        corners = [(dx * ca - dy * sa, dx * sa + dy * ca) for dx, dy in ((-nw, -nt), (nw, -nt), (nw, nt), (-nw, nt))]
        if len(st) == 1: st = st * 2
        for (xa, ya), (xb, yb) in zip(st, st[1:]):
            pts = np.array([((x + px + cx) * k + pad * SSX, (y0 + py + cy) * k + pad * SSX) for (px, py) in ((xa, ya), (xb, yb)) for cx, cy in corners], np.float32)
            cv2.fillConvexPoly(im, cv2.convexHull(pts).astype(np.int32), 255)
    ds = lambda im: im.reshape(hl, SSX, wl, SSX).mean((1, 3)) > 127
    for c in txt:
        w, strokes = G[c]
        im = np.zeros((hl * SSX, wl * SSX), np.uint8); tl = np.zeros_like(im)
        for st in strokes: pen(im, st, 1.0)
        if c in TAIL: pen(tl, TAIL[c], TAIL_NIB)
        m = ds(im); t = ds(tl)
        res.append(m | t); tails.append(t & ~m)
        x += w + gap
    base_y = int(round((y0 + 6) * unit + nib[1] / 2 * unit)) + pad
    return res, tails, base_y


def text_mask(txt, unit, gap=1.25, nib=(1.25, 0.62), ang=-32, pad=6):
    ms, _, by = letter_masks(txt, unit, gap, nib, ang, pad)
    m = ms[0].copy()
    for q in ms[1:]: m |= q
    return m, by


K4 = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)
K8 = np.ones((3, 3), np.uint8)
RED_BANDS = ['#f0806a', '#d6453c', '#b01d1d', '#8c181b', '#6e1719', '#4a1014']
GOLD_BANDS = ['#fff0b0', '#f6d86a', '#e8a83a', '#d6702a', '#b8301f', '#7a1418']
BONE_BANDS = ['#f3e6d8', '#e6d2c4', '#d8b5b5', '#b18b8b', '#8a6a6c', '#5d4a52']


def dil(m, n, k=K8):
    return cv2.dilate(m.astype(np.uint8), k, iterations=n) > 0


def style(m, bands=RED_BANDS, rim='#8c181b', out=2, drips=0, seed=1, hi='#ffd8c8', lo='#2e0f13', shadow=3, drip_col='#b01d1d', y_range=None):
    """Maska -> RGBA (lp): pasy barwy w pionie, faza (światło z lewej-góry), czarny obrys + bordowa obwódka, cień, zacieki."""
    rs = np.random.RandomState(seed)
    pad = out + 2 + shadow + 26
    m = np.pad(m, pad)
    h, w = m.shape
    ys = np.where(m.any(1))[0]
    y0, y1 = (ys.min(), ys.max()) if y_range is None else (y_range[0] + pad, y_range[1] + pad)
    res = np.zeros((h, w, 4), np.uint8)
    cols = np.array([hexc(c) for c in bands], np.uint8)
    t = np.clip((np.arange(h) - y0) / max(1, (y1 - y0)), 0, 0.999)
    bi = (t * len(bands)).astype(int)
    # zacieki krwi z dolnych krawędzi
    dm = np.zeros_like(m)
    if drips:
        bot = m & ~np.roll(m, -1, 0)
        xs = np.where(bot.any(0))[0]
        for x in rs.choice(xs, min(drips, len(xs)), replace=False):
            yb = np.where(bot[:, x])[0].max()
            ln = rs.randint(4, 15)
            dm[yb:yb + ln, x:x + 2] = True
            dm[yb + ln - 1:yb + ln + 2, x - 1:x + 3] = True; dm[yb + ln + 2, x:x + 2] = True
    body = m | dm
    o1 = dil(body, out)
    o2 = dil(o1, 1, K4)
    if shadow:
        sh = np.roll(np.roll(o2, shadow, 0), shadow, 1)
        res[sh] = (0x0d, 0x0c, 0x0f, 150)
    res[o2] = hexc(rim) + (255,)
    res[o1] = (0x0d, 0x0c, 0x0f, 255)
    res[dm, :3] = hexc(drip_col); res[dm, 3] = 255
    dhi = dm & ~np.roll(dm, 1, 1); res[dhi & dm, :3] = hexc('#d6453c')
    fill = cols[bi][:, None, :].repeat(w, 1)
    res[m, :3] = fill[m]; res[m, 3] = 255
    top = m & (~np.roll(m, 1, 0) | ~np.roll(m, 1, 1))
    botm = m & (~np.roll(m, -1, 0) | ~np.roll(m, -1, 1)) & ~top
    res[botm, :3] = hexc(lo)
    res[top, :3] = hexc(hi)
    return Image.fromarray(res, 'RGBA'), pad


def small_text(txt, size=16, scale=3, col='#f3d8d8', rim='#6e1719', spacing=2):
    f = ImageFont.truetype(FONT, size)
    im = Image.new('L', (len(txt) * (size + spacing * 2) + 40, size * 3), 0); d = ImageDraw.Draw(im); d.fontmode = '1'
    x = 10
    for ch in txt:
        d.text((x, size), ch, font=f, fill=255); x += int(d.textlength(ch, font=f)) + spacing
    a = np.asarray(im) > 127
    # font 16 px ma piksel 2x2 -> zmniejsz do siatki 1 px
    a = a[::2, ::2]
    ys, xs = np.where(a); a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    a = np.pad(a, 4)
    res = np.zeros(a.shape + (4,), np.uint8)
    o1 = dil(a, 1); o2 = dil(o1, 1, K4)
    sh = np.roll(np.roll(o2, 1, 0), 1, 1); res[sh] = (0x0d, 0x0c, 0x0f, 150)
    res[o2] = hexc(rim) + (255,); res[o1] = (0x0d, 0x0c, 0x0f, 255); res[a] = hexc(col) + (255,)
    lo_ = a & ~np.roll(a, -1, 0); res[lo_, :3] = hexc('#d8b5b5') if col == '#f3d8d8' else res[lo_, :3]
    im = Image.fromarray(res, 'RGBA')
    return im.resize((im.width * scale, im.height * scale), Image.NEAREST)


# ------------------------------------------------------------------ ornamenty (kute żelazo, ciernie)
class Iron:
    def __init__(s, w, h):
        s.w, s.h = w, h
        s.im = np.zeros((h * SSX, w * SSX), np.uint8)
    def stroke(s, pts):
        """pts: [(x,y,r)] – łańcuch kół (lp)."""
        for (x0, y0, r0), (x1, y1, r1) in zip(pts, pts[1:]):
            n = int(max(abs(x1 - x0), abs(y1 - y0)) * SSX / 2) + 2
            for i in range(n + 1):
                t = i / n
                cv2.circle(s.im, (int((x0 + (x1 - x0) * t) * SSX), int((y0 + (y1 - y0) * t) * SSX)), max(1, int((r0 + (r1 - r0) * t) * SSX)), 255, -1)
    def spiral(s, cx, cy, r0, r1, a0, turns, w0=2.2, w1=0.7, n=90):
        pts = []
        for i in range(n + 1):
            t = i / n
            r = r0 + (r1 - r0) * t; a = a0 + turns * 2 * math.pi * t
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a), w0 + (w1 - w0) * t))
        s.stroke(pts); return pts
    def poly(s, pts):
        cv2.fillPoly(s.im, [np.array([(x * SSX, y * SSX) for x, y in pts], np.int32)], 255)
    def thorn(s, x, y, ang, ln=6, w=1.6):
        a = math.radians(ang); dx, dy = math.cos(a), math.sin(a)
        s.poly([(x - dy * w, y + dx * w), (x + dy * w, y - dx * w), (x + dx * ln, y + dy * ln)])
    def mask(s):
        return s.im.reshape(s.h, SSX, s.w, SSX).mean((1, 3)) > 127


IRON_BANDS = ['#353441', '#24232a', '#1b1a1d', '#1b1a1d', '#17161b', '#0d0c0f']


def iron_style(m, rim='#8c181b', hi='#77758a', shadow=2):
    """Czarne żelazo z czerwonym światłem krawędzi i bordową obwódką."""
    pad = 6
    m = np.pad(m, pad); h, w = m.shape
    res = np.zeros((h, w, 4), np.uint8)
    o1 = dil(m, 1, K4); o2 = dil(o1, 1, K4)
    sh = np.roll(np.roll(o2, shadow, 0), shadow, 1); res[sh] = (0x0d, 0x0c, 0x0f, 140)
    res[o2] = hexc(rim) + (255,)
    res[o1] = (0x0d, 0x0c, 0x0f, 255)
    res[m] = (0x35, 0x34, 0x41, 255)
    top = m & (~np.roll(m, 1, 0) | ~np.roll(m, 1, 1))
    bot = m & (~np.roll(m, -1, 0) | ~np.roll(m, -1, 1)) & ~top
    res[bot, :3] = hexc('#1b1a1d'); res[top, :3] = hexc(hi)
    inner = m & ~top & ~bot
    return Image.fromarray(res, 'RGBA'), pad


def skull_img(rp=BONE, sc=1.0, eye=('#b8201f', '#f59a2a'), seed=11):
    s = Sym(int(42 * sc) + 2, int(46 * sc) + 2, seed=seed)
    big_skull(s, 1, 1, rp, eye=eye, sc=sc)
    im, _ = fin(s, shadow=True)
    a = np.asarray(im).copy()
    al = a[..., 3] == 255
    rim = dil(al, 1, K4) & ~al
    a[rim] = hexc('#8c181b') + (255,)
    return Image.fromarray(a, 'RGBA')
