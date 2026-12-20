"""Szkice maszyny bonusowej: A Kostnica, B Krwawy ołtarz, C Paszcza demona. Wyjście 869x1810 (jak art/boczny.png)."""
import sys, json
from base import *
DEMON = ramp('#1a0c0e', '#3a1216', '#6a1a1a', '#9c2a1e', '#d0502c')
_argv = sys.argv[1:]; sys.argv = sys.argv[:1]
sys.path.insert(0, REPO + '/art/v3')
import gen_side_panel_v6 as G

STOPS = [16, 28, 40, 54, 74, 112]
RAMPS = {
    'A': dict(frame=['#100e12', '#1f1b20', '#3e353a', '#786763', '#bfa998', '#f2e6d0'],
              banner=['#0a090c', '#131116', '#1d1a22', '#4a3f42', '#bfa99a', '#f2e6d0'],
              knob=['#2a2226', '#5d4a4c', '#8a7068', '#b89e8c', '#e0d0b8', '#fff6e4']),
    'B': dict(frame=['#0e0608', '#260a12', '#4c0e1c', '#7a1824', '#b4502c', '#ecc060'],
              banner=['#1a0306', '#4a070c', '#86101a', '#b02a1e', '#e2b04e', '#f8e698'],
              knob=['#35241a', '#64431f', '#93692b', '#c0963f', '#e4c877', '#fff4c0'],
              gold=['#120a07', '#2e1c0e', '#5e3f1a', '#9c7030', '#d4a84a', '#f6e090']),
    'C': dict(frame=['#08070a', '#121015', '#1f1a22', '#33262c', '#7a2c1c', '#f08a30'],
              banner=['#0c0406', '#1e0709', '#3a0a0c', '#5c100e', '#e2571e', '#fbd35a'],
              knob=['#3a0a0c', '#7a1410', '#b8201f', '#e2571e', '#f59a2a', '#fff0b0']),
}
CELL = ['#0c0a0f', '#131017', '#1b1720', '#262029', '#342c38', '#4a4050']


def cell_mask():
    m = np.zeros((H, W), bool)
    for x, y, w, h in G.REEL_SRC:
        x += 1
        im = Image.new('L', (W, H), 0)
        from PIL import ImageDraw
        c = 12; i = 9
        x0, y0, x1, y1 = x + i, y + i, x + w - i, y + h - i
        ImageDraw.Draw(im).polygon([(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)], fill=255)
        m |= np.asarray(im) > 0
    return m


def poly_mask(pts):
    from PIL import ImageDraw
    im = Image.new('L', (W, H), 0); ImageDraw.Draw(im).polygon(pts, fill=255)
    return np.asarray(im) > 0


def grade(rgb, v, knob=True):
    R = RAMPS[v]
    a = rgb.astype(np.float32)
    red = (a[..., 0] - a[..., 2] > 9) & (a[..., 0] > a[..., 1] * 1.45)
    red = cv2.morphologyEx(red.astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)) > 0
    yy, xx = np.mgrid[0:H, 0:W]
    kn = (xx - G.KNOB_C[0]) ** 2 + (yy - G.KNOB_C[1]) ** 2 <= (G.KNOB_R + 1) ** 2
    out = gradmap(a, STOPS, [hexc(c) for c in R['frame']])
    ban = red & ~kn
    ban[1170:1350, 180:700] = False
    out[ban] = gradmap(a, STOPS, [hexc(c) for c in R['banner']])[ban]
    cm = cell_mask()
    cellcols = [hexc(c) for c in CELL]
    tint = {'A': (1.0, 0.98, 1.0), 'B': (1.12, 0.9, 0.92), 'C': (1.1, 0.92, 0.9)}[v]
    out[cm] = (gradmap(a, STOPS, cellcols) * np.array(tint, np.float32))[cm]
    if v == 'B':
        g = gradmap(a, [16, 24, 32, 44, 60, 100], [hexc(c) for c in R['gold']])
        grid = np.zeros((H, W), bool); grid[392:968, 174:692] = True
        gm = grid & ~cv2.dilate(cm.astype(np.uint8), np.ones((5, 5), np.uint8)).astype(bool)
        for sx in (141, 729):          # iglice + kołnierze
            gm |= poly_mask([(sx, 68), (sx + 36, 190), (sx + 52, 200), (sx + 52, 236), (sx - 52, 236), (sx - 52, 200), (sx - 36, 190)])
        gm |= poly_mask([(432, 8), (474, 50), (432, 96), (392, 50)])
        gm[1020:1130, 262:602] |= True      # ramka tabliczki czasu
        gm &= ~ban
        g2 = gradmap(a, STOPS, [hexc(c) for c in R['gold']])
        sel = gm & ~grid; out[sel] = g2[sel]
        sel = gm & grid; out[sel] = g[sel]
    grade.last_gm = gm if v == 'B' else None; grade.last_grid = grid if v == 'B' else None
    out[1178:1342, 188:688] = a[1178:1342, 188:688] * np.array({'A': (0.95, 0.93, 0.95), 'B': (1.08, 0.86, 0.86), 'C': (1.0, 0.86, 0.86)}[v], np.float32)
    if knob:
        kk = gradmap(a, [20, 34, 44, 58, 80, 126], [hexc(c) for c in R['knob']])
        k2 = kn & (a[..., 0] - a[..., 2] > 6)
        out[k2] = kk[k2]
    return out


