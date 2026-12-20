"""BLIZNA (scar): nowy symbol (rana ze szwami, jak icon_scar w grze) + animacja wygranej na jedno pole.
Fazy: zapowiedź (rana pulsuje) -> szwy pękają jeden po drugim -> wdech -> rana rozrywa się żarem (hit) ->
wypala się znak-drzewo (Drzewo Blizn), żar, krwawa mgła, zacieki -> rana stygnie i zszywa się z powrotem."""
import math
import numpy as np
from kit import Sym
import px as P
from px import BLOOD, BONE, FIRE, FLESH, DEEP, VOID, WHITE, CX, CY

ID = 'scar'
SW, SH, SOX, SOY = 52, 58, 6, 6                      # płótno sprite'a i przesunięcie układu 40x46
PATH = [(4.5, 42), (9.5, 36), (15.5, 30), (19.5, 23.5), (25, 17), (30, 10.5), (35.5, 4)]
RG = [0.6, 1.9, 2.8, 3.2, 2.8, 1.9, 0.6]             # promień rany
RW = [2.6, 5.0, 6.4, 7.0, 6.4, 5.0, 2.6]             # promień obrzęku skóry
ST_L = [6.6, 8.2, 8.8, 8.2, 6.6]                     # półdługość szwów (punkty 1..5)
SNAPS = [8, 12, 16, 19, 22]                          # klatki pękania szwów (kolejność: od dołu)
F_TEAR = 27                                          # rozerwanie = hit_frame
F_COOL = 47
RESEW = [50, 51, 52, 53, 54]
HIT_FRAME = F_TEAR


def _norm(i):
    x0, y0 = PATH[i - 1]; x1, y1 = PATH[i + 1]
    dx, dy = x1 - x0, y1 - y0; n = math.hypot(dx, dy)
    return -dy / n, dx / n


def W(x, y):
    """Układ symbolu 40x46 -> płótno logiczne."""
    return CX - 20 + x, CY - 23 + y


