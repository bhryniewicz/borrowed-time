"""Obróbka: rendery three.js -> malarstwo v6 (ziarno, tony, obrys), prąd, taśmy, fragment.json i podgląd.

python3 pack.py <katalog roboczy> <katalog wyników>
"""
import json
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

R = Path(__file__).resolve().parents[5]
W = Path(sys.argv[1])
OUT = Path(sys.argv[2])
P = 'bonus_volt_b_'
VOID, VOLT, VDARK, CORE = [np.array(c, float) for c in ((14, 14, 17), (85, 159, 232), (39, 82, 144), (243, 216, 216))]
RAMP = np.array([[14, 14, 17], [21, 20, 24], [27, 26, 29], [36, 35, 42], [44, 43, 55], [53, 52, 65], [66, 64, 80], [78, 77, 93],
                 [94, 95, 110], [116, 119, 138], [142, 146, 160], [169, 173, 184]], float)
DRUM = (97, 228, 421, 582)
TIMER = (160, 612, 358, 673)
N, FPS = 16, 14
rng = np.random.default_rng(7)


def load(p):
    return np.array(Image.open(p).convert('RGBA')).astype(float)


normal = load(W / 'base/normal.png')
frame0 = load(W / 'base/frame_v6.png')
wall = np.zeros((1080, 519, 4))
wall[694:1050] = load(W / 'base/wall.png')
grain = frame0[..., :3].mean(2)
grain = grain - nd.gaussian_filter(grain, 6)
src = grain[262:330, 122:196]                       # ziarno płyty pola v6, bez spoin
src = np.concatenate([src, src[::-1]], 0)
src = np.concatenate([src, src[:, ::-1]], 1)
GR = np.tile(src, (8, 4))[:1080, :519]
soft = nd.gaussian_filter(rng.normal(size=(270, 130)), (1.6, .8))
SPOT = np.repeat(np.repeat(soft / soft.std(), 4, 0), 4, 1)[:1080, :519]
SPOT = nd.zoom(SPOT, (1080 / SPOT.shape[0], 519 / SPOT.shape[1]), order=0)


def quant(rgb):
    """Tony jak w v6: szarości schodzą na rampę palety, barwne (porcelana, czerwień) na 6 stopni jasności."""
    lum = rgb @ np.array([.3, .5, .2])
    sat = rgb.max(-1) - rgb.min(-1)
    lr = RAMP @ np.array([.3, .5, .2])
    i = np.abs(lum[..., None] - lr).argmin(-1)
    grey = RAMP[i]
    step = np.maximum(14, np.round(lum / 15) * 15)
    col = rgb * (step / np.maximum(lum, 1))[..., None]
    return np.where((sat > 26)[..., None], col, grey)


_cache = {}


def layer(shot, paint=True):
    """Render -> warstwa RGBA 1:1: ziarno, przecierki, tony, obrys void; emi = maska świecenia."""
    if shot in _cache:
        return [a.copy() for a in _cache[shot]]
    col = Image.open(W / f'raw/{shot}_col.png').convert('RGBA')
    c = np.array(col.convert('RGBa').resize((519, 1080), Image.BOX)).astype(float)
    a = c[..., 3] / 255
    rgb = c[..., :3] / np.maximum(a, 1e-3)[..., None]
    em = np.array(Image.open(W / f'raw/{shot}_emi.png').convert('RGB').resize((519, 1080), Image.BOX)).astype(float) / 255
    emi, front = em[..., 0], em[..., 1] > .5         # G = lico skrzydła (gotowe malarstwo v6)
    idr = np.array(Image.open(W / f'raw/{shot}_id.png').convert('RGBA'))[1::3, 1::3].astype(int)
    ids = np.where(idr[..., 3] > 0, idr[..., 0] * 256 + idr[..., 1] + 1, 0)
    hot = emi > .12
    r = rgb * .80
    r = r + (GR * 1.5 + np.where(SPOT > .9, -7, 0))[..., None] * (~hot)[..., None]
    lum = r.mean(-1)
    r = quant(np.clip(r, 0, 255))
    wear = (SPOT > 1.75) & (lum > 74) & (rgb.max(-1) - rgb.min(-1) < 40) & ~hot   # różowe przecierki z v6
    r[wear] = (143, 110, 112)
    r = np.where(front[..., None], rgb, r)
    edge = np.zeros(ids.shape, bool)
    for ax in (0, 1):
        d = np.diff(ids, axis=ax) != 0
        if ax == 0:
            edge[1:] |= d & (ids[1:] > 0)
        else:
            edge[:, 1:] |= d & (ids[:, 1:] > 0)
    r[edge & ~hot] *= .34
    m = a > .5
    ring = nd.binary_dilation(m, iterations=2) & ~m
    ring1 = nd.binary_dilation(m) & ~m
    al = m.astype(float)
    al[ring] = .55
    al[ring1] = 1
    r[ring] = VOID * .7
    out = np.dstack([r, al * 255])
    _cache[shot] = (out, np.where(m, emi, 0))
    return out.copy(), _cache[shot][1].copy()