# ---------------------------------------------------------------- nakładki (układ logiczny, 1 lp = 3 px)
def overlay_A(base):
    cv = Image.new('RGBA', (W + 3, H + 3), (0, 0, 0, 0))
    # skrzyżowane piszczele za czaszką
    s = Sym(100, 80, seed=4)
    for sg in (-1, 1):
        x0, y0, x1, y1 = 50 - sg * 36, 66, 50 + sg * 36, 14
        m = s.chain([(x0, y0, 3.0), (x1, y1, 3.0)])
        dx, dy = (x1 - x0), (y1 - y0); n = math.hypot(dx, dy); px_, py_ = -dy / n, dx / n
        for ex, ey in ((x0, y0), (x1, y1)):
            m |= s.ellipse(ex + px_ * 3, ey + py_ * 3, 4.0) | s.ellipse(ex - px_ * 3, ey - py_ * 3, 4.0)
        s.part(m, IVORY, R=3.4, bulge=0.9, noise=0.08)
    place(cv, s, 144 - 50, 30)
    # wielka czaszka
    s = Sym(70, 74, seed=11)
    big_skull(s, 4, 4, IVORY, eye=('#b8201f', '#f59a2a'), sc=1.45)
    place(cv, s, 144 - 4 - 29, 68 - 4 - 34)
    # dwie mniejsze po bokach
    for sg in (-1, 1):
        s = Sym(40, 44, seed=20 + sg)
        big_skull(s, 2, 2, BONE, eye=None, sc=0.72)
        place(cv, s, 144 + sg * 44 - 16, 76, flip=sg > 0)
    # fryz z czaszek na belce
    s = Sym(180, 16, seed=9)
    for i in range(9):
        mini_skull(s, 12 + i * 19.3, 7, IVORY if i % 2 == 0 else BONE, sc=0.95)
    place(cv, s, 145 - 89.5, 111)
    # gromnice na filarach
    for cx in (47, 243):
        s = Sym(40, 70, seed=cx)
        candle(s, 20, 62, h=34, w=7.5, rp=WAXR, fl=17)
        place(cv, s, cx - 20, 4)
    # małe świece na kołnierzach dolnych filarów i w niszach + stosy czaszek w niszach
    for cx, n in ((87, 5), (203, 5)):
        s = Sym(60, 40, seed=cx)
        pos = [(12, 33), (24, 34), (36, 33), (18, 24), (30, 24)][:n]
        for i, (x, y) in enumerate(pos):
            mini_skull(s, x, y, BONE if i % 2 else IVORY, sc=1.0)
        place(cv, s, cx - 24, 523)
    return cv


def glow_A(a):
    for cx in (141, 729):
        glow(a, cx + 3, 66, 120, (90, 34, 10), 1.0)
    glow(a, 432, 205, 150, (40, 12, 6), 0.7)
    return a