def draw(open_=0.0, heat=0.0, st=(0, 0, 0, 0, 0), drip=3.0, flick=0, tone=0, shadow=True):
    """Sprite RGBA (SH, SW). st[i]: 0 cały, 1 naprężony, 2 pęknięty (kikuty)."""
    s = Sym(SW, SH, seed=6)
    T = lambda x, y: (x + SOX, y + SOY)
    wf = 1.0 + 1.5 * open_
    welt = s.chain([T(x, y) + (r * (1 + 0.30 * open_),) for (x, y), r in zip(PATH, RW)])
    s.part(welt, FLESH, R=4.2, bulge=0.9, noise=0.10, nscale=4, bias=-0.04)
    lip = s.chain([T(x, y) + (r * wf + 1.0,) for (x, y), r in zip(PATH, RG)])
    s.shift(lip & welt, +1)                                                  # jasna warga rany
    gash = s.chain([T(x, y) + (r * wf,) for (x, y), r in zip(PATH, RG)])
    s.part(gash, BLOOD[:4], R=1.4 * wf, bias=0.08, seam=BLOOD[0])
    if heat > 0:
        fl = 1.0 + 0.10 * (1 if flick % 2 else -1)
        inner = s.chain([T(x, y) + (max(0.3, r * wf * 0.74 * fl),) for (x, y), r in zip(PATH[1:-1], RG[1:-1])])
        s.fill(inner, FIRE[0] if heat < 0.35 else FIRE[1])
        if heat >= 0.35:
            core = s.chain([T(x, y) + (max(0.25, r * wf * 0.46 * (2 - fl)),) for (x, y), r in zip(PATH[1:-1], RG[1:-1])])
            s.fill(core, FIRE[2] if heat < 0.7 else FIRE[3])
        if heat >= 0.7:
            hot = s.chain([T(x, y) + (max(0.2, r * wf * 0.22 * fl),) for (x, y), r in zip(PATH[2:-2], RG[2:-2])])
            s.fill(hot, FIRE[4])
    else:
        mid = s.chain([T(x, y) + (max(0.25, r * wf * 0.3),) for (x, y), r in zip(PATH[1:-1], RG[1:-1])])
        s.fill(mid, BLOOD[0])
    # kropla na dolnym końcu
    if drip > 0:
        x, y = T(6.0, 42.0)
        d = s.chain([(x, y, 1.1), (x, y + drip - 1.0, 1.2), (x, y + drip, 1.6)])
        s.part(d, BLOOD, R=1.5, bias=0.12)
    # szwy
    for j in range(5):
        i = j + 1
        (cx, cy) = T(*PATH[i]); nx, ny = _norm(i)
        L = ST_L[j] + 1.6 * open_
        a = (cx - nx * L, cy - ny * L); b = (cx + nx * L, cy + ny * L)
        if st[j] < 2:
            m = s.chain([a + (1.05,), b + (1.05,)])
            s.part(m, BONE[1:] if st[j] == 0 else BONE[2:] + [WHITE], R=1.1, bias=0.2, seam=VOID)
        else:                                                                # kikuty: krótkie, odgięte
            tx, ty = -ny, nx
            for (hx, hy), sg in ((a, 1), (b, -1)):
                e = (hx + sg * nx * 2.4 + tx * 2.0 * sg, hy + sg * ny * 2.4 + ty * 2.0 * sg)
                m = s.chain([(hx, hy, 1.0), e + (0.7,)])
                s.part(m, BONE[1:4], R=0.8, bias=0.15, seam=VOID)
        for hx, hy in (a, b):                                                # dziurki z krwią
            s.fill(s.ellipse(hx, hy, 1.3), BLOOD[1] if st[j] < 2 else BLOOD[3])
    rgb = s.rgb.copy()
    if tone:
        t = (0.45, 0.8, 1.0)[min(tone, 3) - 1]
        rgb = (rgb.astype(np.float32) * (1 - t) + np.array(WHITE, np.float32) * t).astype(np.uint8)
    res = P.outline(P.grade_rgb(rgb) if not tone else rgb, s.a, shadow=shadow)
    return res


def base():
    return draw()


# ------------------------------------------------------------------ stan w czasie
def state(f):
    """Parametry sprite'a w klatce f."""
    st = [0] * 5
    op, heat, tone, dx, dy, drip = 0.0, 0.0, 0, 0, 0, 3.0
    nsnap = sum(1 for F in SNAPS if f >= F)
    if f < SNAPS[0]:
        q = f / float(SNAPS[0])
        op = 0.10 * (0.5 - 0.5 * math.cos(q * math.pi * 3)) + 0.05 * q
        if f >= 4:
            dx = (1, -1)[f % 2]
            st = [1 if (f + j) % 2 else 0 for j in range(5)]
    elif f < F_TEAR:
        for j in range(5):
            st[j] = 2 if f >= SNAPS[j] else 1
        op = 0.14 + 0.075 * nsnap
        last = max(F for F in SNAPS if f >= F); j = SNAPS.index(last)
        if f == last:                                    # szarpnięcie w bok przy pęknięciu
            nx, ny = _norm(j + 1); dx = int(round(nx * 1.5)); dy = int(round(ny * 1.5)); op += 0.06
        if f >= 24:                                      # wdech: rana puchnie, żar pod skórą
            op = (0.58, 0.66, 0.50)[f - 24]; heat = (0.2, 0.3, 0.5)[f - 24]; dx = (1, -1, 0)[f - 24]
        drip = 3.0 + 0.3 * nsnap
    elif f <= F_COOL:
        st = [2] * 5
        u = (f - F_TEAR) / 4.0
        op = 1.0 * P.ease_back(u, 2.6) if u < 1 else 1.0 + 0.05 * math.sin((f - F_TEAR) * 1.3)
        heat = 1.0 if f < 42 else (0.6 if f < 45 else 0.4)
        tone = 3 if f == F_TEAR else (1 if f == F_TEAR + 1 else 0)
        dy = -1 if f in (F_TEAR, F_TEAR + 1) else 0
        drip = 5.0
    else:
        u = (f - F_COOL) / 7.0
        op = max(0.0, 1.0 - P.smooth(u)) * 0.95
        heat = 0.3 if f < 50 else 0.0
        for j in range(5):
            st[j] = 0 if f >= RESEW[j] else 2
        drip = 5.0 - 2.0 * P.clamp((f - F_COOL) / 9.0)
        if f >= 56:
            op, drip = 0.0, 3.0
    return dict(open_=op, heat=heat, st=tuple(st), drip=drip, tone=tone, flick=f), dx, dy