def over(dst, src, dy=0, clip=None):
    s = src if not dy else np.roll(src, dy, 0)
    if dy < 0:                                      # bez zawijania na dół panelu
        s[dy:] = 0
    al = s[..., 3:] / 255
    if clip is not None:
        al = al * clip[..., None]
    dst[..., :3] = dst[..., :3] * (1 - al) + s[..., :3] * al
    return dst


def glow(dst, emi, k=1.0, mask=None):
    """Poświata prądu na sąsiednim metalu: volt-dark, w tonach (bez gładkiego gradientu)."""
    g = nd.gaussian_filter(emi, 9) * 1.5 + nd.gaussian_filter(emi, 3) * .5
    g = np.round(np.clip(g, 0, 1) * 9) / 9 * k
    if mask is not None:
        g = g * mask
    base = dst[..., :3]
    dst[..., :3] = base + (np.array([30, 74, 138.]) * (.35 + base.mean(-1, keepdims=True) / 90)) * g[..., None] * .75
    return dst


def dim(dst_layer, emi, k):
    """Szkło niezapalone: k=0 ciemne, 1 pełny blask."""
    f = np.clip(emi * 1.4, 0, 1)[..., None]
    c = dst_layer[..., :3]
    dst_layer[..., :3] = c * (1 - f) + (c * (.32 + .68 * k) + 0) * f
    return dst_layer


# ---- prąd (kratka ×2, rdzeń / volt / volt-dark z ditherem) ----
def bolt(p0, p1, r, amp=.16, forks=2):
    pts = [np.array(p0, float), np.array(p1, float)]
    a = np.hypot(*(pts[1] - pts[0])) * amp
    while np.hypot(*(pts[1] - pts[0])) > 9 and len(pts) < 130:
        q = [pts[0]]
        for u, v in zip(pts[:-1], pts[1:]):
            d = v - u
            nrm = np.array([-d[1], d[0]]) / max(1e-3, np.hypot(*d))
            q += [(u + v) / 2 + nrm * r.normal() * a, v]
        pts, a = q, a * .55
    lines = [(pts, 1)]
    for _ in range(forks):
        i = int(r.integers(1, max(2, len(pts) - 1)))
        d = np.array(p1, float) - np.array(p0, float)
        ang = np.arctan2(d[1], d[0]) + r.choice([-1, 1]) * r.uniform(.5, 1.1)
        ln = np.hypot(*d) * r.uniform(.12, .28)
        lines += [(bolt(pts[i], pts[i] + ln * np.array([np.cos(ang), np.sin(ang)]), r, amp, 0)[0][0], 0)]
    return lines


def draw_arcs(lines, w=519, h=1080, ox=0, oy=0):
    """Zwraca RGBA łuków; grubość 1 = rdzeń z volt, 0 = odnoga."""
    gw, gh = (w + 1) // 2, (h + 1) // 2
    core, mid = Image.new('L', (gw, gh)), Image.new('L', (gw, gh))
    dc, dm = ImageDraw.Draw(core), ImageDraw.Draw(mid)
    for pts, big in lines:
        q = [((x - ox) / 2, (y - oy) / 2) for x, y in pts]
        dm.line(q, 255, 3 if big else 1)
        if big:
            dc.line(q, 255, 1)
    c, m = np.array(core) > 0, np.array(mid) > 0
    yy, xx = np.mgrid[:gh, :gw]
    d1 = nd.binary_dilation(m, iterations=1) & ~m
    d2 = nd.binary_dilation(m, iterations=3) & ~m & ~d1 & ((xx + yy) % 2 == 0)
    o = np.zeros((gh, gw, 4))
    o[d2] = (*VDARK, 130)
    o[d1] = (*VDARK, 235)
    o[m] = (*VOLT, 255)
    o[c] = (*CORE, 255)
    return np.repeat(np.repeat(o, 2, 0), 2, 1)[:h, :w]