def overlay_B(base):
    cv = Image.new('RGBA', (W + 3, H + 3), (0, 0, 0, 0))
    # medalion w tympanonie
    s = Sym(72, 72, seed=3)
    s.part(s.ellipse(36, 36, 33), GOLD, R=3.0, bulge=1.0, noise=0.05)
    s.part(s.ellipse(36, 36, 29.5), ramp('#14060a', '#240810', '#3a0c16', '#52101c'), R=30, bulge=0.25, noise=0.2, nscale=6, seam=GOLD[0])
    for i in range(12):                      # promienie
        an = i * math.pi / 6 + math.pi / 12
        s.line(int(36 + 22 * math.cos(an)), int(36 + 22 * math.sin(an)), int(36 + 28 * math.cos(an)), int(36 + 28 * math.sin(an)), hexc('#6e1719'))
    place(cv, s, 144 - 36, 68 - 36)
    # kielich
    KC = 1.3
    s = KSym(50, 60, KC, seed=5)
    cup = (s.ellipse(25, 12, 14, 17) & s.rect(0, 12, 50, 40)) | s.ellipse(25, 11.5, 14.6, 3.6)
    stem = s.rect(22.6, 28, 27.4, 44) | s.ellipse(25, 35, 5, 3)
    foot = s.poly([(13, 50), (37, 50), (29, 43), (21, 43)]) | s.rect(12, 49, 38, 52.5)
    s.part(stem | foot, GOLDB, R=4, bulge=0.9, noise=0.04)
    s.part(cup, GOLDB, R=9, bulge=0.9, noise=0.05)
    s.part(s.ellipse(25, 11.2, 12.2, 2.3), BLOOD, R=4, bulge=0.6, seam=GOLDB[0], bias=0.2)
    s.part(s.ellipse(25, 19, 2.6), BLOOD, R=2.6, seam=GOLDB[0], bias=0.1)        # rubin
    for x, ln in ((13.5, 13), (17, 7), (35.5, 18), (31, 5)):
        drip(s, x, 12.5, ln, 1.5)
    place(cv, s, 144 - 25 * KC, 68 - 30 * KC)
    # łańcuchy: girlandy od kołnierzy iglic do zwornika + pionowe na filarach
    s = Sym(290, 130, seed=6)
    for sg in (-1, 1):
        pts = []
        x0, y0, x1, y1 = 145 + sg * 98, 70, 145 + sg * 14, 20
        for i in range(25):
            t = i / 24
            pts.append((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t + 30 * math.sin(math.pi * t) * (1 - 0.3 * t)))
        chain_links(s, pts, GOLD, step=4.6, r=2.7)
    place(cv, s, 0, 0)
    for x, y0, y1 in ((47, 243, 352), (243, 128, 200)):
        s = Sym(20, 130, seed=x)
        chain_links(s, [(10, 4), (10, 4 + (y1 - y0))], STEEL[:4] + [STEEL[4]], step=4.6, r=2.7)
        e = y1 - y0 + 8
        s.part(s.chain([(10, e, 1.0), (10, e + 5, 1.0)]) | (s.ellipse(8.5, e + 8, 4) & ~s.ellipse(8.5, e + 7, 2.6) & s.rect(0, e + 6, 20, e + 14)), STEEL, R=1.2, bias=0.1)
        place(cv, s, x - 10, y0 - 4)
    # krew ściekająca z belki na ramę okna
    s = Sym(180, 44, seed=7)
    xs = [6, 15, 27, 34, 52, 61, 78, 96, 103, 121, 133, 150, 158, 171]
    ln = [9, 20, 6, 13, 26, 8, 12, 5, 17, 9, 30, 7, 14, 10]
    pool = s.rect(2, 0, 178, 3.2)
    for x, l in zip(xs, ln): pool |= s.chain([(x, 2, 2.2), (x, l * 0.5, 1.4), (x, l - 1.6, 1.3), (x, l, 1.9)])
    s.part(pool, BLOOD, R=2.2, bulge=1.0, bias=0.08)
    for x, l in zip(xs, ln): s.px([(int(x - 1), int(l - 1))], BLOOD[4])
    place(cv, s, 145 - 90, 123)
    # złote czaszki-ćwieki? – rubiny w narożach tabliczki czasu
    for x in (93, 196):
        s = Sym(10, 10, seed=x)
        s.part(s.ellipse(5, 5, 3.2), BLOOD, R=3.2, seam=GOLD[0], bias=0.12)
        place(cv, s, x - 5, 358 - 5)
    # kałuża krwi w niszach
    for cx in (87, 203):
        s = Sym(10, 40, seed=cx + 1)
        drip(s, 5, 2, 16 if cx < 100 else 24, 1.5)
        place(cv, s, cx - 9, 472)
    return cv