# ------------------------------------------------------------------ znak-drzewo wypalany w płytce
def _tree(big):
    rs = np.random.RandomState(31 + (9 if big else 0))
    pts = {}

    def walk(x, y, ang, dist, length, depth):
        steps = int(length)
        for i in range(steps):
            ang += rs.uniform(-0.30, 0.30)
            x += math.cos(ang); y += math.sin(ang); dist += 1.0
            k = (int(round(x)), int(round(y)))
            if k not in pts or pts[k] > dist:
                pts[k] = dist
            if depth < 1 and i > 3 and rs.rand() < 0.10:
                walk(x, y, ang + rs.choice([-1, 1]) * rs.uniform(0.5, 1.0), dist, length * rs.uniform(0.35, 0.6), depth + 1)

    for i in (1, 2, 3, 4, 5):
        cx, cy = W(*PATH[i]); nx, ny = _norm(i)
        for sg in (-1, 1):
            a = math.atan2(sg * ny, sg * nx) + rs.uniform(-0.35, 0.35)
            walk(cx + sg * nx * (ST_L[i - 1] + 1), cy + sg * ny * (ST_L[i - 1] + 1), a, 0.0, rs.uniform(12, 24) * (1.2 if big else 1.0), 0)
    for (x, y), a in ((W(*PATH[0]), 2.2), (W(*PATH[-1]), -0.9)):
        walk(x, y, a, 2.0, 12, 1)
    xs = np.array([k[0] for k in pts]); ys = np.array([k[1] for k in pts]); d = np.array([pts[k] for k in pts], np.float32)
    ok = (xs >= 0) & (xs < P.LW) & (ys >= 0) & (ys < P.LH)
    xs, ys, d = xs[ok], ys[ok], d[ok]
    ok = P.WIN[ys, xs]
    return xs[ok], ys[ok], d[ok]


_TREES = {}
HEAT_COLS = np.array([FIRE[4], FIRE[3], FIRE[2], FIRE[1], FIRE[0], BLOOD[2], BLOOD[1]], np.float32)


def _draw_tree(L, f, big):
    if big not in _TREES:
        _TREES[big] = _tree(big)
    xs, ys, d = _TREES[big]
    if f < F_TEAR or f > 57:
        return
    grow = (f - F_TEAR + 1) * 3.4
    age = grow - d
    on = age > 0
    if f > F_COOL:                                           # stygnie i znika od końcówek
        on &= d < (57 - f) * 4.0
    if not on.any():
        return
    xs, ys, age = xs[on], ys[on], age[on]
    cool = max(0, f - 43) * 2.4
    idx = np.clip(((age + cool) / 5.0).astype(int), 0, 6)
    flick = (np.sin(xs * 1.7 + ys * 2.3 + f * 1.9) > 0.55) & (idx >= 3) & (f <= F_COOL)   # migotanie żaru
    idx = np.where(flick, idx - 1, idx)
    # poświata wokół gorących odcinków (1 lp, półprzezroczysta)
    hot = idx <= 3
    if hot.any():
        for ddx, ddy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            gx, gy = xs[hot] + ddx, ys[hot] + ddy
            ok = (gx >= 0) & (gx < P.LW) & (gy >= 0) & (gy < P.LH)
            gx, gy = gx[ok], gy[ok]; ok = P.WIN[gy, gx]
            L.dots(gx[ok], gy[ok], FIRE[0], 0.6)
    L.dots(xs, ys, HEAT_COLS[idx])


