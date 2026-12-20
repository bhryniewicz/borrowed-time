"""Taśmy na siatce c (173x360, skaluj x3 NEAREST do 519x1080, kotwica = lewy górny róg panelu):
pekniecia (szczeliny żaru), kurtyna_we / kurtyna_wy (krew), final (iskry stygnącego złota + błysk), poswiata (statyczna)."""
from g_common import *

YY, XX = np.mgrid[0:CH, 0:CW]
CELLS_C = [[v / 3.0 for v in SLOTS['reel_%d' % i]] for i in range(9)]
CELLMASK = np.zeros((CH, CW), bool)
for x, y, w, h in CELLS_C:
    CELLMASK[int(y) + 1:int(math.ceil(y + h)) - 1, int(x) + 1:int(math.ceil(x + w)) - 1] = True
MED_C = (86, 41)                       # środek medalionu / czaszki w łuku na siatce c


def put(img, m, col, a=255):
    img[m] = tuple(col) + (a,)


# =================================================================== KURTYNA KRWI
class Curtain:
    def __init__(s, p, spread=1.0):
        s.p = p; rs = np.random.RandomState(p['seed'])
        x = np.arange(CW)
        s.d = (smooth_noise(CW, 14, rs, 0, 0.06) + 0.05 * np.abs(x - 86) / 86.0) * spread
        s.tf = p['TF'] * (1 + smooth_noise(CW, 9, rs, -0.09, 0.09) * spread)
        s.e = smooth_noise(CW, 11, rs, 0, 0.06) * spread
        s.tg = p['TG'] * (1 + smooth_noise(CW, 8, rs, -0.07, 0.07) * spread)
        # zacieki wybiegające przed czoło
        s.drips = []
        xs = np.linspace(4, CW - 5, p['drips']) + rs.uniform(-3.5, 3.5, p['drips'])
        for xi in xs:
            s.drips.append((float(xi), rs.uniform(*p['dlen']), rs.choice([0.9, 1.3, 1.8]), rs.uniform(0.0, 0.12)))
        # strużki, które zostają dłużej za górną krawędzią
        s.lag = np.zeros(CW, np.float32)
        k = int(CW * p['streak'])
        for xi in rs.choice(CW, k, replace=False):
            w = rs.choice([1, 1, 2]); s.lag[xi:xi + w] = rs.uniform(0.05, 0.17) * (1.0 if spread >= 1 else 0.45)
        s.wph = smooth_noise(CW, 7, rs, 0, 9.0) + smooth_noise(CW, 23, rs, 0, 6.0)
        s.wgap = smooth_noise(CW, 5, rs, 0, 1.0)
        s.tex = rs.rand(160, CW).astype(np.float32)
        s.tex = cv2.GaussianBlur(s.tex, (0, 0), sigmaX=0.8, sigmaY=5.0)
        s.tex = (s.tex - s.tex.min()) / (s.tex.max() - s.tex.min())
        # krople
        s.parts = []
        for i in range(70):                              # wybuch na starcie
            s.parts.append(dict(t=rs.uniform(0, 0.10), x=rs.uniform(0, CW), y=None, vx=rs.uniform(-70, 70), vy=rs.uniform(250, 760), life=rs.uniform(0.25, 0.5), sz=rs.choice([1, 1, 2]), kind='f'))
        for i in range(110):                             # krople odrywające się od czoła
            s.parts.append(dict(t=rs.uniform(0.05, p['TF'] * 1.05), x=rs.uniform(0, CW), y=None, vx=rs.uniform(-40, 40), vy=None, life=rs.uniform(0.18, 0.4), sz=rs.choice([1, 1, 1, 2]), kind='f'))
        for i in range(70):                              # krople kapiące z górnej krawędzi (po przejściu)
            s.parts.append(dict(t=rs.uniform(p['LAG'] + 0.05, p['LAG'] + p['TG'] * (1.15 if spread >= 1 else 0.95)), x=rs.uniform(0, CW), y=None, vx=0.0, vy=rs.uniform(60, 160), life=rs.uniform(0.25, 0.45) if spread >= 1 else rs.uniform(0.12, 0.22), sz=1, kind='g'))
        for q in s.parts:
            F, G = s.edges(q['t'])
            xi = int(clamp(q['x'], 0, CW - 1))
            if q['kind'] == 'f':
                q['y'] = float(min(F[xi], CH)) if q['vy'] is None else 0.0
                if q['vy'] is None:
                    F2, _ = s.edges(q['t'] + 0.02); q['vy'] = float((F2[xi] - F[xi]) / 0.02) * rs.uniform(1.15, 1.5) + 40
            else:
                q['y'] = float(G[xi])
        s.t_end = p['LAG'] + 0.06 * spread + p['TG'] * 1.07 * (1 + 0.07 * spread) + 0.17 + 0.25

    def edges(s, tc):
        p = s.p; x = np.arange(CW)
        F = CH * np.clip((tc - s.d) / s.tf, 0, None) ** p['PF']
        g = clamp(tc / 0.32)
        for xi, L, w, dl in s.drips:
            gg = clamp((tc - dl) / 0.30)
            F = F + L * gg * np.exp(-((x - xi) / w) ** 2) * (F > 0.5)
        F = F + 1.2 * np.sin(x * 0.55 + tc * 17.0) * (F > 2)
        G = CH * np.clip((tc - p['LAG'] - s.e - s.lag) / s.tg, 0, None) ** p['PG']
        G = np.minimum(G, F)
        return F, G

    def band(s, tc):
        """(maxG, minF) – między nimi każdy wiersz jest w całości zakryty krwią."""
        F, G = s.edges(tc)
        return float(min(G.max(), CH)), float(min(F.min(), CH))

    def render(s, tc):
        img = np.zeros((CH, CW, 4), np.uint8)
        if tc <= 0: return img
        F, G = s.edges(tc)
        Fi = np.minimum(np.floor(F + 0.5), CH)[None, :]; Gi = np.minimum(np.floor(G + 0.5), CH)[None, :]
        inside = (YY >= Gi) & (YY < Fi)
        # krople (pod taflą)
        for q in s.parts:
            dt = tc - q['t']
            if dt < 0 or dt > q['life']: continue
            px = q['x'] + q['vx'] * dt; py = q['y'] + q['vy'] * dt + 0.5 * 900 * dt * dt
            xi, yi = int(px), int(py)
            if not (0 <= xi < CW and 0 <= yi < CH): continue
            c = BLOODC[4] if dt < q['life'] * 0.6 else BLOODC[3]
            ln = 1 + int(min(3, abs(q['vy'] + 900 * dt) / 300))
            y0 = max(0, yi - ln)
            img[y0:yi + 1, xi:xi + q['sz']] = c + (255,)
            img[yi, xi] = BLOODC[5] + (255,)
        # cień pod czołem
        sh = (YY >= Fi) & (YY < Fi + 2) & (Fi > 1)
        img[sh & (img[..., 3] == 0)] = (13, 12, 15, 120)
        # tafla: smugi płynące w dół
        shift = CH * (max(tc, 0) / s.p['TF']) ** s.p['PF'] * 0.85
        ty = ((YY - shift) / 3.0) % 160
        v = s.tex[ty.astype(int) % 160, XX]
        tone = np.full((CH, CW), 3, int)
        tone[v < 0.36] = 2
        tone[v > 0.66] = 4
        ph = s.wph[None, :]
        wave = (np.sin((YY - shift * 1.25) * 0.085 + ph) > 0.955) & (s.wgap[None, :] > 0.30)
        wave |= (np.sin((YY - shift * 1.6) * 0.05 + ph * 1.7 + 2.0) > 0.975) & (s.wgap[None, :] < 0.62)
        tone[wave] = np.minimum(tone[wave] + 1, 5)
        df = Fi - YY; dg = YY - Gi
        tone[(dg >= 0) & (dg < 1)] = 2
        tone[(dg >= 1) & (dg < 2) & (hash2(XX, 0, 3) > 0.5)] = 4
        tone[(df > 1) & (df <= 3)] = 5
        tone[(df > 3) & (df <= 4) & (hash2(XX, 1, 4) > 0.45)] = 4
        tone[(df > 0) & (df <= 1)] = 1
        spec = (df > 2) & (df <= 3) & (hash2(XX // 2, 7, 1) > 0.72)
        tone[spec] = 6
        # boczne krawędzie strużek (sąsiad poza taflą) – ciemny kontur
        nb = inside & (~np.roll(inside, 1, 1) | ~np.roll(inside, -1, 1)) & (df > 1)
        tone[nb] = np.minimum(tone[nb], 2)
        cols = np.array(BLOODC, np.uint8)
        img[inside, :3] = cols[tone[inside]]; img[inside, 3] = 255
        return img


def run_curtains():
    out = {}
    for name, p, spread, t0, opis in (('kurtyna_we', CUR_IN, 1.0, T_CUR, 'krew bucha spod stropu i zalewa panel jak kurtyna; pod nią gra podmienia ramę (BonusClip.size.y = reveal_y)'),
                                      ('kurtyna_wy', CUR_OUT, 0.35, T_DRAIN, 'powrót: wąska fala krwi spływa w dół i zabiera czerwień; nad nią wraca szary kamień (BonusClip przycinany OD GÓRY do reveal_y)')):
        cur = Curtain(p, spread)
        n0 = int(round(t0 * FPS)); frames = []; rev = []; n = n0
        while True:
            tc = n / FPS - t0
            f = cur.render(tc)
            g, fr = cur.band(tc)
            if fr >= CH and g >= CH: r = GH
            elif fr - g < 4: r = 0 if g < 4 else None
            else: r = int(round((g + fr) / 2.0)) * 3
            assert r is not None, (name, n, g, fr)
            if (n > n0 + 8 and not f[..., 3].any()) or (name == 'kurtyna_wy' and n >= N_OUT): break
            frames.append(f); rev.append(r); n += 1
        nn = len(frames)
        ymid = [int(np.where(f[..., 3].any(1))[0].mean() * 3) if f[..., 3].any() else 0 for f in frames]
        save_strip(name, frames, pos=[0, 0], fps=30, space='c', scale=3, loop=False, start_frame=n0, hit_frame=1, reveal_y=rev,
                   parent='nad bębnami, wajchą i HUD panelu', opis=opis)
        out[name] = (n0, frames, rev)
        print(name, 'klatki', n0, '..', n0 + nn - 1, 'reveal', rev)
    return out


# =================================================================== PĘKNIĘCIA ŻARU
CRACKS = [
    [(86, 44), (74, 52), (62, 58), (48, 60), (36, 70), (31, 96), (34, 130), (30, 170), (33, 205), (29, 240), (35, 275), (31, 310), (36, 340), (33, 359)],
    [(86, 44), (99, 51), (112, 57), (126, 62), (138, 72), (141, 100), (138, 135), (142, 172), (139, 200), (143, 236), (138, 270), (142, 305), (137, 338), (140, 359)],
    [(86, 40), (84, 28), (88, 16), (85, 6), (86, 0)],
    [(86, 48), (86, 62), (78, 70), (70, 75), (69, 100), (69, 117), (69, 153), (69, 194), (62, 202), (58, 214), (60, 232), (52, 250), (56, 275), (70, 290), (72, 320), (66, 345), (68, 359)],
    [(86, 62), (96, 70), (103, 75), (103, 117), (103, 153), (103, 194), (112, 203), (116, 216), (114, 235), (122, 252), (118, 280), (104, 296), (100, 325), (108, 348), (105, 359)],
    [(69, 117), (52, 117), (36, 117)], [(103, 117), (120, 117), (137, 117)], [(69, 153), (86, 153), (103, 153)],
    [(69, 153), (50, 153), (36, 154)], [(103, 153), (122, 153), (137, 152)],
    [(86, 40), (70, 34), (56, 30), (40, 34), (28, 26), (22, 12)], [(86, 40), (102, 33), (118, 30), (132, 35), (146, 26), (151, 12)],
    [(33, 205), (50, 208), (70, 205), (86, 209), (100, 206), (118, 209), (139, 204)],
    [(30, 170), (20, 178), (10, 176), (0, 184)], [(142, 172), (152, 180), (163, 177), (172, 186)],
    [(35, 275), (22, 282), (10, 280), (0, 290)], [(138, 270), (150, 276), (162, 272), (172, 282)],
    [(56, 275), (70, 262), (86, 268), (104, 262), (118, 280)],
]
V_CRACK = 820.0


def build_cracks():
    rs = np.random.RandomState(4)
    arr = np.full((CH, CW), 99.0, np.float32)        # czas dotarcia szczeliny do piksela
    heads = []
    def walk(pts, t0, spur=True):
        fine = []
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            d = math.hypot(x1 - x0, y1 - y0); n = max(1, int(d / 4))
            nx, ny = -(y1 - y0) / max(d, 1e-3), (x1 - x0) / max(d, 1e-3)
            for i in range(n):
                f = i / n; o = rs.uniform(-1.6, 1.6) if 0 < i else 0.0
                fine.append((x0 + (x1 - x0) * f + nx * o, y0 + (y1 - y0) * f + ny * o))
        fine.append(pts[-1])
        dist = 0.0
        for (x0, y0), (x1, y1) in zip(fine, fine[1:]):
            n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
            for i in range(n + 1):
                x = int(round(x0 + (x1 - x0) * i / n)); y = int(round(y0 + (y1 - y0) * i / n))
                tt = t0 + (dist + math.hypot(x1 - x0, y1 - y0) * i / n) / V_CRACK
                if 0 <= x < CW and 0 <= y < CH: arr[y, x] = min(arr[y, x], tt)
            dist += math.hypot(x1 - x0, y1 - y0)
            heads.append((t0 + dist / V_CRACK, x1, y1))
            if spur and rs.rand() < 0.30:
                a = rs.uniform(0, 2 * math.pi); L = rs.uniform(3, 9)
                walk([(x1, y1), (x1 + math.cos(a) * L * 0.5 + rs.uniform(-1, 1), y1 + math.sin(a) * L * 0.5), (x1 + math.cos(a) * L, y1 + math.sin(a) * L)], t0 + dist / V_CRACK, False)
    for pts in CRACKS:
        t0 = math.hypot(pts[0][0] - 86, pts[0][1] - 44) / V_CRACK
        walk(pts, t0)
    arr[CELLMASK] = 99.0
    # pogrubienie u źródła
    near = (np.hypot(XX - 86, YY - 44) < 26)
    th = np.minimum(arr, np.roll(arr, 1, 1) + 0.01)
    arr = np.where(near, th, arr)
    return arr, heads, rs


def run_cracks():
    arr, heads, rs = build_cracks()
    chips = []
    for (th, x, y) in heads:
        for k in range(2):
            chips.append((th + rs.uniform(0, 0.05), x, y, rs.uniform(-55, 55), rs.uniform(-120, -10), rs.uniform(0.22, 0.5), rs.randint(0, 4), rs.rand() < 0.3))
    n0 = int(round(T_CRACK * FPS)); NP, NL = 15, 4
    frames = []
    for i in range(NP + NL):
        t = (n0 + i) / FPS - T_CRACK if i < NP else NP / FPS + 0.2
        img = np.zeros((CH, CW, 4), np.uint8)
        age = t - arr
        lit = age >= 0
        lit8 = cv2.dilate(lit.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
        far = cv2.dilate(lit.astype(np.uint8), np.ones((5, 5), np.uint8)) > 0
        fl = hash2(XX, YY, i * 7 + 1)
        glowm = far & ~lit8 & (((XX + YY + i) % 2) == 0)
        put(img, glowm, FIREC[0], 120)
        put(img, lit8 & ~lit, VOID, 215)
        col = np.zeros((CH, CW, 3), np.uint8)
        col[:] = FIREC[1]
        col[fl > 0.45] = FIREC[2]
        col[(fl > 0.86)] = FIREC[3]
        pulse = 0.5 + 0.5 * math.sin(i * 1.7)
        if i >= NP: col[(fl > 0.70 - 0.2 * pulse)] = FIREC[3]
        col[age < 0.22] = FIREC[3]
        col[age < 0.12] = FIREC[4]
        col[age < 0.05] = FIREC[5]
        img[lit, :3] = col[lit]; img[lit, 3] = 255
        if i < NP:
            for (ts, x, y, vx, vy, life, ci, ember) in chips:
                dt = t - ts
                if dt < 0 or dt > life: continue
                px = int(x + vx * dt); py = int(y + vy * dt + 0.5 * 700 * dt * dt)
                if 0 <= px < CW and 0 <= py < CH:
                    img[py, px] = ((FIREC[4] if dt < life * 0.4 else FIREC[2]) if ember else STONE[ci]) + (255,)
        frames.append(img)
    save_strip('pekniecia', frames, pos=[0, 0], fps=30, space='c', scale=3, loop=False, start_frame=n0, hit_frame=0, loop_tail=[NP, NP + NL - 1],
               parent='nad zwykłą ramą, POD BonusClip (kurtyna i odsłonięta rama je zakrywają)',
               opis='szczeliny żaru rozchodzą się od czaszki w łuku po filarach i kracie, sypią się okruchy kamienia i iskry; klatki 0-14 raz, potem pętla 15-18 (migot) do t = 1.70 s')
    return n0, frames, NP, NL


# =================================================================== FINAŁ: iskry + błysk
GLINTS = [(28, 14), (145, 14), (86, 3)] + [(x, y) for y in (78, 117, 153, 192) for x in (35, 69, 103, 137)] + [(164, 136), (56, 214), (117, 214)]


def star(img, x, y, a, hot=True):
    c0, c1, c2 = (FIREC[5], FIREC[4], FIREC[3]) if hot else (GOLDC[5], GOLDC[4], GOLDC[3])
    for k in range(a, 0, -1):
        c = c2 if k == a and a > 1 else c1
        for dx, dy in ((k, 0), (-k, 0), (0, k), (0, -k)):
            xx, yy = x + dx, y + dy
            if 0 <= xx < CW and 0 <= yy < CH: img[yy, xx] = c + (255,)
    if a >= 3:
        for dx, dy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
            xx, yy = x + dx, y + dy
            if 0 <= xx < CW and 0 <= yy < CH: img[yy, xx] = c2 + (255,)
    if 0 <= x < CW and 0 <= y < CH: img[y, x] = c0 + (255,)


def run_final():
    from g_elem import GM
    rs = np.random.RandomState(11)
    gmc = cv2.resize(GM.astype(np.float32), (CW, CH), interpolation=cv2.INTER_AREA) > 0.45
    ys, xs = np.where(gmc)
    idx = rs.choice(len(ys), 330)
    sparks = []
    for j in idx:
        y, x = int(ys[j]), int(xs[j])
        ts = float(trail_time(y)) + rs.uniform(0.0, 0.5)
        sparks.append((ts, x, y, rs.uniform(-45, 45), rs.uniform(-110, 20), rs.uniform(0.2, 0.5)))
    n0 = 39; frames = []
    cx, cy = MED_C
    R = np.hypot(XX - cx, YY - cy); TH = np.arctan2(YY - cy, XX - cx)
    NR = 16
    for n in range(n0, N_IN):
        t = n / FPS
        img = np.zeros((CH, CW, 4), np.uint8)
        for (ts, x, y, vx, vy, life) in sparks:
            dt = t - ts
            if dt < 0 or dt > life: continue
            px = int(x + vx * dt); py = int(y + vy * dt + 0.5 * 420 * dt * dt)
            if 0 <= px < CW and 0 <= py < CH:
                q = dt / life
                c = FIREC[5] if q < 0.2 else (FIREC[4] if q < 0.45 else (FIREC[3] if q < 0.7 else FIREC[2]))
                img[py, px] = c + (255,)
                if q < 0.45 and py > 0: img[py - 1, px] = FIREC[3] + (255,)
        f = (t - T_FLASH) * FPS
        if f >= -0.01:
            f = int(round(f))
            # pierścień fali
            Rr = 16 + 40 * f; thk = 3 if f < 3 else (2 if f < 6 else 1)
            ring = np.abs(R - Rr) < thk
            if f >= 5: ring &= ((XX + YY) % 2 == 0)
            rc = FIREC[5] if f < 2 else (FIREC[4] if f < 4 else (FIREC[3] if f < 6 else FIREC[1]))
            if f <= 9: put(img, ring, rc)
            if f <= 9: put(img, (np.abs(R - Rr + thk + 1) < 1) & ((XX + YY) % 2 == 0), FIREC[2] if f < 5 else FIREC[0], 200)
            # promienie
            Ls = [78, 160, 215, 255, 290, 320]; ins = [0, 0, 20, 80, 150, 225]
            if f < len(Ls):
                L = Ls[f]; r_in = ins[f]
                for i in range(NR):
                    a = i * 2 * math.pi / NR + 0.13 + 0.02 * f
                    Li = L * (1.0 if i % 2 == 0 else 0.62); ri = r_in * (1.0 if i % 2 == 0 else 0.62)
                    da = np.abs(((TH - a + math.pi) % (2 * math.pi)) - math.pi)
                    q = (R - ri) / max(1.0, Li - ri)
                    qc = np.clip(q, 0, 1)
                    w = (0.105 if i % 2 == 0 else 0.07) * ((1 - qc) if f < 2 else 2.4 * qc * (1 - qc) * (0.75 - 0.09 * f))
                    m = (da < w) & (q >= 0) & (q <= 1)
                    if f >= 3: m &= ((XX + YY + f) % 2 == 0) | (q < 0.4)
                    cidx = np.clip((5.6 - q * 4.6 - max(0, f - 1) * 0.6).astype(int), 0, 5)
                    cols = np.array(FIREC, np.uint8)
                    img[m, :3] = cols[cidx[m]]; img[m, 3] = 255
            # jądro
            core = [(17, 5, 4), (13, 5, 4), (9, 4, 3), (5, 3, 2)]
            if f < len(core):
                r0, c_in, c_out = core[f]
                put(img, R < r0 + 2, FIREC[c_out]); put(img, R < r0, FIREC[c_in])
            # błyski na złocie, gdy mija je fala
            for (gx, gy) in GLINTS:
                d = math.hypot(gx - cx, gy - cy); k = f - (d - 16) / 40.0
                if 0 <= k < 4: star(img, gx, gy, (2, 4, 3, 1)[int(k)])
        frames.append(img)
    save_strip('final', frames, pos=[0, 0], fps=30, space='c', scale=3, loop=False, start_frame=n0, hit_frame=int(round(T_FLASH * FPS)) - n0,
               parent='na samym wierzchu panelu', opis='iskry sypiące się ze stygnącego złota, potem BŁYSK z medalionu: jądro, 16 promieni, pierścień fali, gwiazdki na złocie')
    return n0, frames


# =================================================================== POŚWIATA (statyczna tekstura, puls w silniku)
def run_glow():
    w = 66
    bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], np.float32) / 16.0
    yy, xx = np.mgrid[0:CH, 0:w]
    d = (w - 1 - xx) / float(w)                                   # 0 przy panelu
    prof = 0.55 + 0.45 * np.exp(-((yy - 136) / 95.0) ** 2) + 0.25 * np.exp(-((yy - 41) / 30.0) ** 2)
    I = np.clip(1 - d, 0, 1) ** 2.2 * prof
    q = np.floor(I * 4 + bayer[yy % 4, xx % 4]).astype(int)
    img = np.zeros((CH, w, 4), np.uint8)
    for lv, (c, a) in enumerate(((0x3a, 0x0c, 0x16, 70), (0x6e, 0x17, 0x19, 105), (0xb0, 0x1d, 0x1d, 125), (0xe2, 0x57, 0x1e, 140), (0xf5, 0x9a, 0x2a, 150)), 1) if False else []:
        pass
    lv = [(0x3a, 0x0c, 0x16, 70), (0x6e, 0x17, 0x19, 105), (0xb0, 0x1d, 0x1d, 125), (0xe2, 0x57, 0x1e, 140), (0xf5, 0x9a, 0x2a, 150)]
    for k in range(1, 6):
        img[q >= k] = lv[k - 1]
    save_strip('poswiata', [img], pos=[-w * 3, 0], fps=0, space='c', scale=3, loop=False, parent='ekran gry, tuż na lewo od panelu (x = 1401-198 .. 1401)',
               opis='posteryzowana łuna bijąca od maszyny bonusowej na scenę; silnik pulsuje modulate.a')
    return img


def run():
    c = run_curtains(); k = run_cracks(); f = run_final(); g = run_glow()
    return c, k, f, g


if __name__ == '__main__':
    run()
    fr = load_strip('kurtyna_we'); bg = np.asarray(Image.open(TMP + '/final_bonus.png'))
    sel = [1, 4, 8, 12, 16, 20, 24, 30]
    im = Image.new('RGB', (len(sel) * 522, 1080))
    for i, n in enumerate(sel):
        b = bg.copy(); over(b, c_up(fr[min(n, len(fr) - 1)]), 0, 0); im.paste(Image.fromarray(b), (i * 522, 0))
    im.resize((im.width // 2, 540)).save(TMP + '/chk_cur.png')
    fr = load_strip('pekniecia'); ff = load_strip('final')
    top = Image.open(REPO + '/assets/ui/side_panel/v6/side-panel-top.png'); bot = Image.open(REPO + '/assets/ui/side_panel/v6/side-panel-bottom.png')
    nb = Image.new('RGB', (519, 1080)); nb.paste(top, (0, 0)); nb.paste(bot, (0, 956)); nb = np.asarray(nb)
    im = Image.new('RGB', (8 * 522, 1080))
    for i, n in enumerate([3, 8, 14, 17]):
        b = nb.copy(); over(b, c_up(fr[n]), 0, 0); im.paste(Image.fromarray(b), (i * 522, 0))
    for i, n in enumerate([8, 25, 26, 29]):
        b = bg.copy(); over(b, c_up(ff[n]), 0, 0); im.paste(Image.fromarray(b), ((4 + i) * 522, 0))
    im.resize((im.width // 2, 540)).save(TMP + '/chk_fx.png')