def sparks(pts, r, n=7, spread=26):
    L = []
    for p in pts:
        for _ in range(n):
            a, d = r.uniform(0, 2 * np.pi), r.uniform(4, spread)
            q = (p[0] + np.cos(a) * d, p[1] + np.sin(a) * d * .8 + 4)
            L.append(([q, (q[0] + 2, q[1] + 1)], 0))
    return L


def glass(dst, seed, k, dy=0):
    """Szklana bańka w łuku (259,122): ciemne szkło, blik, łuk między cewką a elektrodami. k = moc 0..1."""
    yy, xx = np.mgrid[:1080, :519]
    cy = 119 + dy
    rr = np.hypot((xx - 259) / 45., (yy - cy) / 49.)
    neck = (np.abs(xx - 259) < 25) & (yy > cy + 38) & (yy < cy + 47)
    ins, rim = (rr < .95) | neck, (rr >= .95) & (rr < 1.0) & ~neck
    out = (rr >= 1.0) & (rr < 1.045)
    f = np.round((.16 + .5 * k * np.clip(1.05 - rr, 0, 1)) * 10) / 10
    f = np.where(ins, f, 0)[..., None]
    dst[..., :3] = dst[..., :3] * (1 - f * .8) + np.array([40, 92, 164.]) * f
    dst[rim, :3] = np.where((xx + yy * 1.4 < 259 + cy * 1.4)[rim][:, None], (116, 119, 138), (66, 72, 96))
    dst[out, :3] = VOID
    bl = (np.abs(rr - .8) < .035) & (xx < 245) & (yy < cy - 8) & (xx > 222)
    dst[bl, :3] = (169, 173, 184)
    dst[(np.abs(rr - .82) < .03) & (xx > 283) & (yy > cy + 14) & (yy < cy + 30), :3] = (80, 100, 138)
    if k > .25:
        r = np.random.default_rng(seed)
        L = []
        for s in (-1, 1):
            a = r.uniform(.15, 1.25)
            L += bolt((259, 100 + dy), (259 + s * 40 * np.cos(a), cy - 42 * np.sin(a)), r, .2, 1 if k > .6 else 0)
            if k > .6 and r.random() < .7:
                L += bolt((259 + s * 24, 115 + dy), (259 + s * 9, 100 + dy), r, .25, 0)
        arc = draw_arcs(L)
        over(dst, arc, clip=ins.astype(float))
    return dst


def needle(dst, x, v):
    im = Image.new('L', (519 * 3, 1080 * 3))
    a = np.pi * (.12 + .76 * v)
    x0, y0 = x, 642 + 6
    ImageDraw.Draw(im).line([(x0 * 3, y0 * 3), ((x0 - np.cos(a) * 14) * 3, (y0 - np.sin(a) * 14) * 3)], 255, 7)
    m = np.array(im.resize((519, 1080), Image.BOX)) > 110
    dst[m, :3] = (110, 23, 25)
    yy, xx = np.mgrid[:1080, :519]
    dst[np.hypot(xx - x0, yy - y0) < 3.2, :3] = (27, 26, 29)
    return dst


def lever_box():
    m = np.zeros((1080, 519), bool)
    for x0, y0, x1, y1 in ((419, 493, 452, 590), (450, 499, 482, 579), (480, 524, 500, 558)):
        m[y0:y1, x0:x1] = True
    return m


BOX = lever_box()