# ------------------------------------------------------------------ cząstki (deterministyczne)
def _particles(big):
    rs = np.random.RandomState(77 + (5 if big else 0))
    out = dict(halves=[], spurts=[], burst=[], embers=[], mist=[])
    for j, F in enumerate(SNAPS):
        cx, cy = W(*PATH[j + 1]); nx, ny = _norm(j + 1)
        for sg in (-1, 1):
            out['halves'].append(dict(f0=F, x=cx + sg * nx * 3.5, y=cy + sg * ny * 3.5, vx=sg * nx * rs.uniform(55, 85) + rs.uniform(-10, 10),
                                      vy=sg * ny * rs.uniform(40, 70) - rs.uniform(45, 75), a0=math.atan2(ny, nx), w=sg * rs.uniform(14, 22), life=rs.uniform(0.55, 0.75)))
        for _ in range(12 if big else 8):
            sg = rs.choice([-1, 1]); sp = rs.uniform(25, 95)
            out['spurts'].append(dict(f0=F, x=cx, y=cy, vx=sg * nx * sp + rs.uniform(-18, 18), vy=sg * ny * sp - rs.uniform(10, 45), life=rs.uniform(0.3, 0.55), big=rs.rand() < 0.35))
    wc = W(*PATH[3])
    for _ in range(56 if big else 34):
        a = rs.uniform(0, 2 * math.pi); sp = rs.uniform(45, 175) * (1.2 if big else 1.0)
        i = rs.randint(1, 6); x, y = W(*PATH[i])
        out['burst'].append(dict(f0=F_TEAR, x=x, y=y, vx=math.cos(a) * sp, vy=math.sin(a) * sp * 0.9 - 35, life=rs.uniform(0.45, 0.95), big=rs.rand() < 0.45))
    for n in range(150 if big else 100):
        i = rs.randint(1, 6); x, y = W(*PATH[i])
        f0 = F_TEAR + (rs.randint(0, 3) if n < 34 else rs.randint(1, 19))
        out['embers'].append(dict(f0=f0, x=x + rs.uniform(-3, 3), y=y + rs.uniform(-3, 3), vx=rs.uniform(-26, 26) * (2.4 if n < 34 else 1.0),
                                  vy=-rs.uniform(22, 78) * (1.6 if n < 34 else 1.0), ph=rs.uniform(0, 6.28), amp=rs.uniform(2, 7), life=min(rs.uniform(0.55, 1.3), (57 - f0) / 30.0), big=rs.rand() < 0.4))
    for n in range(40 if big else 28):
        f0 = F_TEAR + rs.randint(0, 15)
        an = rs.uniform(0, 2 * math.pi); rr = rs.uniform(24, 40) * (1.2 if big else 1)
        out['mist'].append(dict(f0=f0, x=wc[0] + math.cos(an) * rr, y=wc[1] + math.sin(an) * rr * 1.1 + 6, vx=math.cos(an) * rs.uniform(2, 9), vy=-rs.uniform(10, 26),
                                r0=rs.uniform(5, 8), r1=rs.uniform(13, 20) * (1.2 if big else 1), life=min(rs.uniform(0.75, 1.05), (57 - f0) / 30.0)))
    out['drips'] = [dict(x=int(W(*PATH[i])[0]) + o, y=int(W(*PATH[i])[1]) + 2, f0=F_TEAR + 1 + d, sp=rs.uniform(26, 40), len=ln)
                    for i, o, d, ln in ((1, 1, 0, 30), (2, -1, 3, 46), (3, 1, 1, 40), (4, 0, 5, 34))]
    out['rays'] = [(rs.uniform(0, 2 * math.pi), rs.uniform(22, 46) * (1.3 if big else 1.0)) for _ in range(14 if big else 10)]
    return out


