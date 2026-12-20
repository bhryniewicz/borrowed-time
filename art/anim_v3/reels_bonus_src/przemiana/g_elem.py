"""Elementy maszyny bonusowej animowane jako ŁATKI na gotowej ramie bonusowej (rozdzielczość gry):
korona (iglice, zwornik, girlandy łańcuchów, medalion z kielichem), krata (żar złota, krew z belki), tabliczka,
łańcuchy pionowe; do tego pętla spoczynku medalionu. Łatka = piksele różne od ramy końcowej (reszta przezroczysta)."""
from g_common import *
import panels
from panels import G, Sym, KSym, place, ramp, GOLD, GOLDB, BLOOD, STEEL, gradmap, hexc as _hx
from PIL import Image

HOTR = ramp('#7a1410', '#e2571e', '#f59a2a', '#fbd35a', '#fff4c0')
DISC = ramp('#14060a', '#240810', '#3a0c16', '#52101c')
CUPDARK = ramp('#0a0406', '#10050a', '#1a060c', '#280810', '#3a0c16')
RUBYDARK = [BLOOD[0], BLOOD[0], BLOOD[1], BLOOD[2], BLOOD[3]]
RUBYHOT = [BLOOD[2], BLOOD[4], (0xf0, 0x8a, 0x70), (0xfb, 0xd3, 0x5a), (0xff, 0xf4, 0xc0)]
COOL = 0.62            # czas stygnięcia złota (s)

REGIONS = {            # wycinki gry (x0, y0, x1, y1) względem lewego górnego rogu panelu
    'korona': (52, 0, 468, 192),
    'krata': (98, 218, 416, 580),
    'tabliczka': (154, 606, 362, 678),
    'lancuch_p': (416, 222, 456, 390),
    'lancuch_l': (70, 426, 98, 662),
    'medalion': (192, 54, 326, 190),
}


def hot(rp, h):
    """Rampa podgrzana: h = 0 (zimna) .. 1 (biały żar), skwantowana co 0.25."""
    h = round(clamp(h) * 4) / 4.0
    if h <= 0: return rp
    n = len(rp); out = []
    for i, c in enumerate(rp):
        j = i * (len(HOTR) - 1) / max(1, n - 1); j0 = int(j); j1 = min(j0 + 1, len(HOTR) - 1); f = j - j0
        hc = [HOTR[j0][k] * (1 - f) + HOTR[j1][k] * f for k in range(3)]
        out.append(tuple(int(c[k] * (1 - h) + hc[k] * h) for k in range(3)))
    return out


# ------------------------------------------------------------------ podkład: rama bonusowa bez nakładek
def build_base():
    cache = TMP + '/base.npz'
    if os.path.exists(cache):
        d = np.load(cache); return d['bare'], d['gm'], d['gray']
    im = Image.open(panels.SRC).convert('RGBA')
    for x0, y0, x1, y1 in G.CUR_ICONS:           # jak w gen_side_panel_v6.main / bonus_art/split.py
        icon = im.crop((x0, y0, x1, y1)); bg = G.median_color(im, (x0, y1 + 2, x1, y1 + 10))
        im.paste(bg, (x0, y0, x1, y1))
        mask = Image.new('L', icon.size)
        mask.putdata([255 if sum(abs(a - b) for a, b in zip(p[:3], bg[:3])) > 24 else 0 for p in icon.getdata()])
        im.paste(icon, (x0, y0 - G.CUR_LIFT), mask)
    frame0, _, _ = G._cut_lever(im)
    gray = np.asarray(frame0.convert('RGB'))
    a = panels.grade(gray, 'B', knob=False)
    gm = panels.grade.last_gm.copy()
    a = panels.glow_B(a)
    np.savez_compressed(cache, bare=a.astype(np.float32), gm=gm, gray=gray)
    return a.astype(np.float32), gm, gray


