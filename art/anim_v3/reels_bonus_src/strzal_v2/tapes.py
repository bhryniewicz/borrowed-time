"""Nowe taśmy Wielkiego Strzału v2 (siatka 1 lp = 3 px ekranu, 30 kl./s o ile nie napisano inaczej)."""
import sys, os
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE + '/old')
from fxlib import *                      # noqa: płótno, iskry, pierścienie, atlas (kopia z v1)
import banner as OB                      # tabliczka kwoty z v1
import font as F
HERE = os.path.dirname(os.path.abspath(__file__))   # fxlib nadpisuje HERE swoim katalogiem
from PIL import ImageFont, ImageDraw

BONE = F.BONE; INK = F.INK; HOT = F.HOT
STAGE = (233, 143)                       # środek pola gry w lp ekranu  → (699, 429) px
LW, LH, LC = 304, 120, (152, 59)         # płótno napisu (pętla, wersja statyczna), środek napisu
SW, SH, SC = 400, 240, (200, 120)        # płótno wbicia
BW_, BH_, BC = 336, 136, (168, 67)       # płótno uderzenia przy doliczeniu
MW, MH = 304, 190                        # płótno topnienia (środek napisu jak w pętli)
N_SEED, N_SLAM, N_LOOP, N_BUMP, N_MELT, N_RAYS = 26, 26, 54, 6, 16, 32
SLAM_S = [0.92, 1.08, 1.06, 0.98, 0.98, 1.0]
SLAM_TILT = [7.0, 6.0, 5.0, 4.5, 4.0, 4.0]
MELT_SRC = [(60, 66), (152, 50), (246, 44)]      # skąd wychodzą 3 strugi (lp płótna topnienia)
MELT_LAUNCH = 5                                  # klatka topnienia, w której strugi startują


def disc(a, cx, cy, r, c, dens=None, B=None):
    h, w = a.shape[:2]; Y, X = np.ogrid[0:h, 0:w]
    m = (X - cx) ** 2 + (Y - cy) ** 2 <= r * r
    if dens is not None: m = m & (B < dens)
    a[m, :3] = c; a[m, 3] = 255
    return m


def wedge(a, cx, cy, ang, hw, r0, r1, c, dens=None, asp=1.0):
    pts = np.array([(cx + math.cos(ang - hw) * r0, cy + math.sin(ang - hw) * r0 * asp), (cx + math.cos(ang + hw) * r0, cy + math.sin(ang + hw) * r0 * asp),
                    (cx + math.cos(ang) * r1, cy + math.sin(ang) * r1 * asp)], np.float32).round().astype(np.int32)
    m = np.zeros(a.shape[:2], np.uint8); cv2.fillPoly(m, [pts], 1)
    m = m > 0
    if dens is not None: m &= bayer(*a.shape[:2]) < dens
    a[m, :3] = c; a[m, 3] = 255


# ------------------------------------------------------------------ 1. zalążek: kropla krwi rośnie, pierścienie zbiegają się
SEED_W = 240


def drop_mask(W, cx, cy, h):
    """Kropla o wysokości h lp, środek w (cx, cy)."""
    R = h * 0.36; ccy = cy + h / 2.0 - R; s = 4
    im = np.zeros((W * s, W * s), np.uint8)
    cv2.circle(im, (int(cx * s), int(ccy * s)), int(R * s), 255, -1)
    cv2.fillPoly(im, [np.array([(cx, cy - h / 2.0), (cx - R * 0.94, ccy - R * 0.34), (cx + R * 0.94, ccy - R * 0.34)], np.float32).__mul__(s).astype(np.int32)], 255)
    return im.reshape(W, s, W, s).mean((1, 3)) > 127, R, ccy