_PART = {}
G = 250.0          # grawitacja lp/s^2
EMB = np.array([FIRE[4], FIRE[3], FIRE[2], FIRE[1], FIRE[0], BLOOD[2], BLOOD[1]], np.float32)


def _drips(L, f, pt, inside):
    for d in pt['drips']:
        if f < d['f0'] or f > 58:
            continue
        t = (f - d['f0']) / 30.0
        y1 = d['y'] + min(d['len'], d['sp'] * t + 30 * t * t)
        y0 = d['y'] + (0 if f <= F_COOL else (f - F_COOL) * (d['len'] / 9.0))
        if y0 >= y1:
            continue
        ys = np.arange(int(y0), int(y1) + 1); xs = np.full(len(ys), d['x'])
        ok = (ys < P.LH)
        ys, xs = ys[ok], xs[ok]
        sel = P.WIN[ys, xs] if inside else ~P.WIN[ys, xs]
        L.dots(xs[sel], ys[sel], BLOOD[3]); L.dots(xs[sel] + 1, ys[sel], BLOOD[2])
        hy = int(y1)
        if hy < P.LH and (P.WIN[hy, d['x']] == inside):
            L.box(d['x'] - 1, hy - 1, 3, 3, BLOOD[3]); L.dots([d['x'] - 1], [hy - 1], BLOOD[4])