BARE, GM, GRAY = build_base()
_HOTFULL = gradmap(GRAY.astype(np.float32), [16, 26, 36, 50, 70, 110], [hexc(c) for c in ('#5a0e08', '#b8201f', '#e2571e', '#f59a2a', '#fbd35a', '#fff4c0')]).astype(np.float32)
_LY, _LX = np.mgrid[0:(H + 2) // 3, 0:(W + 2) // 3]
_JIT = hash2(_LX, _LY, 5).astype(np.float32) * 0.16
_TR = trail_time((_LY * 3 * K) / 3.0)        # czas odsłonięcia wiersza (lp -> c)


def heat_field(t):
    """Żar złota 0..1 na siatce lp (skwantowany do 6 poziomów), rozciągnięty do src."""
    age = t - _TR - _JIT
    h = np.clip(1 - age / COOL, 0, 1) ** 1.4
    h = np.where(age < 0, 1.0, h)
    h = np.floor(h * 6 + 0.5) / 6.0
    return np.repeat(np.repeat(h, 3, 0), 3, 1)[:H, :W].astype(np.float32)


def base_rgb(heat_t=None):
    a = BARE
    if heat_t is not None:
        h = heat_field(heat_t)[..., None] * GM[..., None]
        a = a * (1 - h) + _HOTFULL * h
    return np.clip(a + 0.5, 0, 255).astype(np.uint8)


def new_cv(): return Image.new('RGBA', (W + 3, H + 3), (0, 0, 0, 0))


# ------------------------------------------------------------------ części nakładki (parametryczne kopie overlay_B)
def chain_links2(s, pts, rp, step=5.0, r=2.7, vis=None, heat=None):
    """Jak base.chain_links, ale rysuje tylko ogniwa vis(i, n) == True; heat(i, n) -> 0..1 (rampa gorąca)."""
    seg = []
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        d = math.hypot(x1 - x0, y1 - y0); n = max(1, int(d / 0.5))
        for i in range(n): seg.append((x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n))
    seg.append(pts[-1])
    acc = 0.0; last = seg[0]
    pos = [seg[0]]
    for p in seg[1:]:
        acc += math.hypot(p[0] - last[0], p[1] - last[1]); last = p
        if acc >= step: pos.append(p); acc = 0.0
    n = len(pos); groups = {}
    for i, (x, y) in enumerate(pos):
        if vis is not None and not vis(i, n): continue
        j = min(i + 1, n - 1); i0 = max(i - 1, 0)
        ang = math.atan2(pos[j][1] - pos[i0][1], pos[j][0] - pos[i0][0])
        dx, dy = math.cos(ang), math.sin(ang)
        hq = round(clamp(heat(i, n)) * 4) / 4.0 if heat is not None else 0.0
        if i % 2 == 0:
            m = s.chain([(x - dx * r * 0.55, y - dy * r * 0.55, r * 0.8), (x + dx * r * 0.55, y + dy * r * 0.55, r * 0.8)]) & ~s.chain([(x - dx * r * 0.45, y - dy * r * 0.45, r * 0.3), (x + dx * r * 0.45, y + dy * r * 0.45, r * 0.3)])
            key = ('ring', hq)
        else:
            m = s.chain([(x - dx * r * 0.9, y - dy * r * 0.9, 0.75), (x + dx * r * 0.9, y + dy * r * 0.9, 0.75)])
            key = ('bar', hq)
        groups[key] = m if key not in groups else groups[key] | m
    for (kind, hq), m in sorted(groups.items(), key=lambda kv: (kv[0][0], kv[0][1])):
        if kind == 'bar': s.part(m, hot(rp, hq), R=1.0, bias=0.15)
    for (kind, hq), m in sorted(groups.items(), key=lambda kv: (kv[0][0], kv[0][1])):
        if kind == 'ring': s.part(m, hot(rp, hq), R=1.2, bulge=1.0, bias=0.05)


def drip(s, x, y0, ln, r=1.6, rp=BLOOD):
    m = s.chain([(x, y0, r * 0.7), (x, y0 + ln - r, r * 0.75), (x, y0 + ln, r)])
    s.part(m, rp, R=r, bulge=1.0, bias=0.1)
    s.px([(int(x - 0.6), int(y0 + ln - 0.5))], rp[4])


FINAL_ST = dict(heat=0.0, rays=[9.0] * 12, fill=1.0, surf=0.0, ruby=1, drips=[1.0] * 4, stream=None, drop=None,
                gar_p=1.0, gar_sag=1.0, gar_t=99.0, vch=[(1.0, 0.0), (1.0, 0.0)], beam=[1.0] * 14, splash=0)
CUP_DRIPS = ((13.5, 13), (17, 7), (35.5, 18), (31, 5))
BEAM_XS = [6, 15, 27, 34, 52, 61, 78, 96, 103, 121, 133, 150, 158, 171]
BEAM_LN = [9, 20, 6, 13, 26, 8, 12, 5, 17, 9, 30, 7, 14, 10]
_cache = {}


def part_medallion(st):
    key = ('med', round(st['heat'] * 4), tuple(min(int(r * 3), 3) if r >= 0 else -1 for r in st['rays']))
    if key in _cache: return _cache[key]
    cv = new_cv(); h = st['heat']
    s = Sym(72, 72, seed=3)
    g = hot(GOLD, h)
    s.part(s.ellipse(36, 36, 33), g, R=3.0, bulge=1.0, noise=0.05)
    s.part(s.ellipse(36, 36, 29.5), DISC, R=30, bulge=0.25, noise=0.2, nscale=6, seam=g[0])
    for i in range(12):
        an = i * math.pi / 6 + math.pi / 12
        r = st['rays'][i]
        if r < 0: continue
        col = (0xff, 0xf4, 0xc0) if r < 0.34 else ((0xf5, 0x9a, 0x2a) if r < 0.67 else ((0xb0, 0x1d, 0x1d) if r < 1 else _hx('#6e1719')))
        s.line(int(36 + 22 * math.cos(an)), int(36 + 22 * math.sin(an)), int(36 + 28 * math.cos(an)), int(36 + 28 * math.sin(an)), col)
    place(cv, s, 144 - 36, 68 - 36)
    _cache[key] = cv
    return cv


def part_chalice(st):
    key = ('cup', round(st['heat'] * 4), round(st['fill'], 2), round(st['surf'], 2), st['ruby'], tuple(round(d, 2) for d in st['drips']), st['drop'], st['splash'])
    if key in _cache: return _cache[key]
    cv = new_cv(); h = st['heat']
    KC = 1.3
    s = KSym(50, 60, KC, seed=5)
    gb = hot(GOLDB, h)
    cup = (s.ellipse(25, 12, 14, 17) & s.rect(0, 12, 50, 40)) | s.ellipse(25, 11.5, 14.6, 3.6)
    stem = s.rect(22.6, 28, 27.4, 44) | s.ellipse(25, 35, 5, 3)
    foot = s.poly([(13, 50), (37, 50), (29, 43), (21, 43)]) | s.rect(12, 49, 38, 52.5)
    s.part(stem | foot, gb, R=4, bulge=0.9, noise=0.04)
    s.part(cup, gb, R=9, bulge=0.9, noise=0.05)
    f = st['fill']
    if f >= 1:
        s.part(s.ellipse(25, 11.2, 12.2, 2.3), BLOOD, R=4, bulge=0.6, seam=gb[0], bias=0.2 + st['surf'])
    else:
        s.part(s.ellipse(25, 11.2, 12.2, 2.3), CUPDARK, R=4, bulge=0.6, seam=gb[0], bias=0.2)
        if f > 0.05:
            q = f ** 0.6
            s.part(s.ellipse(25, 11.2 + (1 - q) * 0.9, 12.2 * q, 2.3 * q), BLOOD, R=4, bulge=0.6, bias=0.2)
    rr = (RUBYDARK, BLOOD, RUBYHOT)[st['ruby']]
    s.part(s.ellipse(25, 19, 2.6), rr, R=2.6, seam=gb[0], bias=0.1)
    for (x, ln), fr in zip(CUP_DRIPS, st['drips']):
        if ln * fr >= 2.2: drip(s, x, 12.5, ln * fr, 1.5)
    if st['drop'] is not None:                     # kropla odrywająca się od najdłuższego zacieku (pętla spoczynku)
        dy = st['drop']
        s.part(s.chain([(35.5, 30.5 + dy - 1.2, 0.8), (35.5, 30.5 + dy, 1.35)]), BLOOD, R=1.3, bulge=1.0, bias=0.15)
    if st['splash']:
        k = st['splash']
        for dx, dy in ((-2 - k, -k), (2 + k, -k), (-1, -1 - k), (1 + k // 2, -2)):
            s.px([(35.5 + dx / KC, 49 + dy / KC)], BLOOD[3 if k < 2 else 2])
    place(cv, s, 144 - 25 * KC, 68 - 30 * KC)
    _cache[key] = cv
    return cv


def part_stream(st):
    """Strużka krwi lejąca się ze zwornika do kielicha."""
    cv = new_cv()
    if st['stream'] is None: return cv
    y0, y1, ph = st['stream']
    s = Sym(30, 40, seed=31)
    pts = []
    n = max(2, int((y1 - y0) / 2) + 1)
    for i in range(n + 1):
        y = y0 + (y1 - y0) * i / n
        pts.append((15 + 0.7 * math.sin(y * 0.9 + ph * 5.0), y - 20, 1.25 if i < n else 1.7))
    s.part(s.chain(pts), BLOOD, R=1.3, bulge=1.0, bias=0.12)
    if y1 >= 42.5:                                  # rozprysk przy powierzchni
        for i in range(5):
            a = hash2(i, int(ph * 30), 3) * math.pi; r = 2 + 4 * hash2(i, int(ph * 30), 9)
            s.px([(int(15 + r * math.cos(a) * 1.6), int(y1 - 20 - r * math.sin(a) * 0.8))], BLOOD[4 if i % 2 else 3])
    place(cv, s, 144 - 15, 20)
    return cv


def part_garland(st):
    key = ('gar', round(st['gar_p'], 3), round(st['gar_sag'], 3), round(min(st['gar_t'], 9), 2))
    if key in _cache: return _cache[key]
    cv = new_cv()
    if st['gar_p'] > 0:
        s = Sym(290, 130, seed=6)
        p = st['gar_p']; sag = st['gar_sag']; tg = st['gar_t']
        for sg in (-1, 1):
            pts = []
            x0, y0, x1, y1 = 145 + sg * 98, 70, 145 + sg * 14, 20
            for i in range(25):
                t = i / 24
                pts.append((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t + 30 * sag * math.sin(math.pi * t) * (1 - 0.3 * t)))
            # ogniwa „odlewają się” od zwornika (koniec listy) ku kołnierzowi iglicy; świeże są rozżarzone
            vis = lambda i, n, p=p: (n - 1 - i) / max(1, n - 1) <= p
            heat = lambda i, n, tg=tg: 1.0 - (tg - 0.30 * (n - 1 - i) / max(1, n - 1)) / 0.40
            chain_links2(s, pts, GOLD, step=4.6, r=2.7, vis=vis, heat=heat)
        place(cv, s, 0, 0)
    _cache[key] = cv
    return cv


def part_vchains(st):
    key = ('vch', tuple((round(a, 3), round(b, 2)) for a, b in st['vch']))
    if key in _cache: return _cache[key]
    cv = new_cv()
    for (x, y0, y1), (p, sw) in zip(((47, 243, 352), (243, 128, 200)), st['vch']):
        if p <= 0.02: continue
        L = (y1 - y0) * p
        s = Sym(20, 130, seed=x)
        if abs(sw) > 0.05: pts = [(10, 4), (10 + sw * 0.35, 4 + L * 0.5), (10 + sw, 4 + L)]
        else: pts = [(10, 4), (10, 4 + L)]
        chain_links2(s, pts, STEEL[:4] + [STEEL[4]], step=4.6, r=2.7)
        e = L + 8; hx = 10 + sw
        s.part(s.chain([(hx, e, 1.0), (hx, e + 5, 1.0)]) | (s.ellipse(hx - 1.5, e + 8, 4) & ~s.ellipse(hx - 1.5, e + 7, 2.6) & s.rect(0, e + 6, 20, e + 14)), STEEL, R=1.2, bias=0.1)
        place(cv, s, x - 10, y0 - 4)
    _cache[key] = cv
    return cv


def part_beam(st):
    key = ('beam', tuple(round(b, 2) for b in st['beam']))
    if key in _cache: return _cache[key]
    cv = new_cv()
    s = Sym(180, 50, seed=7)
    pool = s.rect(2, 0, 178, 3.2)
    tips = []
    for x, l, e in zip(BEAM_XS, BEAM_LN, st['beam']):
        le = l * e
        if le < 3.0: continue
        pool |= s.chain([(x, 2, 2.2), (x, le * 0.5, 1.4), (x, le - 1.6, 1.3), (x, le, 1.9)])
        tips.append((x, le))
    s.part(pool, BLOOD, R=2.2, bulge=1.0, bias=0.08)
    for x, le in tips: s.px([(int(x - 1), int(le - 1))], BLOOD[4])
    place(cv, s, 145 - 90, 123)
    _cache[key] = cv
    return cv


def part_static():
    if 'static' in _cache: return _cache['static']
    cv = new_cv()
    for x in (93, 196):
        s = Sym(10, 10, seed=x)
        s.part(s.ellipse(5, 5, 3.2), BLOOD, R=3.2, seam=GOLD[0], bias=0.12)
        place(cv, s, x - 5, 358 - 5)
    for cx in (87, 203):
        s = Sym(10, 40, seed=cx + 1)
        panels.drip(s, 5, 2, 16 if cx < 100 else 24, 1.5)
        place(cv, s, cx - 9, 472)
    _cache['static'] = cv
    return cv


def compose(st, heat_t=None):
    """Rama bonusowa w rozdzielczości gry (RGB uint8 1080x519) dla stanu st."""
    im = Image.fromarray(base_rgb(heat_t), 'RGB').convert('RGBA')
    cv = new_cv()
    for p in (part_medallion(st), part_chalice(st), part_stream(st), part_garland(st), part_vchains(st), part_beam(st), part_static()):
        cv.alpha_composite(p)
    im.alpha_composite(cv.crop((0, 0, W, H)))
    return np.asarray(im.resize((GW, GH), Image.LANCZOS).convert('RGB'))


# ------------------------------------------------------------------ stan elementów w czasie wejścia
T_GAR = 1.25; T_GAR_DROP = 1.55
T_STREAM = (1.50, 1.56, 1.78, 1.86)
T_FILL = (1.56, 1.84)
T_VCH = (1.65, 1.55)          # start opadania: lewy (dolny), prawy


def spring(x, f=7.0, d=6.5):
    """Odpowiedź sprężyny 0 -> 1 z przeregulowaniem (x w s)."""
    if x <= 0: return 0.0
    return 1 - math.exp(-d * x) * math.cos(2 * math.pi * f * x * 0.35) * (1 - 0.0)


def el_state(t):
    st = dict(FINAL_ST)
    st['heat'] = clamp(1 - (t - 1.30) / 0.65)
    # promienie medalionu: zapalają się kolejno (zgodnie z ruchem wskazówek) 1.85..2.12, w błysku wszystkie białe
    rays = []
    for i in range(12):
        ti = 1.85 + 0.022 * i
        if t < ti: r = -1.0
        else: r = (t - ti) / 0.20
        if T_FLASH <= t < T_FLASH + 0.2: r = min(r, (t - T_FLASH) / 0.2)
        rays.append(r)
    st['rays'] = rays
    st['fill'] = clamp((t - T_FILL[0]) / (T_FILL[1] - T_FILL[0]))
    a, b, c, d = T_STREAM
    if a <= t < d:
        y1 = 31 + (43.2 - 31) * clamp((t - a) / (b - a)); y0 = 31 + (43.2 - 31) * clamp((t - c) / (d - c))
        st['stream'] = (y0, y1, t) if y1 - y0 > 0.8 else None
    st['drips'] = [clamp((t - 1.80 - 0.05 * i) / 0.22) * (1 + 0.18 * math.sin(math.pi * clamp((t - 1.80 - 0.05 * i) / 0.30))) for i in range(4)]
    st['ruby'] = 0 if t < 2.02 else (2 if t < T_FLASH + 0.14 else 1)
    st['gar_p'] = clamp((t - T_GAR) / (T_GAR_DROP - T_GAR))
    st['gar_t'] = t - T_GAR
    x = t - T_GAR_DROP
    st['gar_sag'] = 0.0 if x <= 0 else 1 - math.exp(-7.0 * x) * math.cos(2 * math.pi * 3.2 * x)
    v = []
    for t0, ln in zip(T_VCH, (0.30, 0.24)):
        x = t - t0
        if x <= 0: v.append((0.0, 0.0)); continue
        if x < ln: v.append((ease_in(x / ln), 0.0)); continue
        y = x - ln
        v.append((1 - 0.07 * abs(math.sin(math.pi * y / 0.13)) * math.exp(-9 * y), 1.6 * math.sin(2 * math.pi * y / 0.22) * math.exp(-7 * y)))
    st['vch'] = v
    bm = []
    for i in range(14):
        x = (t - 1.42 - 0.035 * ((i * 5) % 14)) / 0.34
        bm.append(0.0 if x <= 0 else min(x, 1.0) * (1 + 0.22 * math.sin(math.pi * clamp(x / 1.5))) if x < 1.5 else 1.0)
    st['beam'] = bm
    return st


def idle_state(u):
    """Pętla spoczynku medalionu, u = 0..1."""
    st = dict(FINAL_ST)
    st['surf'] = round(0.14 * math.sin(2 * math.pi * u * 2), 2)
    k = u * 12.0                                    # jedno światło obiega promienie
    st['rays'] = [9.0 if ((k - i) % 12) >= 1.6 else ((k - i) % 12) / 1.6 for i in range(12)]
    st['ruby'] = 2 if 0.50 <= u < 0.58 else 1
    d = list(st['drips'])
    if 0.10 <= u < 0.34: d[2] = 1 + 0.16 * (u - 0.10) / 0.24            # zaciek pęcznieje
    elif 0.34 <= u < 0.40: d[2] = 0.90
    elif 0.40 <= u < 0.55: d[2] = 0.90 + 0.10 * (u - 0.40) / 0.15
    st['drips'] = d
    if 0.34 <= u < 0.52:
        x = (u - 0.34) / 0.18; st['drop'] = round(1.5 + 15.5 * x * x, 1)
    if 0.52 <= u < 0.62: st['splash'] = 1 + int((u - 0.52) / 0.034)
    return st


def patch(frame, final, rect, thr=5):
    x0, y0, x1, y1 = rect
    a = frame[y0:y1, x0:x1]; b = final[y0:y1, x0:x1]
    d = np.abs(a.astype(int) - b.astype(int)).max(-1) > thr
    d = cv2.dilate(d.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    out = np.zeros(a.shape[:2] + (4,), np.uint8)
    out[d, :3] = a[d]; out[d, 3] = 255
    return out


def run():
    final = compose(FINAL_ST)
    Image.fromarray(final).save(TMP + '/final_bonus.png')
    ref = np.asarray(Image.open(ART + '/best/side-panel-frame.png').convert('RGB'))
    print('zgodność z bonus_art/best: śr. różnica %.3f, maks %d' % (np.abs(final.astype(int) - ref).mean(), np.abs(final.astype(int) - ref).max()))
    final = ref                                      # łatki liczymy względem grafiki zatwierdzanej przez autora
    n0 = 36                                          # t = 1.20 s
    frames = {}
    for n in range(n0, N_IN):
        t = n / FPS
        frames[n] = compose(el_state(t), heat_t=t)
        print('element', n, end='\r')
    np.savez_compressed(TMP + '/elem_frames.npz', **{'f%d' % n: f for n, f in frames.items()})
    common = dict(fps=30, space='gra', scale=1, loop=False, parent='BonusClip (przycinany do reveal_y)')
    save_strip('korona', [patch(frames[n], final, REGIONS['korona']) for n in range(n0, N_IN)], pos=REGIONS['korona'][:2], start_frame=n0,
               hit_frame=int(round(T_GAR_DROP * FPS + 2)) - n0, opis='iglice i zwornik stygną z białego żaru do złota, girlandy łańcuchów odlewają się ogniwo po ogniwie i opadają, kielich napełnia się krwią, zacieki, rubin, promienie', **common)
    kr = list(range(42, N_IN, 2))
    save_strip('krata', [patch(frames[n], final, REGIONS['krata']) for n in kr], pos=REGIONS['krata'][:2], start_frame=42,
               **dict(common, fps=15), opis='złota krata bębnów stygnie z żaru (fala z góry na dół), zacieki krwi wyciągają się spod belki')
    tb = list(range(48, N_IN, 2))
    save_strip('tabliczka', [patch(frames[n], final, REGIONS['tabliczka']) for n in tb], pos=REGIONS['tabliczka'][:2], start_frame=48,
               **dict(common, fps=15), opis='ramka tabliczki czasu stygnie z żaru')
    save_strip('lancuch_p', [patch(frames[n], final, REGIONS['lancuch_p']) for n in range(45, 66)], pos=REGIONS['lancuch_p'][:2], start_frame=45,
               hit_frame=int(round((T_VCH[1] + 0.24) * FPS)) - 45, opis='prawy stalowy łańcuch opada z haka i odbija', **common)
    save_strip('lancuch_l', [patch(frames[n], final, REGIONS['lancuch_l']) for n in range(48, 70)], pos=REGIONS['lancuch_l'][:2], start_frame=48,
               hit_frame=int(round((T_VCH[0] + 0.30) * FPS)) - 48, opis='lewy stalowy łańcuch opada z haka i odbija', **common)
    # pętla spoczynku medalionu: 30 klatek @15 = 2.0 s
    idle = []
    for i in range(30):
        f = compose(idle_state(i / 30.0)); idle.append(patch(f, final, REGIONS['medalion'], thr=4)); print('idle', i, end='\r')
    save_strip('idle_medalion', idle, pos=REGIONS['medalion'][:2], fps=15, space='gra', scale=1, loop=True, parent='BonusClip',
               opis='spoczynek: światło obiega 12 promieni medalionu, tafla krwi w kielichu migocze, z zacieku odrywa się kropla, rubin błyska')


if __name__ == '__main__':
    run()