def seed():
    W = SEED_W; c = W // 2; fr = []; rs = np.random.RandomState(11); B = bayer(W, W)
    motes = [(rs.randint(0, 20), rs.randint(6, 11), rs.uniform(0, 6.283), rs.uniform(50, 116), rs.rand()) for k in range(190)]
    Y, X = np.mgrid[0:W, 0:W]; D = np.sqrt((X - c) ** 2 + (Y - c) ** 2)
    for f in range(N_SEED):
        a = new(W, W)
        if f >= 24:                                   # cisza: sam biały punkt w czerni
            m = (D < 112) & (B < np.clip(1.25 - D / 112.0, 0, 1) * 0.85); a[m, :3] = INK; a[m, 3] = 255
            plus(a, c, c, 2, WHITE); box(a, c - 1, c - 1, 3, 3, (255, 255, 255))
            fr.append(a); continue
        t = f / 23.0; h = lerp(8, 32, t ** 2.2)
        jx = jy = 0
        if f >= 12: jx = (1, 0, -1, 0)[f % 4]
        if f >= 18: jy = (0, 1, 0, -1)[f % 4]
        # mrok ściągający oko do środka
        rd = lerp(60, 112, ease_out(t))
        m = (D < rd) & (B < np.clip(1.2 - D / rd, 0, 1) * lerp(0.45, 0.85, t)); a[m, :3] = INK; a[m, 3] = 255
        # łuna z ditheringu
        ra = h * 0.9 + 6 + 2 * math.sin(f * 1.3)
        m = (D < ra) & (B < np.clip(1.1 - D / ra, 0, 1)); a[m, :3] = RED[4]; a[m, 3] = 255
        m = (D < ra * 0.62) & (B < 0.5); a[m, :3] = RED[3]; a[m, 3] = 255
        # pierścienie zbiegające się do kropli (coraz szybciej)
        for i, s0 in enumerate((0, 7, 14)):
            k = f - s0
            if 0 <= k < 10:
                r = lerp(114, h * 0.5 + 2, (k / 9.0) ** 1.8)
                ring(a, c, c, r, 1.0, 3 if k < 6 else 2, [BONE, RED[2], RED[4]] if i == 2 else [RED[1], RED[3], RED[5]], dens=0.55 + 0.05 * k, seed=i * 9 + k // 2, nseg=70)
        # drobiny krwi ściągane do środka
        for (b, life, ang, r0, kind) in motes:
            age = f - b
            if not (0 <= age <= life): continue
            u = age / float(life); u0 = max(0.0, u - 0.22)
            def P(q): rr = r0 * (1 - q ** 1.7) + 2; aa = ang + 0.7 * q; return c + math.cos(aa) * rr, c + math.sin(aa) * rr
            x0, y0 = P(u0); x1, y1 = P(u)
            rp = GOLD if kind < 0.12 else BONEC if kind < 0.22 else RED
            line(a, x0, y0, x1, y1, rp[4 if u < 0.5 else 3]); px(a, x1, y1, rp[1 if u > 0.6 else 2])
            if kind > 0.8 and u < 0.9: box(a, x1 - 1, y1 - 1, 2, 2, rp[2])
        # kropla
        m, R, ccy = drop_mask(W, c + jx, c + jy, h)
        out = cv2.dilate(m.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
        a[out, :3] = INK; a[out, 3] = 255
        a[m, :3] = RED[3]
        sh = m & ~np.roll(np.roll(m, -max(1, int(R * 0.3)), 0), -max(1, int(R * 0.3)), 1); a[sh, :3] = RED[5]
        Dc = np.sqrt((X - (c + jx - R * 0.32)) ** 2 + (Y - (ccy - R * 0.3)) ** 2)
        a[m & (Dc < R * 0.5), :3] = RED[2]; a[m & (Dc < R * 0.22), :3] = RED[0]
        if t > 0.5:                                   # rozżarzanie się rdzenia
            q = (t - 0.5) / 0.5; Dk = np.sqrt((X - c - jx) ** 2 + (Y - ccy) ** 2)
            a[m & (Dk < R * 0.85 * q) & (B < 0.5 + q), :3] = GOLD[2]
            a[m & (Dk < R * 0.6 * q), :3] = GOLD[1]; a[m & (Dk < R * 0.35 * q), :3] = (255, 255, 255)
        if f in (9, 16, 23):                          # pierścień dociera: kropla błyska
            a[out & ~m, :3] = BONE
        if f == 23:
            a[m, :3] = (255, 255, 255); star(a, c, c, 26, BONE, (255, 255, 255))
        if f == 22: star(a, c, c, 12, GOLD[1])
        fr.append(a)
    return fr


# ------------------------------------------------------------------ 2. klatki uderzeniowe (cały ekran 640×360 lp)
def impact(lang):
    W, H = 640, 360; cx, cy = STAGE; rs = np.random.RandomState(5)
    f1 = new(W, H); f1[..., :3] = BONE; f1[..., 3] = 255
    for k in range(22):                               # czarne ciernie z krawędzi kadru
        ang = k * 2 * math.pi / 22 + rs.uniform(-0.1, 0.1)
        wedge(f1, cx, cy, ang, rs.uniform(0.02, 0.06), 620, rs.uniform(215, 300), INK, asp=0.62)
    blit(f1, F.style(F.layout(lang, S=2.6, tilt=9), W, H, cx + 40, cy + 8, mode='ink'), 0, 0)
    f2 = new(W, H); f2[..., :3] = INK; f2[..., 3] = 255
    for k in range(24):                               # 24 poszarpane linie pędu
        ang = k * 2 * math.pi / 24 + rs.uniform(-0.09, 0.09); r0 = rs.uniform(205, 250); hw = rs.uniform(0.012, 0.035)
        wedge(f2, cx, cy, ang, hw, 640, r0, BONE, asp=0.6)
        for j in range(2):                            # wyrwy
            rg = rs.uniform(r0 + 30, 420); g0 = rs.uniform(6, 18)
            wedge(f2, cx, cy, ang + rs.uniform(-0.01, 0.01), hw * 1.6, rg + g0, rg, INK, asp=0.6)
    blit(f2, F.style(F.layout(lang, S=1.6, tilt=8), W, H, cx, cy + 4, mode='bone'), 0, 0)
    return [f1, f2]


# ------------------------------------------------------------------ 3. wbicie napisu (środek pola gry), 26 klatek
def _jitter(nlet, seed, k0, k1):
    rs = np.random.RandomState(seed); J = {}
    for b in range(k0, k1, 3):
        ids = rs.choice(nlet, 2, replace=False); offs = [(int(rs.choice([-1, 1])), 0) if rs.rand() < 0.5 else (0, int(rs.choice([-1, 1]))) for _ in ids]
        for k in (b, b + 1):
            if k < k1: J[k] = {int(i): o for i, o in zip(ids, offs)}
    return J


def slam(lang):
    W, H = SW, SH; cx, cy = SC; fr = []
    nlet = len(F.layout(lang)); J = _jitter(nlet, 3 if lang == 'pl' else 4, 6, 21)
    hw = F.bounds(F.layout(lang)); rx, ry = (hw[2] - hw[0]) / 2.0, (hw[3] - hw[1]) / 2.0
    sp = Sparks(g=0.36, drag=0.955, seed=3); rs = sp.rs
    for k in range(230):                              # rozbryzg krwi i iskry zza napisu
        an = rs.uniform(0, 6.283); v = rs.uniform(5, 17)
        x = cx + math.cos(an) * rx * 0.8; y = cy + math.sin(an) * ry * 0.7
        red = rs.rand() < 0.6
        sp.add(x, y, v * math.cos(an), v * math.sin(an) * 0.75 - 1.5, rs.randint(0, 3), rs.randint(8, 17), RED if red else GOLD,
               rs.choice([1, 2, 3, 3]) if red else rs.choice([1, 1, 2]), g=0.5 if red else 0.3, trail=3)
    top = Sparks(g=0.22, drag=0.93, seed=6)
    top.burst(cx, cy + ry, 40, 1, sp=(1.5, 5), ang=(190, 350), life=(5, 10), spread=int(rx * 0.8), red=0.4, jit=1)
    for k in range(N_SLAM):
        a = new(W, H)
        if k < 5:                                     # gwiazda światła zza napisu
            ln = [215, 200, 170, 120, 70][k]; col = [(255, 255, 255), BONE, GOLD[1], GOLD[2], RED[3]][k]
            for n in range(16):
                an = n * math.pi / 8 + 0.2; l2 = ln * (1.0 if n % 2 == 0 else 0.72)
                wedge(a, cx, cy, an, [0.10, 0.085, 0.06, 0.04, 0.025][k], rx * 0.5, rx * 0.5 + l2, col if n % 2 == 0 else [BONE, GOLD[1], GOLD[2], RED[3], RED[4]][k],
                      dens=None if k < 2 else (0.8, 0.6, 0.4)[k - 2], asp=0.62)
        if k < 11:
            ring(a, cx, cy + 6, lerp(70, 236, ease_out(k / 10.0)), 0.44, max(2, 11 - k), [(255, 255, 255), BONE, GOLD[1], GOLD[3], RED[3], RED[4]] if k < 3 else [BONE, GOLD[2], RED[3], RED[4]],
                 dens=1.0 - k * 0.075, seed=k // 2, nseg=120)
        if 2 <= k < 13:
            ring(a, cx, cy + 6, lerp(50, 190, ease_out((k - 2) / 10.0)), 0.44, max(1, 6 - k // 2), [RED[2], RED[3], RED[5]], dens=0.8 - k * 0.05, seed=20 + k // 2, nseg=90)
        sp.step_draw(a, k)
        i = min(k, 5)
        L = F.layout(lang, S=SLAM_S[i], tilt=SLAM_TILT[i], jit=J.get(k))
        halo = [9, 9, 8, 7, 6, 5][i] if k < 6 else max(4, 5 - (k - 6) // 4)
        img = F.style(L, W, H, cx, cy, flow=math.floor((k - N_SLAM) / 4.0), halo=halo, mode='hot' if k == 0 else 'n',
                      hot=range(nlet) if k in (1, 2) else ())
        blit(a, img, 0, 0)
        if k < 3:
            for (sx_, sy_, r) in ((-rx, -ry * 0.5, 16), (rx, -ry * 0.9, 20), (rx * 0.6, ry, 12), (-rx * 0.5, ry * 0.9, 12)):
                star(a, cx + sx_, cy + sy_, max(3, r - 6 * k), BONE, (255, 255, 255))
        top.step_draw(a, k)
        fr.append(a)
    return fr


# ------------------------------------------------------------------ 4. pętla napisu: 54 klatki @15 (pasy płyną, połysk co 1,2 s, oddech)
def loop_frame(lang, f, W=LW, H=LH, c=LC):
    nlet = len(F.layout(lang))
    bob = {i: (-1 if math.sin(2 * math.pi * (f / 27.0 - i * 0.07)) > 0.45 else 0) for i in range(nlet)}
    ph = f % 18
    shine = lerp(-190, 190, (ph - 2) / 5.0) if 2 <= ph <= 7 else None
    halo = 3.5 + 1.5 * math.sin(2 * math.pi * f / 18.0)
    return F.style(F.layout(lang, bob=bob), W, H, c[0], c[1], flow=f // 2, shine=shine, halo=halo)


def loop(lang):
    rs = np.random.RandomState(8); b = F.bounds(F.layout(lang)); fr = []
    tw = [(LC[0] + rs.randint(b[0], b[2]), LC[1] + (b[1] + rs.randint(8, 20) if rs.rand() < 0.5 else b[3] - rs.randint(4, 16)), rs.randint(0, N_LOOP), rs.randint(2, 4)) for k in range(9)]
    for f in range(N_LOOP):
        a = loop_frame(lang, f)
        for (x, y, b0, r) in tw:
            age = (f - b0) % N_LOOP
            if age < 5:
                rr = [1, r, r, r - 1, 1][age]; plus(a, x, y, rr, GOLD[1], (255, 255, 255))
        fr.append(a)
    return fr


def static(lang):
    return F.style(F.layout(lang), LW, LH, LC[0], LC[1], flow=0, halo=4)


# ------------------------------------------------------------------ 5. uderzenie napisu przy doliczeniu (nakładka nad pętlą)
def bump(lang):
    W, H = BW_, BH_; cx, cy = BC; fr = []; nlet = len(F.layout(lang))
    b = F.bounds(F.layout(lang)); rx, ry = (b[2] - b[0]) / 2.0, (b[3] - b[1]) / 2.0
    sp = Sparks(g=0.3, drag=0.94, seed=12); rs = sp.rs
    for k in range(70):
        an = rs.uniform(0, 6.283); v = rs.uniform(2, 7)
        sp.add(cx + math.cos(an) * rx, cy + math.sin(an) * ry, v * math.cos(an), v * math.sin(an) - 0.8, rs.randint(0, 2), rs.randint(3, 5), RED if rs.rand() < 0.4 else GOLD, 1, trail=2)
    for k in range(N_BUMP):
        a = new(W, H)
        if k == 0: blit(a, F.style(F.layout(lang, S=1.06), W, H, cx, cy, mode='hot', halo=8), 0, 0)
        elif k == 1: blit(a, F.style(F.layout(lang, S=1.06), W, H, cx, cy, hot=range(nlet), halo=7), 0, 0)
        elif k == 2: blit(a, F.style(F.layout(lang, S=1.03), W, H, cx, cy, halo=6), 0, 0)
        sp.step_draw(a, k)
        fr.append(a)
    return fr


# ------------------------------------------------------------------ 6. wirujące promienie za napisem (pętla 32 klatki)
RW, RH, RC = 360, 200, (180, 100)


def rays_logo():
    W, H = RW, RH; cx, cy = RC; fr = []
    Y, X = np.mgrid[0:H, 0:W].astype(np.float32)
    dx, dy = X - cx, (Y - cy) / 0.6; r = np.sqrt(dx * dx + dy * dy); ang = np.arctan2(dy, dx); B = bayer(H, W)
    per = 2 * math.pi / 3
    # (początek, koniec, długość, kolor zewn., kolor wewn., gęstość)
    WD = [(0.00, 0.15, 178, GOLD[3], GOLD[2], 1.0), (0.06, 0.085, 186, GOLD[1], HOT, 1.3), (0.24, 0.34, 150, RED[4], RED[3], 0.9), (0.45, 0.60, 164, GOLD[3], GOLD[2], 0.95),
          (0.515, 0.535, 172, GOLD[1], HOT, 1.3), (0.72, 0.79, 188, RED[4], RED[3], 1.0), (0.88, 0.93, 132, RED[5], RED[4], 0.8)]
    BK = [(0.10, 0.30, 150), (0.55, 0.80, 170)]       # ciemne kliny kręcące się w przeciwną stronę
    for f in range(N_RAYS):
        a = new(W, H); rot = per * f / N_RAYS
        u2 = ((ang + rot) % per) / per
        for (u0, u1, L) in BK:
            m = (u2 >= u0) & (u2 < u1) & (B < np.clip(1.1 - r / L, 0, 1) * 0.55); a[m, :3] = F.BORDO; a[m, 3] = 255
        u = ((ang - rot) % per) / per
        for (u0, u1, L, c0, c1, dn) in WD:
            L2 = L + 5 * math.sin(2 * math.pi * f / N_RAYS * 2 + u0 * 20)
            dens = np.clip(1.22 - r / L2, 0, 1) ** 1.25 * dn
            m = (u >= u0) & (u < u1) & (B < dens); a[m, :3] = c0; a[m, 3] = 255
            m = (u >= u0) & (u < u1) & (r < L2 * 0.5) & (B < dens * 0.8); a[m, :3] = c1
        fr.append(a)
    return fr


# ------------------------------------------------------------------ 7. podpis „N LINIE NARAZ" (liczba osobno)
SUB = {'pl': 'LINIE NARAZ', 'en': 'LINES AT ONCE'}
SUB_W, SUB_H = 132, 21
_FONT = REPO + '/assets/fonts/BTSilkscreenPL.ttf'


def _txt(t, size):
    f = ImageFont.truetype(_FONT, size); im = Image.new('L', (len(t) * size + 20, size * 3), 0); d = ImageDraw.Draw(im); d.fontmode = '1'
    d.text((4, size), t, font=f, fill=255); m = np.asarray(im) > 127
    ys, xs = np.where(m); return m[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def _ink_text(a, m, x, y, col, rim=INK):
    h, w = m.shape; o = cv2.dilate(np.pad(m, 1).astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    sub = a[y - 1:y + h + 1, x - 1:x + w + 1]; sub[o, :3] = rim; sub[o, 3] = 255
    sub = a[y:y + h, x:x + w]; sub[m, :3] = col; sub[m, 3] = 255
    lo = m & ~np.roll(m, -1, 0); lo[-1] = m[-1]; sub[lo, :3] = (np.array(col) * 0.78).astype(np.uint8)


def subtitle(lang):
    """Zwraca (2 klatki: sylwetka w kości, wersja właściwa; pozycja cyfry (lewy-górny róg klatki cyfr))."""
    W, H = SUB_W, SUB_H; t = _txt(SUB[lang], 8); tw = t.shape[1]
    dw = 12; total = dw + 4 + tw; x0 = (W - total) // 2; yb = 4; hh = 13
    a = new(W, H)
    xa, xb = x0 - 9, x0 + total + 9
    pts = np.array([(xa - 7, yb + hh // 2), (xa, yb), (xb, yb), (xb + 7, yb + hh // 2), (xb, yb + hh), (xa, yb + hh)], np.int32)
    m = np.zeros((H, W), np.uint8); cv2.fillPoly(m, [pts], 1); m = m > 0
    o = cv2.dilate(m.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0; o2 = cv2.dilate(o.astype(np.uint8), F.K4) > 0
    a[o2, :3] = INK; a[o2, 3] = 255; a[o, :3] = F.BLOOD; a[m, :3] = hexc('#2e0f13')
    a[yb + 1, xa:xb, :3] = hexc('#5e1418')
    for sx_ in (xa - 3, xb + 3): plus(a, sx_, yb + hh // 2, 1, GOLD[2], GOLD[1])
    _ink_text(a, t, x0 + dw + 4, yb + 3, BONE)
    s = new(W, H); s[o2, :3] = BONE; s[o2, 3] = 255
    return [s, a], (x0 - 1, yb - 2)


def sub_digits():
    fr = []
    for d in '2345':
        m = _txt(d, 16); a = new(14, 18); _ink_text(a, m, 1 + (12 - m.shape[1]) // 2, 2, GOLD[1], INK)
        o = cv2.dilate((a[..., 3] > 0).astype(np.uint8), F.K4) > 0; rim = o & (a[..., 3] == 0); a[rim, :3] = F.BLOOD; a[rim, 3] = 255
        fr.append(a)
    return fr


# ------------------------------------------------------------------ 8. tabliczka kwoty (z v1, bez napisu)
PL_Y0, PL_Y1 = 44, 94                    # wiersze płótna 400×132 z v1, w których żyje tabliczka z ornamentami


def plate():
    b = OB.Banner('BIG SHOT!')
    st = new(OB.BW, OB.BH); b.draw_orn(st); b.draw_plate(st)
    pin = []
    for k in range(7):
        a = new(OB.BW, OB.BH)
        if k >= 1: b.draw_orn(a, lerp(0, 80, ease_out(k / 6.0)) if k < 6 else 999, mode='w' if k == 1 else 'n')
        b.draw_plate(a, [0.25, 0.7, 1.22, 1.1, 1.0, 1.0, 1.0][k], 'w' if k < 2 else 'n')
        pin.append(a)
    lp_ = []
    for f in range(60):
        a = new(OB.BW, OB.BH)
        b.draw_orn(a, glint=(f - 30) * 4.2 if 30 <= f < 52 else None); b.draw_plate(a)
        b.plate_runner(a, f / 60.0); b.plate_runner(a, f / 60.0 + 0.5)
        lp_.append(a)
    al = np.maximum.reduce([x[..., 3] for x in pin + lp_ + [st]]); ys = np.where(al.any(1))[0]
    assert ys.min() >= PL_Y0 and ys.max() < PL_Y1, (ys.min(), ys.max())
    cut = lambda x: x[PL_Y0:PL_Y1].copy()
    return cut(st), [cut(x) for x in pin], [cut(x) for x in lp_]


# ------------------------------------------------------------------ 9. topnienie napisu w krew
def melt(lang):
    W, H = MW, MH; rs = np.random.RandomState(21 if lang == 'pl' else 22); fr = []
    base = np.zeros((H, W, 4), np.uint8); base[:LH] = F.style(F.layout(lang), LW, LH, LC[0], LC[1], flow=0, halo=0)
    lum = base[..., :3].astype(np.float32) @ np.array([.3, .5, .2], np.float32)
    ramp = np.array([hexc('#2e0f13'), RED[5], RED[5], RED[4], RED[3], RED[3], RED[2], RED[1]], np.uint8)
    blood = base.copy(); blood[..., :3] = ramp[np.clip((lum / 256.0 * 8).astype(int), 0, 7)]
    B = bayer(H, W)
    def noise(n, sig):                                # gładki szum 0..1 po kolumnach (strużki szerokie na kilka lp)
        v = cv2.GaussianBlur(np.repeat(rs.uniform(0, 1, W // n + 2), n)[:W].reshape(1, -1).astype(np.float32), (0, 0), sig).ravel()
        return (v - v.min()) / (v.max() - v.min())
    delay = 1 + noise(6, 3.0) * 5.0; speed = 0.4 + noise(4, 2.0) * 0.7
    drops = Sparks(g=0.55, drag=0.99, seed=31)
    op = base[..., 3] > 0; cols = np.where(op.any(0))[0]
    for k in range(60):
        x = int(rs.choice(cols)); yb = np.where(op[:, x])[0].max()
        drops.add(x, yb, rs.uniform(-0.4, 0.4), rs.uniform(0.5, 2.5), rs.randint(2, 11), rs.randint(6, 12), RED[1:], rs.choice([1, 2, 2]), trail=3)
    for k in range(N_MELT):
        img = np.where((B < (k + 1) / 3.0)[..., None], blood, base)
        if k == 0:                                    # błysk: krawędź w kości
            e = (img[..., :3] == np.array(F.BONE)).all(-1); img = img.copy(); img[e, :3] = (255, 255, 255)
        a = new(W, H)
        for x in cols:
            col = img[:, x]; ys = np.where(col[:, 3] > 0)[0]
            if not len(ys): continue
            u = max(0.0, k - delay[x])
            off = int(u * u * speed[x] * 0.9); cut = int(max(0.0, u - 1.5) ** 2 * 1.3 * speed[x] + (0 if u < 6 else (u - 6) * 9))
            top = ys.min() + cut
            if top > ys.max(): continue
            seg = col[top:ys.max() + 1]
            y0 = top + off; y1 = min(H, y0 + len(seg))
            if y1 > y0: a[y0:y1, x] = seg[:y1 - y0]
            if off > 2 and y1 < H - 1:                # zaokrąglony koniec strużki
                a[y1 - 1, x, :3] = RED[1] if (x // 3) % 2 else RED[2]
        # zgrubienia, z których startują strugi
        for j, (bx, by) in enumerate(MELT_SRC):
            kk = k - j
            if 1 <= kk <= MELT_LAUNCH + 1:
                r = [0, 3, 5, 6, 7, 8, 5][kk]
                disc(a, bx, by, r + 1.2, INK); disc(a, bx, by, r, RED[3]); disc(a, bx + r * 0.25, by + r * 0.25, r * 0.6, RED[4])
                disc(a, bx - r * 0.3, by - r * 0.3, r * 0.3, RED[0])
                if kk == MELT_LAUNCH: star(a, bx, by, 11, RED[1], BONE)
        drops.step_draw(a, k)
        fr.append(a)
    return fr


# ------------------------------------------------------------------ 10. struga krwi: głowa (pętla) + rozbryzg przy czaszce
def stream_head():
    fr = []
    for f in range(4):
        a = new(17, 17); c = 8; r = [5.2, 5.8, 5.2, 4.7][f]; ox = [0, 0.5, 0, -0.5][f]
        disc(a, c + ox, c, r + 1.2, INK); disc(a, c + ox, c, r, RED[3]); disc(a, c + ox + 1.2, c + 1.2, r * 0.62, RED[4])
        disc(a, c + ox - 1.6, c - 1.6, r * 0.36, RED[1]); px(a, c + ox - 2, c - 2, BONE)
        if f % 2: px(a, c + r + 1, c - 2, RED[2]); px(a, c - r - 1, c + 3, RED[3])
        fr.append(a)
    return fr


def stream_splash():
    W = 56; c = 28; fr = []; sp = Sparks(g=0.3, drag=0.93, seed=17)
    sp.burst(c, c, 46, 0, sp=(1.5, 6.5), ang=(0, 360), life=(4, 9), ramp=RED, size=1, trail=2)
    sp.burst(c, c, 14, 0, sp=(2, 5), ang=(0, 360), life=(5, 9), ramp=RED[1:], size=2, trail=2)
    sp.burst(c, c, 10, 0, sp=(2, 6), ang=(0, 360), life=(3, 6), ramp=GOLD, size=1, trail=1)
    for f in range(10):
        a = new(W, W)
        if f == 0: star(a, c, c, 13, BONE, (255, 255, 255))
        if f == 1: star(a, c, c, 8, RED[1], BONE)
        if f < 6: ring(a, c, c, 4 + f * 4, 1.0, max(1, 3 - f // 2), [BONE, RED[2], RED[4]] if f < 2 else [RED[2], RED[4]], dens=1 - f * 0.14, seed=f, nseg=30)
        sp.step_draw(a, f); fr.append(a)
    return fr
