"""ZŁOTA CZASZKA (jackpot): symbol z ruchomą szczęką i koroną 3D + największa animacja wygranej.
Fazy: zapowiedź (złoty pył zbiega się, czaszka drży) -> uderzenie (błysk, czaszka rośnie, oczy płoną, korona
wzlatuje i wiruje, promienie) -> ryk i kłapanie szczęką: fontanna monet i klejnotów -> osiadanie (korona spada).
Wariant big (3x jackpot w linii): większa czaszka, promienie do krawędzi płótna, słup światła, deszcz monet z góry,
orbita klejnotów, pierścienie przy każdym kłapnięciu."""
import os, sys, math
import numpy as np
from kit import Sym
import px as P
from px import BLOOD, BONE, FIRE, GOLDB, DEEP, VOID, WHITE, CX, CY

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', '..'))
sys.path.insert(0, os.path.join(REPO, 'art', 'anim_v3', 'reels_src'))
import common as _C  # noqa: E402
KC = _C.load_kit('crown')                       # bryła korony 3D z zatwierdzonego zestawu (tylko raster)

ID = 'jackpot'
SC, OYS = 0.82, 8.0                            # skala i przesunięcie czaszki w układzie symbolu 40x46
MX, MY = 6, 14                                  # margines płótna sprite'a (jedn. bazowe)
CROWN_S = 0.48
TEETH = [P.hexc('c08e2a'), P.hexc('e8bc48'), P.hexc('fbe88c'), P.hexc('fff4c0')]
GS = P.ramp('#4a3210', '#8a5e1c', '#c08e2a', '#e8bc48', '#fbe88c')       # złoto czaszki (jaśniejsze niż rama panelu)
GOLD6 = [GS[0], GS[1], GS[2], GS[3], GS[4], P.hexc('fff4c0')]
RUBY = [BLOOD[2], BLOOD[3], BLOOD[4], P.hexc('f6c9c0')]
SPARKS = [(3, 19), (37, 30), (35, 7), (4, 40)]
F_HIT = 9
F_DOWN = 46
HIT_FRAME = F_HIT
JAW = {9: 2, 10: 4, 11: 6, 12: 6, 13: 5, 14: 6, 15: 5, 16: 6, 17: 5, 18: 6, 19: 3,
       22: 4, 23: 6, 24: 6, 25: 2, 27: 4, 28: 6, 29: 6, 30: 2, 32: 4, 33: 6, 34: 6, 35: 2,
       37: 4, 38: 6, 39: 6, 40: 2, 42: 3, 44: 3, 47: 2}
CLACKS = [20, 26, 31, 36, 41, 43, 45]           # klatki zamknięcia szczęki (klik pod dźwięk)
OPENS = [22, 27, 32, 37]


def kmax(big):
    return 1.8 if big else 1.45


def _recolor(rgb, a, tone):
    out = rgb.copy()
    if tone >= 3:
        return out
    for src, dst in list(zip(KC.GOLD, GOLD6)) + list(zip(KC.GEM, RUBY)):
        m = (rgb[..., 0] == src[0]) & (rgb[..., 1] == src[1]) & (rgb[..., 2] == src[2]) & a
        out[m] = dst
    return out