def scene(s):
    """Jedna klatka: s = słownik stanu. Zwraca (RGB, maska skrzydeł górnych)."""
    d = normal[..., :3].copy()
    lit = s['lit']
    if s['lo'] is not None:                         # wnęka dołu: mur + tablica
        over(d, wall)
        b, e = layer('board')
        xs = np.arange(519)
        on = np.clip((lit * 1.5 - xs / 519) * 3, 0, 1)[None, :]
        b = dim(b, e, on[..., None])
        over(d, b)
        d[694:706, 104:417] *= .6                   # cień gzymsu
        glow(d, e * on, .9)
    if s['props'] > 0:
        for n in ('pipes', 'gauges', 'ins'):
            b, e = layer(n)
            over(d, b, dy=-int((1 - s['props']) * 60) if n == 'ins' else 0)
        needle(d, 135, s['v'])
        needle(d, 383, s['v'] * .86)
    if s['bulb'] is not None:
        b, e = layer('bulb')
        yy = np.mgrid[:1080, :519][0]
        clip = (yy < 200).astype(float)
        dy = s['bulb']
        over(d, b, dy=dy, clip=clip)
        g = d.copy()
        glass(g, s['seed'], s['glass'], dy)
        d = np.where((yy < 197)[..., None], g, d)
        d[197:226] = np.where(np.abs(d[197:226] - d[197:226]) > 0, 0, d[197:226])
        if s['glass'] > .3:
            em = np.zeros((1080, 519))
            em[85:160, 222:298] = .55 * s['glass']
            glow(d, em, .8, mask=(yy < 215))
    leaves = np.zeros((1080, 519), bool)
    for kind in ('lo', 'up'):
        if s[kind] is None:
            continue
        b, e = layer(f'{kind}_{s[kind]}')
        b = dim(b, e, lit)
        if kind == 'up':
            hole = np.zeros((1080, 519), bool)
            hole[DRUM[1]:DRUM[3], DRUM[0]:DRUM[2]] = True
            leaves = b[..., 3] > 0
            hole &= ~leaves
            yy, xx = np.mgrid[:1080, :519]          # zastępcza czeluść z niebieskim światłem (w taśmie przezroczysta)
            q = np.clip(1.15 - np.abs(yy - 405) / 210, 0, 1)
            d[hole] = (np.array([22, 40, 74.]) * q[..., None])[hole]
            box = d.copy()
        over(d, b)
        if kind == 'up' and s['up'] >= 3:
            d[BOX] = np.where((frame0[..., :3].mean(2) > 0)[..., None], frame0[..., :3], 0)[BOX]
            if s['props'] > 0:
                p, _ = layer('pipes')
                p[..., 3] *= BOX
                over(d, p)
        glow(d, e * lit, .8 * lit, mask=~BOX if kind == 'up' else None)
    for L in s['arcs']:
        over(d, draw_arcs(L))
    if s['flash'] > 0:
        yy, xx = np.mgrid[:1080, :519]
        f = np.clip(1 - np.hypot((xx - 259) / 300, (yy - s['fy']) / 420), 0, 1)
        if s['fy'] == 400:
            f = f * (yy < 612)
        dz = ((xx // 2 + yy // 2) % 2) * .5 / 7         # dither ×2 zamiast gładkich pierścieni
        f = np.floor((f + dz) * 7) / 7 * s['flash']
        d = d + np.array([44, 96, 170.]) * f[..., None] * (.12 + d.mean(-1, keepdims=True) / 62)
    return np.clip(d, 0, 255), leaves


def final_state(**k):
    s = dict(up=7, lo=7, props=1, bulb=0, glass=1, lit=1, v=.8, arcs=[], flash=0, fy=400, seed=3)
    s.update(k)
    return s


def timeline():
    r = np.random.default_rng(11)
    tipL, tipR, key = (84, 41), (435, 41), (259, 12)
    seam = lambda a, b: bolt((259, a), (259, b), r, .07, 3)
    base = dict(up=None, lo=None, props=0, bulb=None, glass=0, lit=0, v=0, arcs=[], flash=0, fy=400, seed=1)
    T = [dict(base) for _ in range(N)]
    T[1].update(arcs=[bolt(tipL, (190, 60), r) + bolt(tipR, (330, 60), r) + sparks([tipL, tipR], r)])
    T[2].update(arcs=[bolt(tipL, key, r) + bolt(tipR, key, r) + bolt(key, (259, 232), r, .1, 3) + seam(232, 420)])
    T[3].update(up=0, arcs=[bolt(key, (259, 232), r, .1, 2) + seam(232, 578) + sparks([(259, 578)], r, 14, 40)], flash=.9, fy=400)
    T[4].update(up=1, lo=0, bulb=70, arcs=[seam(676, 955) + sparks([(259, 232), (259, 578)], r, 9)], flash=.6, fy=560)
    T[5].update(up=2, lo=1, bulb=50, arcs=[bolt((190, 300), (330, 350), r) + bolt((200, 520), (322, 480), r)], flash=.25)
    T[6].update(up=3, lo=2, bulb=28, props=.3, arcs=[bolt((170, 270), (350, 320), r) + bolt((205, 840), (320, 800), r)], flash=.15)
    T[7].update(up=4, lo=3, bulb=12, props=.7, arcs=[bolt((180, 880), (340, 870), r)])
    T[8].update(up=5, lo=4, bulb=0, props=1, arcs=[sparks([(30, 230), (488, 230), (30, 590), (488, 590)], r, 10)])
    T[9].update(up=6, lo=5, bulb=0, props=1, v=.1, arcs=[sparks([(30, 700), (488, 700), (30, 950), (488, 950)], r, 10)])
    T[10].update(up=7, lo=6, bulb=0, props=1, lit=.2, v=.25, glass=.1)
    T[11].update(up=7, lo=7, bulb=0, props=1, lit=.45, v=.5, glass=.3, arcs=[bolt((130, 846), (260, 850), r, .1)])
    T[12].update(up=7, lo=7, bulb=0, props=1, lit=.75, v=1, glass=.65, arcs=[bolt((190, 846), (390, 850), r, .1) + bolt(tipL, (225, 90), r) + bolt(tipR, (293, 90), r)])
    T[13].update(up=7, lo=7, bulb=0, props=1, lit=1, v=.95, glass=1, flash=.85, fy=120, arcs=[bolt(tipL, (225, 90), r) + bolt(tipR, (293, 90), r) + bolt(tipL, key, r) + bolt(tipR, key, r)])
    T[14].update(up=7, lo=7, bulb=0, props=1, lit=1, v=.72, glass=1, flash=.3, fy=120, seed=2, arcs=[sparks([tipL, tipR, (259, 180)], r, 8)])
    T[15] = final_state()
    return T


def save(a, name):
    Image.fromarray(np.clip(np.round(a), 0, 255).astype(np.uint8)).save(OUT / f'{P}{name}.png', optimize=True)


def box_mask(b):
    m = np.zeros((1080, 519), bool)
    m[b[1]:b[3], b[0]:b[2]] = True
    return m


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    fin, _ = scene(final_state())
    noflick, _ = scene(final_state(glass=.2))
    # rama: pod bębnem ciemna czeluść, zegar pusty
    top = np.dstack([fin, np.full((1080, 519), 255.)])
    save(top[:956], 'frame')
    # dół wysokości panelu: podstawa bez tablicy + przewody
    low = frame0[..., :3].copy()
    p, _ = layer('pipes')
    over(low, p)
    save(np.dstack([low, np.full((1080, 519), 255.)])[956:], 'bottom')
    fill = np.array(Image.open(R / 'assets/ui/side_panel/v6/side-panel-fill-wall.png').convert('RGBA')).astype(float)
    fp = p[985:986].repeat(fill.shape[0], 0)        # przewód powtarzalny w pionie
    al = fp[..., 3:] / 255
    fill[..., :3] = fill[..., :3] * (1 - al) + fp[..., :3] * al
    save(fill, 'fill')
    # mur dołu (nakładka jak side_panel_bonus_wall): mur + tablica; skrzydła są w ramie, więc wycięte
    wl, _ = scene(final_state())
    leaf, _ = layer('lo_7')
    a = np.where(wall[..., 3] > 0, 255., 0)
    save(np.dstack([wl, a])[694:1050], 'wall')
    frame_all = top.copy()
    frame_all[956:] = np.dstack([low, np.full((1080, 519), 255.)])[956:]
    m = a > 0
    frame_all[m, :3] = wl[m]
    # wajcha
    lv, _ = layer('lever')
    save(lv[421:528, 453:497], 'lever')
    kn, _ = layer('knob')
    save(kn[387:432, 470:515], 'lever_knob')

    # taśma przemiany
    T = timeline()
    tape = np.zeros((1080, 519 * N, 4))
    comp, holes = [], []
    drum = box_mask(DRUM)
    timer = box_mask(TIMER)
    for i, s in enumerate(T):
        f, leaves = scene(s)
        f = frame_all[..., :3].copy() if i == N - 1 else f
        comp.append(f)
        diff = np.abs(np.round(f) - normal[..., :3]).max(-1) > 0
        al = np.where(diff, 255., 0)
        if s['up'] is not None:
            al[drum & leaves] = 255
            if i >= 4 and i < N - 1:                # kieszeń liczników i zakładki: zawsze puste skrzydła, nie resztki żywego UI
                al[694:960, 104:417] = 255
            gap = drum & ~leaves
            arc = np.zeros((1080, 519), bool)
            for L in s['arcs']:
                arc |= draw_arcs(L)[..., 3] > 200
            al[gap] = np.where(arc[gap], 255, 0)
            if i < 7:                               # 3–7 px przy zawiasach: zwykła rama, nie krawędź bębna
                hinge = gap.copy()
                hinge[:, 104:414] = False
                f[hinge] = normal[hinge][:, :3]
                al[hinge] = 255
                gap &= ~hinge
            row = gap[405]
            xs = np.flatnonzero(row)
            holes.append([DRUM[0], DRUM[2]] if i >= 10 else [int(xs[0]), int(xs[-1]) + 1] if len(xs) else None)
        else:
            holes.append(None)
        if i >= 10:                                 # skrzydła stoją: bęben na wierzchu, jak w spoczynku
            al[drum] = 0
        al[timer] = 0
        tape[:, i * 519:(i + 1) * 519] = np.dstack([f, al])
    tape[tape[..., 3] == 0] = 0
    save(tape, 'morph')

    # pętla spoczynku 1: bańka w łuku (te same wymiary i miejsce co reel_morph_idle_medalion)
    K = 8
    mx, my, mw, mh = 192, 54, 134, 136
    idle = np.zeros((mh, mw * K, 4))
    for i in range(K):
        f, _ = scene(final_state(seed=20 + i, glass=(1, .85, 1, .7, .95, 1, .8, .9)[i]))
        a = np.where(np.abs(np.round(f) - np.round(fin)).max(-1) > 0, 255., 0)
        cut = np.dstack([f, a])[my:my + mh, mx:mx + mw]
        cut[cut[..., 3] == 0] = 0
        idle[:, i * mw:(i + 1) * mw] = cut
    save(idle, 'idle')
    # pętla 2: światło od tyłu bębna (nakładka nad walcem, okno 270×300 w (124,255))
    bl = np.zeros((300, 270 * K, 4))
    yy, xx = np.mgrid[:150, :135]
    X, Y = xx * 2 + 1, yy * 2 + 1
    side = np.minimum(X, 270 - X)
    ends = np.minimum(Y, 300 - Y)
    for i in range(K):
        r = np.random.default_rng(60 + i)
        k = (1, .88, .95, 1.1, .9, 1, .82, 1.05)[i]
        q = np.clip(1 - side / 34, 0, 1) + np.clip(1 - ends / 18, 0, 1) * .3
        q = np.where(side + ends < 30, 0, q)        # ścięte rogi okna
        q = q * np.clip(1.25 - np.abs(Y - 150) / 190, 0, 1)
        q = np.floor(np.clip(q * k, 0, 1) * 6) / 6
        c = VDARK + (VOLT - VDARK) * np.clip(q - .45, 0, 1)[..., None] * 1.1
        lay = np.dstack([c, q * 205])
        lay = np.repeat(np.repeat(lay, 2, 0), 2, 1)
        L = []
        for s in ((0,) if i % 3 == 0 else (1,) if i % 3 == 1 else ()):
            x = 7 if s == 0 else 262
            y0 = r.uniform(20, 170)
            L += bolt((x, y0), (x, y0 + r.uniform(60, 110)), r, .07, 0)
        arc = draw_arcs(L, 270, 300)
        on = arc[..., 3:] / 255
        lay = np.where(on > 0, arc, lay)
        bl[:, i * 270:(i + 1) * 270] = lay
    save(bl, 'backlight')
    # pętla 3: iskry na gałce (klatka 108×108, środek na gałce)
    kg = np.zeros((108, 108 * K, 4))
    for i in range(K):
        r = np.random.default_rng(90 + i)
        a0 = i * 2 * np.pi / K * 3
        L = []
        for j in range(2):
            a = a0 + j * np.pi + r.uniform(-.3, .3)
            pts = [np.array([54, 54]) + (21 + r.uniform(-2, 3)) * np.array([np.cos(a + t), np.sin(a + t)]) for t in np.linspace(0, 1.1, 7)]
            L.append((pts, 1))
            e = pts[-1]
            L.append(([e, e + 9 * np.array([np.cos(a + 1.4), np.sin(a + 1.4)])], 0))
        kg[:, i * 108:(i + 1) * 108] = draw_arcs(L, 108, 108)
    save(kg, 'knob_glow')
    # iskra 23×23, 8 klatek
    gl = np.zeros((23, 23 * 8, 4))
    for i in range(8):
        r = np.random.default_rng(130 + i)
        n = (1, 3, 5, 4, 3, 2, 1, 1)[i]
        L = [([(11, 11), (12, 11)], 1)] if i < 5 else []
        for _ in range(n):
            a, e = r.uniform(0, 6.28), (3, 6, 9, 10, 10, 10, 10, 10)[i]
            b = 0 if i < 3 else e - 3
            L.append(([(11 + np.cos(a) * b, 11 + np.sin(a) * b), (11 + np.cos(a) * e, 11 + np.sin(a) * e)], 0))
        gl[:, i * 23:(i + 1) * 23] = draw_arcs(L, 23, 23)
    save(gl, 'glint')
    np.savez_compressed(W / 'comp.npz', comp=np.array(comp, np.uint8), frame=np.round(frame_all[..., :3]).astype(np.uint8))
    meta(T, holes)


def meta(T, holes):
    at = lambda f, **k: dict(file=f'assets/sprites/v3/roj/{P}{f}.png', **k)
    j = {
        'variant': 'bonus_volt_b', 'coords': 'px panelu 519x1080, (0,0) = lewy górny róg', 'filter': 'nearest', 'scale': 1,
        'static': {
            'frame': at('frame', size=[519, 956], pos=[0, 0], replaces='side_panel_bonus_top'),
            'fill': at('fill', size=[519, 120], tile_y=True, replaces='side_panel_bonus_fill', note='120 px (jak v6 fill-wall), nie 24'),
            'bottom': at('bottom', size=[519, 124], pos=[0, 956], replaces='side_panel_bonus_bottom'),
            'wall': at('wall', size=[519, 356], pos=[0, 694], replaces='side_panel_bonus_wall'),
            'lever': at('lever', size=[44, 107], pos=[453, 421], pivot=[10.3, 95.7], replaces='side_panel_bonus_lever'),
            'lever_knob': at('lever_knob', size=[45, 45], pos=[470, 387], replaces='side_panel_bonus_lever_knob'),
        },
        'morph': at('morph', frame=[519, 1080], frames=N, fps=FPS, loop=False, pos=[0, 0], hit_frames=[3, 8, 13],
                    under='zwykła rama v6 (taśma przezroczysta tam, gdzie nic się nie zmienia); po klatce 15 podmień na ramę bonusu',
                    drum_gap=[{'frame': i, 'x': h} for i, h in enumerate(holes)], drum_gap_y=[228, 582],
                    drum_note='w szczelinie między skrzydłami taśma jest przezroczysta: pod nią rysuj bęben przycięty do x (null = bębna jeszcze nie widać)',
                    timer_hole=list(TIMER), hide_symbols_from=3, hide_counters_and_tabs_from=4, hide_hood_from=4, lever_swap_at=8, backlight_from=5,
                    back={'order': 'wstecz 15..0', 'fps': 18}, reduce_motion='bez taśmy, od razu klatka 15 / rama'),
        'idle': [
            at('idle', frame=[134, 136], frames=8, fps=10, loop=True, pos=[192, 54], replaces='reel_morph_idle_medalion'),
            at('backlight', frame=[270, 300], frames=8, fps=10, loop=True, pos=[124, 255], layer='nad walcem bębna, pod zapadką', note='nowa warstwa: światło od tyłu'),
            at('knob_glow', frame=[108, 108], frames=8, fps=12, loop=True, anchor=[54, 54], at=[491.7, 408.7], replaces='reel_morph_idle_galka'),
            at('glint', frame=[23, 23], frames=8, fps=15, loop=False, anchor=[11, 11], replaces='reel_morph_idle_blysk',
               points=[[84, 41], [435, 41], [259, 30], [122, 851], [399, 851], [122, 923], [399, 923], [506, 640], [13, 780]]),
        ],
    }
    (W / 'fragment.json').write_text(json.dumps(j, ensure_ascii=False, indent=1))


if __name__ == '__main__':
    main()