def frame(f, big=False):
    """-> (body Layer, over Layer)."""
    if big not in _PART:
        _PART[big] = _particles(big)
    pt = _PART[big]
    B, O = P.Layer(), P.Layer(P.HALF)
    g = O.g
    kw, dx, dy = state(f)
    # ---------- body: płytka
    a_dark = 0.0
    if f < SNAPS[0]:
        a_dark = 0.32 * P.smooth(f / 7.0)
    elif f < F_TEAR:
        a_dark = 0.32 + (0.2 if f >= 24 else 0.0)
    if a_dark:
        B.mask(P.WIN, DEEP, a_dark)
    for F in SNAPS:                                      # krwawy błysk płytki przy każdym szwie
        if 0 <= f - F < 3:
            B.mask(P.WIN, BLOOD[2], (0.42, 0.24, 0.10)[f - F])
    if F_TEAR <= f <= 57:
        k = f - F_TEAR
        if k < 4:
            col, a = ((WHITE, 0.95), (FIRE[3], 0.82), (FIRE[1], 0.62), (FIRE[0], 0.5))[k]
        else:
            fade = 1.0 if f <= F_COOL else max(0.0, 1 - (f - F_COOL) / 10.0)
            col, a = BLOOD[0], (0.74 + 0.08 * math.sin(f * 1.1)) * fade
        B.mask(P.WIN, col, a)
        if k >= 4 and f <= F_COOL + 4:                   # winieta żaru przy krawędzi okna
            B.mask(P.WIN_EDGE, FIRE[1] if f % 4 < 2 else FIRE[0], 0.85 if f <= F_COOL else 0.4)
    _draw_tree(B, f, big)
    if F_TEAR <= f <= F_COOL + 3:                        # żar na ramce okna
        kk = f - F_TEAR
        colr = WHITE if kk == 0 else (FIRE[3] if kk < 3 else (FIRE[1] if (f // 2) % 2 else BLOOD[3]))
        B.mask(P.WIN_RIM, colr, 1.0 if f <= F_COOL else 0.5)
    _drips(B, f, pt, True)
    _drips(B, f, pt, False)
    spr = draw(**kw)
    B.blit(spr, CX - SW // 2 + dx, CY - SH // 2 + dy)
    # ---------- over
    wc = W(*PATH[3])
    # mgła krwi (posteryzowana, 2 poziomy + raster szachownicy)
    fld = np.zeros((g.h, g.w), np.float32)
    for m in pt['mist']:
        t = (f - m['f0']) / 30.0
        if t < 0 or t > m['life']:
            continue
        u = t / m['life']
        r = m['r0'] + (m['r1'] - m['r0']) * P.ease_out(u, 2)
        x = m['x'] + m['vx'] * t; y = m['y'] + m['vy'] * t
        amp = math.sin(min(1.0, u * 4) * math.pi / 2) * (1 - P.smooth((u - 0.45) / 0.55))
        fld += amp * np.exp(-((g.XX - x) ** 2 + (g.YY - y) ** 2) / (r * r))
    if fld.max() > 0.25:
        O.mask((fld > 0.28) & g.CHECK & ~g.WIN, BLOOD[0], 0.55)
        O.mask((fld > 0.55) & ~g.WIN, BLOOD[0], 0.6)
        O.mask((fld > 0.95) & ~g.WIN, BLOOD[1], 0.55)
        O.mask((fld > 1.45) & g.CHECK & ~g.WIN, BLOOD[2], 0.6)
    # fale uderzeniowe rozerwania
    for delay, col0, col1, rmax in ((0, FIRE[3], FIRE[1], 72 if big else 58), (3, BLOOD[4], BLOOD[3], 96 if big else 76)):
        k = f - F_TEAR - delay
        if 0 <= k < 11:
            u = k / 10.0
            O.ring(wc[0], wc[1], 7 + rmax * P.ease_out(u, 2.4), 4 - 3 * u, col0 if k < 4 else col1, 1.0, dither=k >= 7)
    if big and 6 <= f - F_TEAR < 16:
        u = (f - F_TEAR - 6) / 10.0
        O.ring(wc[0], wc[1], 10 + 104 * P.ease_out(u, 2.2), 2, BLOOD[2], 1.0, dither=True)
    # cięcie światła: rana rozdziera się poza pole wzdłuż swojej osi
    k = f - F_TEAR
    if 0 <= k < 9:
        ddx, ddy = PATH[-1][0] - PATH[0][0], PATH[-1][1] - PATH[0][1]; n = math.hypot(ddx, ddy); ddx /= n; ddy /= n
        sx = (g.XX + 0.5 - wc[0]) * ddx + (g.YY + 0.5 - wc[1]) * ddy
        sn = np.abs((g.XX + 0.5 - wc[0]) * -ddy + (g.YY + 0.5 - wc[1]) * ddx)
        Lh = 24 + (88 if big else 66) * P.ease_out(k / 4.0, 2.5)
        wmax = (5.5, 6.5, 5.0, 3.6, 2.6, 2.0, 1.4, 1.0, 0.7)[k]
        wd = wmax * np.clip(1 - np.abs(sx) / Lh, 0, 1) ** 0.8
        if k < 5:
            O.mask(sn < wd, FIRE[1] if k < 3 else FIRE[0]); O.mask(sn < wd * 0.62, FIRE[3] if k < 3 else FIRE[2]); O.mask(sn < wd * 0.3, WHITE if k < 4 else FIRE[4])
        else:
            O.mask((sn < wd) & (g.CHECK | (k < 7)), BLOOD[3] if k < 7 else BLOOD[2]); O.mask((sn < wd * 0.4), FIRE[1] if k < 7 else BLOOD[3])
    # kolce błysku
    k = f - F_TEAR
    if 0 <= k < 4:
        for a, ln in pt['rays']:
            r0 = 8 + k * 9; r1 = min(ln * (0.6 + 0.4 * k), r0 + ln * (1 - k / 4.0))
            if r1 > r0:
                ca, sa = math.cos(a), math.sin(a); col = WHITE if k < 2 else FIRE[3]
                O.line(wc[0] + ca * r0, wc[1] + sa * r0, wc[0] + ca * r1, wc[1] + sa * r1, col)
                rm = r0 + (r1 - r0) * 0.6
                O.line(wc[0] + ca * r0 - sa, wc[1] + sa * r0 + ca, wc[0] + ca * rm - sa, wc[1] + sa * rm + ca, col if k < 2 else FIRE[2])
    # krople krwi (pęknięcia szwów + rozerwanie)
    for p in pt['spurts'] + pt['burst']:
        t = (f - p['f0']) / 30.0
        if t <= 0 or t > p['life']:
            continue
        x = p['x'] + p['vx'] * t; y = p['y'] + p['vy'] * t + 0.5 * G * t * t
        tp = max(0.0, t - 1 / 30.0)
        xp = p['x'] + p['vx'] * tp; yp = p['y'] + p['vy'] * tp + 0.5 * G * tp * tp
        O.line(xp, yp, x, y, BLOOD[2])
        if p['big'] and t < p['life'] * 0.7:
            O.box(x - 0.5, y - 0.5, 2, 2, BLOOD[3]); O.dots([x], [y], BLOOD[4])
        else:
            O.dots([x], [y], BLOOD[4] if t < p['life'] * 0.5 else BLOOD[3])
    # połówki szwów
    for p in pt['halves']:
        t = (f - p['f0']) / 30.0
        if t <= 0 or t > p['life']:
            continue
        x = p['x'] + p['vx'] * t; y = p['y'] + p['vy'] * t + 0.5 * G * 1.2 * t * t
        a = p['a0'] + p['w'] * t
        ex, ey = math.cos(a) * 2.6, math.sin(a) * 2.6
        O.line(x - ex, y - ey, x + ex, y + ey, BONE[4]); O.dots([x - ex], [y - ey], BONE[2])
    for j, F in enumerate(SNAPS):                         # błysk pęknięcia szwu
        k = f - F
        if 0 <= k < 3:
            cx, cy = W(*PATH[j + 1])
            O.star(cx + dx, cy + dy, (4, 3, 1)[k], WHITE, BLOOD[4] if k else WHITE)
    for j, F in enumerate(RESEW):                         # igła: błysk przy zszywaniu
        k = f - F
        if 0 <= k < 2:
            cx, cy = W(*PATH[j + 1])
            O.star(cx, cy, (3, 1)[k], BONE[4], BONE[3])
    # żar (iskry lecące w górę)
    for p in pt['embers']:
        t = (f - p['f0']) / 30.0
        if t <= 0 or t > p['life']:
            continue
        u = t / p['life']
        x = p['x'] + p['vx'] * t * (1 - 0.4 * u) + math.sin(p['ph'] + t * 9) * p['amp'] * u
        y = p['y'] + p['vy'] * t - 18 * t * t
        c = EMB[min(6, int(u * 7))]
        if p['big'] and u < 0.45:
            O.box(x - 0.5, y - 0.5, 2, 2, c); O.dots([x], [y], WHITE if u < 0.15 else FIRE[4])
        else:
            O.dots([x], [y], c)
        if u < 0.5:
            O.dots([x], [y + 1], EMB[min(6, int(u * 7) + 2)], 0.7)
    return [('', B), ('_over', O)]


# ------------------------------------------------------------------ spoczynek
IDLE_FPS, IDLE_N = 10, 30


def idle(i):
    """Klatka pętli spoczynku (sprite RGBA SHxSW + lista kropel (x, y) w układzie sprite'a)."""
    op = {3: 0.07, 4: 0.13, 5: 0.06, 7: 0.10, 8: 0.05}.get(i, 0.0)
    drops = []
    if i < 12:
        drip = 3.0
    elif i < 17:
        drip = 3.0 + (i - 11) * 0.5
    elif i < 21:
        drip = 1.2; drops.append((6 + SOX, 42 + SOY + 5.5 + (i - 17) * 1.7 + (i - 17) ** 2 * 0.25))
    else:
        drip = 1.2 + (i - 20) * 0.2
    spr = draw(open_=op, drip=drip)
    for x, y in drops:
        xi, yi = int(round(x)), int(round(y))
        if yi + 1 < SH:
            spr[yi - 1:yi + 2, xi - 1:xi + 2] = VOID + (255,)
            spr[yi, xi] = P.grade_rgb(np.array(BLOOD[3], np.uint8)).tolist() + [255]
    return spr