def draw(k=1.0, jaw=0.0, eye=0, tone=0, theta=0.0, lift=0.0, roll=0.0, glow=0, sparks=(1, 1, 1, 1), shadow=True, crown_tone=0):
    """Sprite RGBA; punkt (26k, 37k) = środek symbolu."""
    cw, ch = int(math.ceil(52 * k)) + 2, int(math.ceil(68 * k)) + 2
    s = Sym(cw, ch, seed=7)
    q = SC * k
    X = lambda x: (20 + (x - 20) * SC + MX) * k
    Y = lambda y: (OYS + y * SC + MY) * k
    E = lambda cx, cy, rx, ry=None: s.ellipse(X(cx), Y(cy), rx * q, (rx if ry is None else ry) * q)
    Pl = lambda pts: s.poly([(X(x), Y(y)) for x, y in pts])
    R = lambda x0, y0, x1, y1: Pl([(x0, y0), (x1, y0), (x1, y1), (x0, y1)])
    d = float(jaw)
    # żuchwa
    jm = Pl([(11.6, 31), (28.4, 31), (27.2, 42.3 + d), (23.6, 44.2 + d), (16.4, 44.2 + d), (12.8, 42.3 + d)])
    s.part(jm, GS, R=6 * q, bulge=0.8, noise=0.08, bias=-0.10)
    if d > 0.3:                                                     # wnętrze paszczy
        s.fill(R(13.0, 35.5, 27.0, 37.0 + d), DEEP)
        if glow:
            s.fill(R(14.0, 36.2, 26.0, 36.9 + d), (BLOOD[1], BLOOD[3], FIRE[1])[glow - 1])
            if glow >= 2 and d > 3:
                s.fill(E(20, 36.6 + d * 0.55, 4.6, max(0.8, d * 0.34)), (FIRE[1], FIRE[3])[glow - 2])
    lt = R(13.6, 36.6 + d, 26.4, 39.6 + d)
    s.part(lt, TEETH, R=2 * q, bias=0.05)
    for x in (16.2, 19.4, 22.6):
        s.fill(R(x, 36.6 + d, x + 1.25, 39.8 + d), DEEP)
    # czaszka
    cr = E(20, 17, 14.5, 13) | E(20, 25, 12.6, 6.5) | Pl([(11.8, 27), (28.2, 27), (27.2, 34.2), (12.8, 34.2)])
    s.part(cr, GS, R=11 * q, bulge=0.8, noise=0.12, nscale=5, bias=0.08)
    s.shift(R(0, 30.8, 40, 46) & cr, -1)
    s.shift((Pl([(5, 24), (11, 27.5), (12.5, 33), (9, 33)]) | Pl([(35, 24), (29, 27.5), (27.5, 33), (31, 33)])) & cr, -1)
    ut = R(13.6, 33.4, 26.4, 36.6)
    s.part(ut, TEETH, R=2 * q, bias=0.12)
    for x in (14.9, 18.1, 20.7, 23.9):
        s.fill(R(x, 33.6, x + 1.25, 36.8), DEEP)
    for sg in (-1, 1):
        cx = 20 + sg * 6.6
        e = E(cx, 21.0, 5.2, 5.3) & ~Pl([(cx - sg * 9, 10), (cx + sg * 7, 10), (cx + sg * 7, 18.6), (cx - sg * 9, 15.4)])
        s.fill(e, DEEP)
        ex = cx + sg * 0.3
        if eye == 0:
            s.part(E(ex, 21.9, 2.6), BLOOD[1:], R=2.2 * q, bias=0.25)
            s.fill(E(ex - 0.9, 21.0, 0.7), BLOOD[4])
        elif eye == 1:
            s.fill(E(ex, 21.8, 3.2) & e, BLOOD[3]); s.fill(E(ex, 21.8, 1.7), FIRE[1])
        elif eye == 2:
            s.fill(E(ex, 21.6, 3.8) & e, FIRE[1]); s.fill(E(ex, 21.8, 2.1), FIRE[3])
        else:
            s.fill(E(ex, 21.4, 4.5) & e, FIRE[1]); s.fill(E(ex, 21.6, 3.0) & e, FIRE[3]); s.fill(E(ex, 21.9, 1.5), WHITE)
    s.fill(Pl([(20, 25.4), (22.8, 30.6), (17.2, 30.6)]), DEEP)
    rgb, a = s.rgb.copy(), s.a.copy()
    rgb = P.grade_rgb(rgb)
    # korona (bryła 3D, obrót wokół osi pionowej)
    sc = CROWN_S * k
    yb = (OYS + 4 * SC + 4.6 - lift + MY) * k
    lev, mat = KC._raster(theta, sc, roll, cw, ch, (20 + MX) * k, yb - 15.6 * sc)
    crgb, ca = KC._down(lev, mat, cw, ch, crown_tone)
    crgb = _recolor(crgb, ca, crown_tone)
    if lift < 1.5:                                                  # szew korona/czaszka
        seam = ca.copy(); seam[1:] |= ca[:-1]; seam &= ~ca & a
        rgb[seam] = GS[0]
    rgb[ca] = P.grade_rgb(crgb)[ca]; a = a | ca
    if tone:
        t = (0.4, 0.75, 1.0)[min(tone, 3) - 1]
        rgb = (rgb.astype(np.float32) * (1 - t) + np.array(WHITE, np.float32) * t).astype(np.uint8)
    res = P.outline(rgb, a, shadow=shadow)
    for (x, y), sz in zip(SPARKS, sparks):                           # iskierki wokół symbolu
        if sz <= 0:
            continue
        xi, yi = int(round((x + MX) * k)), int(round((y + MY) * k))
        pts = [(0, 0, 1)] + [(dx, dy, 0) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
        if sz >= 2:
            pts = [(0, 0, 1), (1, 0, 1), (-1, 0, 1), (0, 1, 1), (0, -1, 1), (2, 0, 0), (-2, 0, 0), (0, 2, 0), (0, -2, 0)]
        for dx, dy, c in pts:
            if 0 <= yi + dy < ch and 0 <= xi + dx < cw:
                res[yi + dy, xi + dx] = (P.hexc('fff4c0') if c else GOLDB[3]) + (255,)
    return res


def base():
    return draw()


# ------------------------------------------------------------------ poza w czasie
def pose(f, big):
    K = kmax(big)
    d = dict(k=1.0, jaw=0, eye=0, tone=0, theta=0.0, lift=0.0, roll=0.0, glow=0, sparks=(1, 1, 1, 1), crown_tone=0)
    dx = dy = 0
    if f < F_HIT:
        if f >= 2:
            d['sparks'] = (0, 0, 0, 0)
        if f >= 3:
            dx = (1, -1)[f % 2]
            d['lift'] = (0, 1.2, 0, 1.6)[f % 4]
        if f >= 5:
            d['eye'] = 1 if f % 2 else 2
        if f >= 6:
            d['k'] = (0.96, 0.92, 0.9)[f - 6]; dx = 0; dy = (1, 2, 2)[f - 6]
        return d, dx, dy
    if f >= 57:
        return d, 0, 0
    d['sparks'] = (0, 0, 0, 0)
    spin = 72.0 * (10 if big else 6)
    q = P.clamp((f - F_HIT) / float(F_DOWN + 3 - F_HIT))
    d['theta'] = spin * (1 - (1 - q) ** 2.2) if q < 1 else 0.0
    if f < F_HIT + 6:                                    # uderzenie: wyskok
        u = (f - F_HIT + 1) / 6.0
        d['k'] = 1.0 + (K - 1.0) * P.ease_back(u, 2.4)
        d['lift'] = 10.0 * P.ease_back(u, 2.0)
        d['tone'] = (3, 2, 1, 0, 0, 0)[f - F_HIT]; d['crown_tone'] = (3, 3, 2, 1, 0, 0)[f - F_HIT]
        d['eye'] = 3
    elif f < F_DOWN:                                     # pokaz
        t = f - F_HIT
        d['k'] = K + 0.04 * math.sin(t * 0.9) + (0.06 if JAW.get(f, 0) >= 6 else 0.0)
        d['lift'] = 10.0 + 2.0 * math.sin(t * 0.55)
        d['roll'] = 5.0 * math.sin(t * 0.42)
        d['eye'] = 3
    else:                                                # osiadanie
        u = (f - F_DOWN) / 8.0
        d['k'] = K + (1.0 - K) * P.smooth(u)
        d['lift'] = 10.0 * (1 - P.smooth(u * 1.05))
        d['eye'] = 3 if f < 48 else (2 if f < 51 else (1 if f < 54 else 0))
        if f == 54:
            d['k'] = 0.94; dy = 2
        if f == 55:
            d['k'] = 1.03; d['lift'] = 1.5; dy = -1
        if f == 56:
            d['k'] = 1.0; d['lift'] = 0.0
            d['sparks'] = (2, 2, 2, 2)
    d['jaw'] = JAW.get(f, 0)
    if d['jaw']:
        d['glow'] = 3 if d['jaw'] >= 5 else 2
        dy -= int(round(d['jaw'] / 3.0))
    d['k'] = round(d['k'] * 25) / 25.0
    return d, dx, dy


def sprite_xy(k, dx, dy):
    return int(round(CX - (20 + MX) * k)) + dx, int(round(CY - (23 + MY) * k)) + dy


def base_to_canvas(x, y, k, dx, dy):
    """Punkt w układzie symbolu 40x46 -> płótno logiczne."""
    x0, y0 = sprite_xy(k, dx, dy)
    return x0 + (x + MX) * k, y0 + (y + MY) * k


# ------------------------------------------------------------------ cząstki
G = 330.0


def _particles(big):
    rs = np.random.RandomState(404 + (11 if big else 0))
    K = kmax(big)
    coins = []
    for f in range(F_HIT, F_DOWN + 2):
        j = JAW.get(f, 0)
        if j < 4:
            continue
        n = (9 if big else 5) if f < 20 else (11 if big else 7)
        for _ in range(n):
            a = rs.uniform(-1.25, 1.25) + rs.choice([-1, 1]) * 0.25          # kąt od pionu w dół
            sp = rs.uniform(60, 190) * (1.25 if big else 1.0)
            kind = rs.choice(['c', 'c', 'c', 's', 's', 'g', 'd'])
            coins.append(dict(f0=f + rs.uniform(0, 1), ox=rs.uniform(-4, 4) * K, vx=math.sin(a) * sp, vy=math.cos(a) * sp * 0.55 - rs.uniform(60, 150),
                              kind=kind, ph=rs.randint(0, 6), spin=rs.uniform(10, 22), life=min(rs.uniform(0.7, 1.15), (53.0 - f) / 30.0)))
    rain = []
    if big:
        for _ in range(70):
            rain.append(dict(f0=rs.uniform(F_HIT + 4, F_DOWN - 6), x=rs.uniform(6, P.LW - 6), vy=rs.uniform(120, 200), vx=rs.uniform(-12, 12),
                             kind=rs.choice(['c', 's', 's', 'g', 'd']), ph=rs.randint(0, 6), spin=rs.uniform(10, 20)))
    stars = []
    for _ in range(64 if big else 34):
        a = rs.uniform(0, 2 * math.pi); r = rs.uniform(26, 108 if big else 66)
        stars.append(dict(f0=rs.randint(F_HIT + 1, F_DOWN + 4), x=CX + math.cos(a) * r, y=CY + math.sin(a) * r * 0.95, big=rs.rand() < 0.4))
    dust = []
    for _ in range(40 if big else 28):
        a = rs.uniform(0, 2 * math.pi)
        dust.append(dict(a=a, r=rs.uniform(46, 84 if big else 66), f0=rs.randint(0, 4), tw=rs.uniform(-0.9, 0.9)))
    burst = []
    for _ in range(46 if big else 28):
        a = rs.uniform(0, 2 * math.pi); sp = rs.uniform(90, 250) * (1.2 if big else 1.0)
        burst.append(dict(vx=math.cos(a) * sp, vy=math.sin(a) * sp, life=rs.uniform(0.25, 0.5), c=rs.randint(0, 3)))
    return dict(coins=coins, rain=rain, stars=stars, dust=dust, burst=burst)


_PART = {}


def _coin_sprite(kind, ph):
    if kind == 'c':
        return P.COINS[ph % 6]
    if kind == 's':
        return P.COINS_S[ph % 4]
    if kind == 'g':
        return P.GEMS[ph % 3]
    return P.DIAMS[ph % 2]


def _flame(L, x, y, h, w, f, seed):
    """Pikselowy płomień nad oczodołem (podstawa w (x, y), wysokość h, półszerokość w)."""
    cols = (WHITE, FIRE[3], FIRE[2], FIRE[1], FIRE[0], BLOOD[3])
    lean = math.sin(f * 0.8 + seed) * 0.35 + (0.25 if seed else -0.25)
    for dxi in range(-w, w + 1):
        e = 1.0 - (abs(dxi) / (w + 0.6)) ** 1.6
        hh = h * e * (0.55 + 0.45 * P.hash01(seed, dxi, f // 2)) + (2 if (dxi + f) % 3 == 0 else 0)
        n = int(hh)
        for j in range(n):
            u = j / max(1.0, h)
            ci = int(u * 5.2 + (abs(dxi) / (w + 0.6)) * 2.2)
            L.dots([x + dxi + int(round(lean * j * 0.35))], [y - j], cols[min(5, ci)])
    for j in range(3):                                   # oderwane języki ognia
        if P.hash01(seed, j, f // 2, 9) < 0.6:
            yy = y - h - 1 - int(P.hash01(seed, j, f, 3) * h * 0.5); xx = x + int((P.hash01(seed, j, f, 5) - 0.5) * w * 2 + lean * h * 0.4)
            L.dots([xx], [yy], FIRE[1] if j else FIRE[2])


def _rays(g, n, rot, r_in, r_out, jag=0.72, frac=0.5, cx=CX, cy=CY, taper=0.0):
    """Maski klinów promieni: (wszystkie, co drugi klin) na płótnie logicznym."""
    dx = g.XX + 0.5 - cx; dy = g.YY + 0.5 - cy
    r = np.sqrt(dx * dx + dy * dy)
    ang = (np.arctan2(dy, dx) + rot) % (2 * math.pi)
    seg = ang / (2 * math.pi / n)
    idx = np.floor(seg).astype(int)
    ro = np.where(idx % 2 == 0, r_out, r_out * jag)
    inw = np.abs(seg - idx - 0.5) < 0.5 * frac * (1.0 - taper * np.clip(r / np.maximum(ro, 1e-3), 0, 1) ** 1.5)
    m = inw & (r >= r_in) & (r < ro)
    return m, m & (idx % 2 == 0), r


def frame(f, big=False):
    if big not in _PART:
        _PART[big] = _particles(big)
    pt = _PART[big]
    K = kmax(big)
    B, Rr, O, Cn = P.Layer(), P.Layer(P.HALF), P.Layer(), P.Layer(P.HALF)
    g = Rr.g
    d, dx, dy = pose(f, big)
    k = d['k']
    show = P.clamp((f - F_HIT) / 6.0) * (1.0 - P.clamp((f - F_DOWN - 1) / 7.0))        # siła efektów 0..1
    # ---------------- body: płytka
    if f < F_HIT:
        B.mask(P.WIN, DEEP, 0.42 * P.smooth(f / 6.0))
        if f >= 5:
            B.mask(P.WIN_EDGE, GOLDB[3] if f % 2 else GOLDB[4])
    elif f < F_HIT + 3:
        col, a = ((WHITE, 0.96), (GOLDB[4], 0.9), (GOLDB[3], 0.8))[f - F_HIT]
        B.mask(P.WIN, col, a)
    elif f <= 56:
        fade = 1.0 if f <= F_DOWN else max(0.0, 1.0 - (f - F_DOWN) / 10.0)
        B.mask(P.WIN, GOLDB[1], 0.95 * fade)
        m, m2, r = _rays(P.LP, 12, f * 0.055, 0, 80, jag=1.0, frac=0.46)
        B.mask(m & P.WIN, GOLDB[2], 0.95 * fade)
        B.mask(m & P.WIN & (r < 19 + 2 * math.sin(f * 0.7)), GOLDB[3], 0.95 * fade)
        if fade >= 1.0 or f % 2:
            B.mask(P.WIN_EDGE, WHITE if f % 4 < 2 else GOLDB[4], fade)
    in_body = (k == 1.0 and d['lift'] < 2.5 and (f < F_HIT or f >= 56))
    spr = draw(shadow=in_body, **d)
    sx, sy = sprite_xy(k, dx, dy)
    if in_body:
        B.blit(spr, sx, sy)
    # ---------------- over: pod czaszką
    ccx, ccy = base_to_canvas(20, 23, k, dx, dy)
    if f < F_HIT:                                        # złoty pył zbiega się do czaszki
        for p in pt['dust']:
            u = (f - p['f0']) / float(F_HIT - 1 - p['f0'])
            if u <= 0 or u >= 1:
                continue
            for j, c in ((0, WHITE), (1, GOLDB[4]), (2, GOLDB[3]), (3, GOLDB[1])):
                uu = max(0.0, u - j * 0.05)
                rr = p['r'] * (1 - uu ** 1.6) + 6; aa = p['a'] + p['tw'] * uu * 3
                Cn.dots([CX + math.cos(aa) * rr], [CY + math.sin(aa) * rr], c)
    if show > 0:
        rmax = (114 if big else 80)
        R = rmax * (P.ease_back(P.clamp((f - F_HIT) / 7.0), 1.6) if f <= F_DOWN else show)
        if big:                                          # słup światła z góry
            w = 15 + 3 * math.sin(f * 0.8) if f <= F_DOWN else 15 * show
            if f - F_HIT < 3:
                w = (5, 10, 20)[f - F_HIT]
            col_m = (np.abs(g.XX + 0.5 - CX) < w) & (g.YY < CY)
            Rr.mask(col_m & g.CHECK, GOLDB[3], 0.8)
            Rr.mask((np.abs(g.XX + 0.5 - CX) < w * 0.55) & (g.YY < CY), GOLDB[4], 0.55)
            Rr.mask((np.abs(g.XX + 0.5 - CX) < w * 0.2) & (g.YY < CY) & g.CHECK, WHITE, 0.9)
            for sg in (-1, 1):                           # krawędzie słupa
                Rr.mask((np.abs(g.XX + 0.5 - CX - sg * w) < 0.6) & (g.YY < CY), GOLDB[4], 0.9)
        m, m2, r = _rays(g, 12, f * 0.055, 0, R, jag=0.7, frac=0.66, taper=0.78)
        out_ = ~g.WIN
        dith = (f > F_DOWN + 2)
        ro = np.where(m2, R, R * 0.7)
        mm = m & out_ & (g.CHECK | (not dith))
        mm &= ~((r > ro * 0.8) & ~g.CHECK)                # końcówki w rastrze
        Rr.mask(mm & m2, GOLDB[3], 0.72)
        Rr.mask(mm & ~m2, GOLDB[2], 0.66)
        Rr.mask(mm & (r < R * 0.5), GOLDB[4], 0.5)
        seg_c = _rays(g, 12, f * 0.055, 0, R, jag=0.7, frac=0.66 * 0.36, taper=0.78)[0]      # jasny grzbiet promienia
        Rr.mask(seg_c & mm & (r < ro * 0.75), P.hexc('fff4c0'), 0.8)
        if big:                                          # drugi wieniec: cienkie promienie w przeciwną stronę
            m3, _, r3 = _rays(g, 24, -f * 0.08, 30, R * 0.86, jag=0.8, frac=0.26, taper=0.7)
            Rr.mask(m3 & out_, P.hexc('fff4c0'), 0.7)
        # poświata wokół czaszki (2 poziomy, raster)
        rg = 24 * k
        dd = np.sqrt((g.XX + 0.5 - ccx) ** 2 + ((g.YY + 0.5 - ccy) * 0.92) ** 2)
        Rr.mask((dd < rg * 1.25) & g.CHECK, GOLDB[4], 0.8)
        Rr.mask((dd < rg), GOLDB[4], 0.7)
        Rr.mask((dd < rg * 0.8) & g.CHECK, P.hexc('fff4c0'), 0.8)
    # pierścienie
    for delay, col, rm, w0 in ((0, WHITE, 60, 5), (2, GOLDB[4], 84, 4), (5, GOLDB[3], 110, 3)):
        if not big and delay == 5:
            continue
        t = f - F_HIT - delay
        if 0 <= t < 10:
            u = t / 9.0
            Rr.ring(CX, CY, 10 + rm * (1.0 if big else 0.8) * P.ease_out(u, 2.6), max(1.0, w0 * (1 - u)), col, 1.0, dither=t >= 6)
    for F in OPENS:
        t = f - F - 1
        if 0 <= t < 7:
            u = t / 6.0
            Rr.ring(ccx, ccy + 8 * k, 12 + (78 if big else 50) * P.ease_out(u, 2.2), 2 if t < 3 else 1, GOLDB[4] if t < 3 else GOLDB[3], 1.0, dither=t >= 4)
    # orbita klejnotów (big): tył
    orb = []
    if big and F_HIT + 3 <= f <= F_DOWN + 4:
        ra = 50 * min(1.0, (f - F_HIT - 2) / 6.0) * (1.0 if f <= F_DOWN else max(0.0, 1 - (f - F_DOWN) / 5.0))
        for j in range(8):
            a = f * 0.21 + j * math.pi / 4
            orb.append((math.sin(a), ccx + math.cos(a) * ra * 1.25, ccy - 4 + math.sin(a) * ra * 0.30, j))
        for z, x, y, j in orb:
            if z < 0:
                gs = P.DIAMS[(f // 3 + j) % 2] if j % 2 else P.COINS_S[(f + j) % 4]
                Rr.blit(gs, x - gs.shape[1] // 2, y - gs.shape[0] // 2)
    # czaszka
    if not in_body:
        O.blit(spr, sx, sy)
    # płomienie w oczach
    if d['eye'] >= 2 and not in_body:
        hh = (9 if d['eye'] == 3 else 4) * k * (1.25 if JAW.get(f, 0) >= 5 else 1.0)
        for sg in (-1, 1):
            ex, ey = base_to_canvas(20 + sg * 6.9 * SC, OYS + 19.0 * SC, k, dx, dy)
            _flame(O, int(round(ex)), int(round(ey)), hh, max(2, int(round(2.6 * k))), f, 0 if sg < 0 else 1)
    for z, x, y, j in orb:
        if z >= 0:
            gs = P.GEMS[(f // 3 + j) % 3] if j % 2 else P.COINS[(f + j) % 6]
            Cn.blit(gs, x - gs.shape[1] // 2, y - gs.shape[0] // 2)
    # odpryski złota przy uderzeniu
    for p in pt['burst']:
        t = (f - F_HIT) / 30.0
        if t <= 0 or t > p['life']:
            continue
        x = CX + p['vx'] * t; y = CY + p['vy'] * t + 60 * t * t
        tp = max(0.0, t - 1.5 / 30.0)
        Cn.line(CX + p['vx'] * tp, CY + p['vy'] * tp + 60 * tp * tp, x, y, (GOLDB[3], GOLDB[4], WHITE)[p['c']])
        Cn.dots([x], [y], WHITE)
    # monety i klejnoty z paszczy
    for p in pt['coins']:
        t = (f - p['f0']) / 30.0
        if t <= 0 or t > p['life'] + 0.1:
            continue
        pd, pdx, pdy = pose(int(p['f0']), big)
        mx, my = base_to_canvas(20, OYS + (37.0 + pd['jaw'] * 0.5) * SC, pd['k'], pdx, pdy)
        x = mx + p['ox'] + p['vx'] * t; y = my + p['vy'] * t + 0.5 * G * t * t
        if t > p['life']:
            Cn.star(x, y, 2 if t - p['life'] < 0.05 else 1, WHITE, GOLDB[4]); continue
        spr_c = _coin_sprite(p['kind'], p['ph'] + int(t * p['spin']))
        Cn.blit(spr_c, x - spr_c.shape[1] // 2, y - spr_c.shape[0] // 2)
    for n, p in enumerate(pt['rain']):                   # deszcz z góry (big)
        t = (f - p['f0']) / 30.0
        if t <= 0:
            continue
        y = -6 + p['vy'] * t + 0.5 * 140 * t * t; x = p['x'] + p['vx'] * t
        death = 50 + n % 6
        if y > P.LH + 6 or f > death + 1:
            continue
        if f >= death:                                   # gaśnie iskrą
            Cn.star(x, y, 2 if f == death else 1, WHITE, GOLDB[4]); continue
        spr_c = _coin_sprite(p['kind'], p['ph'] + int(t * p['spin']))
        Cn.blit(spr_c, x - spr_c.shape[1] // 2, y - spr_c.shape[0] // 2)
    # iskry
    for p in pt['stars']:
        t = f - p['f0']
        if 0 <= t < 5:
            sz = ((1, 2, 3, 2, 1) if p['big'] else (1, 2, 2, 1, 1))[t]
            Cn.star(p['x'], p['y'], sz, WHITE, GOLDB[4])
    if not in_body and f >= F_HIT + 2:                   # błyski na koronie
        for j in range(3):
            if (f + j * 3) % 7 < 3:
                a = math.radians(d['theta'] + (j - 1) * 72)
                if math.cos(a) > -0.1:
                    gx, gy = base_to_canvas(20 + 15.5 * CROWN_S * math.sin(a), OYS + 4 * SC + 4.6 - d['lift'] - 27.5 * CROWN_S, k, dx, dy)
                    O.star(gx, gy, (1, 3, 2)[(f + j * 3) % 7], WHITE, GOLDB[4])
    if f in (55, 56):                                    # korona siada: iskra
        gx, gy = base_to_canvas(20, OYS + 4 * SC + 3.0, 1.0, 0, 0)
        for sg in (-1, 1):
            O.star(gx + sg * 11, gy + 1, 3 if f == 55 else 1, WHITE, GOLDB[4])
    return [('', B), ('_rays', Rr), ('_over', O), ('_coins', Cn)]


# ------------------------------------------------------------------ spoczynek
IDLE_FPS, IDLE_N = 10, 30


def idle(i):
    sp = [1, 1, 1, 1]
    for j in range(4):
        t = i - (2 + j * 6)
        if 0 <= t < 4:
            sp[j] = (2, 2, 0, 0)[t]
    eye = 1 if i in (25, 26, 27) else 0
    return draw(sparks=tuple(sp), eye=eye)