def glow_B(a):
    glow(a, 432, 190, 170, (70, 18, 8), 0.9)
    return a


def overlay_C(base):
    cv = Image.new('RGBA', (W + 3, H + 3), (0, 0, 0, 0))
    # rogi zamiast iglic
    for sg, cx in ((-1, 47), (1, 243)):
        s = Sym(70, 76, seed=3)
        sp = [(35, 66, 10.5), (33, 52, 9.6), (34, 38, 8.0), (39, 26, 6.2), (46, 16, 4.2), (54, 9, 2.4), (61, 5, 0.8)]
        m = s.chain(sp)
        s.part(m, HORN, R=8, bulge=0.9, noise=0.1, nscale=4)
        for i in range(6):                   # pierścienie rogu
            (x, y, r) = sp[i]; (x2, y2, r2) = sp[i + 1]
            for t in (0.2, 0.7):
                px_, py_, pr = x + (x2 - x) * t, y + (y2 - y) * t, r + (r2 - r) * t
                dx, dy = x2 - x, y2 - y; n = math.hypot(dx, dy)
                s.shift(s.chain([(px_ + dy / n * pr, py_ - dx / n * pr, 0.55), (px_ - dy / n * pr, py_ + dx / n * pr, 0.55)]) & m, -1)
        place(cv, s, cx - 35, -3, flip=sg > 0)
    # rogi łba (za twarzą)
    for sg in (-1, 1):
        s = Sym(60, 70, seed=5)
        sp = [(46, 50, 8), (36, 44, 7.4), (26, 34, 6.2), (20, 22, 4.6), (19, 12, 2.8), (21, 5, 1.0)]
        m = s.chain(sp)
        s.part(m, HORN, R=6, bulge=0.9, noise=0.1, nscale=4)
        for i in range(5):
            (x, y, r) = sp[i]; (x2, y2, r2) = sp[i + 1]
            px_, py_, pr = (x + x2) / 2, (y + y2) / 2, (r + r2) / 2
            dx, dy = x2 - x, y2 - y; n = math.hypot(dx, dy)
            s.shift(s.chain([(px_ + dy / n * pr, py_ - dx / n * pr, 0.55), (px_ - dy / n * pr, py_ + dx / n * pr, 0.55)]) & m, -1)
        if sg < 0: place(cv, s, 144 - 22 - 46, 68 - 20 - 50)
        else: place(cv, s, 144 + 22 - 14, 68 - 20 - 50, flip=True)
    # łeb demona
    KD = 1.28
    s = KSym(80, 84, KD, seed=8)
    head = s.ellipse(40, 30, 25, 22) | s.poly([(16, 34), (64, 34), (56, 58), (48, 70), (32, 70), (24, 58)]) | s.poly([(15, 24), (6, 38), (20, 44)]) | s.poly([(65, 24), (74, 38), (60, 44)])
    s.part(head, DEMON, R=14, bulge=0.85, noise=0.18, nscale=5)
    brow = s.poly([(17, 24), (38, 35), (38, 39), (17, 30)]) | s.poly([(63, 24), (42, 35), (42, 39), (63, 30)])
    s.shift(brow & head, +1)
    for sg in (-1, 1):
        ex = 40 + sg * 12.5
        e = s.poly([(ex - sg * 9, 43.5), (ex + sg * 9, 33), (ex + sg * 10, 41), (ex + sg * 2, 46.5)])
        s.fill(e, FIRE[0])
        s.fill(s.poly([(ex - sg * 6.5, 43), (ex + sg * 7.5, 35.5), (ex + sg * 8, 40), (ex + sg * 2, 44.8)]), FIRE[2])
        s.fill(s.poly([(ex - sg * 2, 42.3), (ex + sg * 5.5, 37.8), (ex + sg * 5.5, 40), (ex + sg * 2, 43.2)]), FIRE[4])
        s.fill(s.rect(ex + sg * 1.2 - 0.6, 37, ex + sg * 1.2 + 0.6, 45), DEEP)   # źrenica-szczelina
    s.fill(s.poly([(38.2, 48), (40, 44), (41.8, 48), (41.2, 53), (38.8, 53)]), DEEP)   # nozdrza
    mouth = s.poly([(27, 57), (53, 57), (49, 68), (31, 68)])
    s.fill(mouth, DEEP)
    for i, x in enumerate((28.5, 33, 37.5, 42.5, 47, 51.5)):
        l = 7 if i in (0, 5) else 4
        s.part(s.poly([(x - 2, 57), (x + 2, 57), (x, 57 + l)]), IVORY, R=1.5, bias=0.25)
    for x in (34, 40, 46):
        s.part(s.poly([(x - 2, 68), (x + 2, 68), (x, 63.5)]), IVORY, R=1.5, bias=0.1)
    place(cv, s, 144 - 40 * KD, 70 - 44 * KD)
    # kły wokół okna bębnów
    s = Sym(180, 40, seed=12)
    xs = np.linspace(5, 175, 20)
    for i, x in enumerate(xs):
        l = 30 if i in (0, 19) else (20 if i in (6, 13) else (9 + (i * 5) % 5))
        w = 5.6 if l > 25 else (4.8 if l > 12 else 4.0)
        s.part(s.poly([(x - w, 0), (x + w, 0), (x + 0.6, l)]), IVORY, R=2.6, bulge=0.9, bias=0.02, noise=0.05)
    place(cv, s, 145 - 90, 127)
    s = Sym(180, 30, seed=13)
    for i, x in enumerate(xs[:-1] + 4.5):
        l = 18 if i in (6, 12) else (8 + (i * 3) % 5)
        w = 4.8 if l > 12 else 4.0
        s.part(s.poly([(x - w, 28), (x + w, 28), (x - 0.6, 28 - l)]), IVORY, R=2.6, bulge=0.9, bias=-0.05, noise=0.05)
    place(cv, s, 145 - 90, 326 - 28)
    # dziąsła: ciemnoczerwony pas nad i pod kłami
    # oczy w niszach
    for cx, cy in ((87, 497), (203, 497)):
        s = Sym(40, 14, seed=cx)
        for sg in (-1, 1):
            ex = 20 + sg * 8
            s.fill(s.poly([(ex - sg * 5.5, 9), (ex + sg * 5.5, 3.5), (ex + sg * 5.5, 8), (ex, 10.5)]), FIRE[1])
            s.fill(s.poly([(ex - sg * 2, 8.4), (ex + sg * 4, 5.4), (ex + sg * 4, 7.4), (ex, 9.2)]), FIRE[3])
        place(cv, s, cx - 20, cy - 7, shadow=False)
    return cv


def glow_C(a):
    for ex in (144 - 12.5, 144 + 12.5):
        glow(a, ex * 3, 66 * 3, 110, (110, 30, 8), 0.8)
    for cx in (262, 610):
        glow(a, cx, 1492, 90, (80, 22, 6), 0.9)
    glow(a, 435, 680, 420, (36, 6, 4), 0.6, levels=6)
    return a


OV = dict(A=(overlay_A, glow_A), B=(overlay_B, glow_B), C=(overlay_C, glow_C))


def build(v, rgb, knob=True):
    ov, gl = OV[v]
    a = grade(rgb, v, knob)
    a = gl(a)
    im = Image.fromarray(np.clip(a + 0.5, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')
    cv = ov(im).crop((0, 0, W, H))
    cva = np.asarray(cv)
    if v in ('A', 'C'):                     # światło emisyjne NA nakładkach (płomienie, oczy) – lekka poświata wokół
        pass
    im.alpha_composite(cv)
    return im


if __name__ == '__main__':
    src = Image.open(SRC).convert('RGBA')
    rgb = np.asarray(src.convert('RGB'))
    which = _argv or ['A', 'B', 'C']
    for v in which:
        im = build(v, rgb)
        im.convert('RGB').save(OUT + '/panel_%s.png' % v)
        print('panel', v)
