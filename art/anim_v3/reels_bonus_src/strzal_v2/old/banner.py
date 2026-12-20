"""Część A: napis „WIELKI STRZAŁ!" / „BIG SHOT!" + tabliczka kwoty. Siatka 3 px (lp), płótno 400×132 lp."""
from fxlib import *
ART = REPO + '/art/anim_v3/reels_bonus_src/_wejscie/bonus_art/strzal'
BW, BH = 400, 132
AO = (62, 6)                 # przesunięcie grafiki 275×85 lp na płótnie
TCY = AO[1] + 27             # środek wysokości liter
PLATE = (AO[0] + 84, AO[1] + 51, 107, 26)     # x, y, w, h wnętrza tabliczki (lp płótna)
PCX, PCY = AO[0] + 137.5, AO[1] + 64
N_IN, N_LOOP, N_OUT, N_HIT = 30, 60, 12, 14
HIT_IN = 15


def lp(name):
    return np.asarray(Image.open('%s/%s.png' % (ART, name)).convert('RGBA'))[::4, ::4].copy()


def title_letters(txt, unit=3.9):
    gap = 1.4
    m, by = TX.text_mask(txt, unit, gap=gap, nib=(1.12, 0.52))
    ys, xs = np.where(m); xmin = xs.min()
    m2 = m[ys.min():ys.max() + 1, xmin:xs.max() + 1]
    cap = (by - ys.min() - int(6 * unit), by - ys.min())
    im, pad = TX.style(m2, TX.GOLD_BANDS, drips=0, seed=1, y_range=cap, rim='#b01d1d', hi='#ffffff', lo='#7a1418')
    a = np.asarray(im).copy(); mask = np.pad(m2, pad)
    x = 0.0; bs = []
    for c in txt:
        bs.append(int(round(6 + (x - gap / 2) * unit - xmin + pad))); x += TX.G[c][0] + gap
    bs.append(a.shape[1]); bs[0] = 0
    X0 = AO[0] + int(round(137.5 - a.shape[1] / 2)); Y0 = AO[1] + int(round(26 - a.shape[0] / 2))
    L = []
    for i, c in enumerate(txt):
        if c == ' ': continue
        sl = a[:, bs[i]:bs[i + 1]]
        cols = np.where(sl[..., 3].any(0))[0]; rows = np.where(sl[..., 3].any(1))[0]
        x0, x1, y0, y1 = cols.min(), cols.max() + 1, rows.min(), rows.max() + 1
        L.append(dict(im=sl[y0:y1, x0:x1].copy(), m=mask[y0:y1, bs[i] + x0:bs[i] + x1].copy(), x=X0 + bs[i] + x0, y=Y0 + y0, ch=c))
    return L


RIM = hexc('#b01d1d')
RIMS = [hexc('#b01d1d'), hexc('#d6453c'), hexc('#e8a83a'), hexc('#f6d86a')]


def lighten(im, m, k, c=(255, 250, 220)):
    o = im.copy(); f = o[..., :3].astype(np.float32)
    f[m] = f[m] * (1 - k) + np.array(c, np.float32) * k
    o[..., :3] = f.astype(np.uint8); return o


class Banner:
    def __init__(s, txt):
        s.L = title_letters(txt)
        s.orn = [lp('ornament_l'), lp('ornament_r')]
        s.plate = lp('tabliczka_kwoty')
        ys, xs = np.where(s.plate[..., 3] > 0); s.pb = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
        s.tx0 = min(l['x'] for l in s.L); s.tx1 = max(l['x'] + l['im'].shape[1] for l in s.L)
        s.tcx = (s.tx0 + s.tx1) / 2
        # złota rama tabliczki: kolejność pikseli po obwodzie (do biegnącego błysku)
        p = s.plate; gold = (p[..., 0] > 150) & (p[..., 1] > 120) & (p[..., 3] == 255)
        ys, xs = np.where(gold); cy, cx = ys.mean(), xs.mean()
        s.pgold = sorted(zip(xs.tolist(), ys.tolist()), key=lambda q: math.atan2((q[1] - cy) * 4, q[0] - cx))
        s.pgmask = gold

    # ---- elementy
    def letter(s, a, i, mode='n', dy=0, sx=1.0, sy=1.0, rim=0, shine=None, anchor='c'):
        l = s.L[i]; im = l['im']
        if mode == 'w': im = silh(im, WHITE)
        elif mode == 'g': im = silh(im, GOLD[1])
        elif mode == 'b': im = lighten(im, l['m'], 0.55)
        else:
            if shine is not None:
                h, w = im.shape[:2]; Y, X = np.mgrid[0:h, 0:w]
                d = (l['x'] + X) + (l['y'] + Y - TCY) * 0.55 - shine
                im = lighten(im, l['m'] & (d >= 0) & (d < 6), 0.85)
                im = lighten(im, l['m'] & (d >= -5) & (d < -3), 0.5)
            if rim:
                im = im.copy(); rm = (im[..., :3] == np.array(RIM)).all(-1) & (im[..., 3] == 255)
                im[rm, :3] = RIMS[rim]
        h, w = im.shape[:2]
        if sx != 1.0 or sy != 1.0:
            im = rescale(im, sx, sy); nh, nw = im.shape[:2]
            x = l['x'] + (w - nw) / 2.0
            y = l['y'] + (h - nh) if anchor == 'b' else l['y'] + (h - nh) / 2.0
        else: x, y = l['x'], l['y']
        blit(a, im, x, y + dy)

    def draw_plate(s, a, sy=1.0, mode='n'):
        x0, y0, x1, y1 = s.pb; im = s.plate[y0:y1, x0:x1]
        if mode == 'w': im = silh(im, WHITE)
        if sy != 1.0: im = rescale(im, 1.0, sy)
        blit(a, im, AO[0] + x0, AO[1] + (y0 + y1) / 2.0 - im.shape[0] / 2.0)

    def draw_orn(s, a, d=999, glint=None, mode='n'):
        """d – ile lp od tabliczki jest już rozwinięte; czoło rozwijania jasne."""
        for k, o in enumerate(s.orn):
            im = o.copy(); xs = np.where(im[..., 3].any(0))[0]
            X = np.arange(im.shape[1])[None, :].repeat(im.shape[0], 0)
            dist = (xs.max() - X) if k == 0 else (X - xs.min())
            op = im[..., 3] == 255
            if mode == 'w': im[op, :3] = WHITE
            if d < 900:
                im[dist > d] = 0
                edge = op & (dist <= d) & (dist > d - 4); im[edge, :3] = GOLD[1]
                edge = op & (dist <= d) & (dist > d - 2); im[edge, :3] = WHITE
            if glint is not None:
                g = op & (np.abs(dist - glint) < 2.5) & (im[..., 0] > 60); im[g, :3] = GOLD[1]
                g = op & (np.abs(dist - glint) < 1.0) & (im[..., 0] > 60); im[g, :3] = WHITE
            blit(a, im, AO[0], AO[1])

    def plate_runner(s, a, pos, n=9):
        L = len(s.pgold)
        for k in range(n):
            x, y = s.pgold[int(pos * L + k) % L]
            px(a, AO[0] + x, AO[1] + y, WHITE if k > n - 5 else GOLD[1])

    # ---- wejście
    def intro(s):
        N = len(s.L); fr = []
        land = [3 + int(round(i * 9.0 / (N - 1))) for i in range(N)]
        sp = Sparks(g=0.32, drag=0.96, seed=7)
        for i, l in enumerate(s.L):                      # pył spod każdej litery
            cx = l['x'] + l['im'].shape[1] / 2; by = l['y'] + l['im'].shape[0] - 6
            sp.burst(cx, by, 7, land[i], sp=(1.0, 3.2), ang=(200, 340), life=(5, 9), spread=4, red=0.3, jit=0)
        dust = sp; sp = Sparks(g=0.32, drag=0.96, seed=8)      # huk: snop iskier zza napisu (rysowany POD literami)
        for k in range(170):
            x = sp.rs.uniform(s.tx0, s.tx1); a_ = math.atan2(sp.rs.uniform(-1, 0.35), (x - s.tcx) / 60.0 + sp.rs.uniform(-0.6, 0.6))
            v = sp.rs.uniform(4, 11)
            sp.add(x, TCY + sp.rs.uniform(-10, 10), v * math.cos(a_), v * math.sin(a_) - 1.0, HIT_IN + sp.rs.randint(0, 2),
                   sp.rs.randint(8, 14), RED if sp.rs.rand() < 0.3 else GOLD, 2 if sp.rs.rand() < 0.3 else 1, trail=2)
        for sg in (-1, 1):                               # iskry z końców ornamentów
            dust.burst(AO[0] + 137 + sg * 115, AO[1] + 64, 18, HIT_IN + 7, sp=(1.5, 5), ang=(-60, 60) if sg > 0 else (120, 240), life=(5, 8), red=0.4)
        for f in range(N_IN):
            a = new(BW, BH)
            # zapowiedź: pozioma smuga światła rozchodząca się ze środka
            if f <= 4:
                hw = [14, 70, 150, 190, 190][f]; c = [WHITE, WHITE, GOLD[1], GOLD[2], GOLD[4]][f]
                line(a, s.tcx - hw, TCY, s.tcx + hw, TCY, c)
                if f < 3: line(a, s.tcx - hw * 0.6, TCY - 1, s.tcx + hw * 0.6, TCY - 1, GOLD[1]); line(a, s.tcx - hw * 0.6, TCY + 1, s.tcx + hw * 0.6, TCY + 1, GOLD[1])
                if f < 2: star(a, s.tcx, TCY, 6 + 5 * f, GOLD[1])
            # fala uderzeniowa (pod literami)
            if f >= HIT_IN:
                k = f - HIT_IN
                if k < 10:
                    r = lerp(30, 215, ease_out(k / 9.0))
                    ring(a, s.tcx, TCY + 8, r, 0.34, max(2, 9 - k), [WHITE, GOLD[1], GOLD[2], GOLD[3], RED[3], RED[4]][:max(2, 6 - k // 3)] if k < 3 else [GOLD[1], GOLD[2], RED[3], RED[4]], dens=1.0 - k * 0.075, seed=k // 2)
                if 2 <= k < 12:
                    r = lerp(20, 175, ease_out((k - 2) / 9.0))
                    ring(a, s.tcx, TCY + 8, r, 0.34, max(1, 5 - k // 2), [RED[2], RED[3], RED[4]], dens=0.8 - k * 0.05, seed=11 + k // 2)
            sp.step_draw(a, f)
            # tabliczka i ornamenty
            if f >= 12:
                k = f - 12
                s.draw_plate(a, [0.25, 0.7, 1.22, 1.1, 1.0][min(k, 4)], 'w' if k < 2 or f == HIT_IN else 'n')
            if f >= HIT_IN:
                d = lerp(0, 80, ease_out((f - HIT_IN) / 8.0))
                s.draw_orn(a, d if f < HIT_IN + 9 else 999, mode='w' if f == HIT_IN else 'n')
            # litery
            for i in range(N):
                k = f - land[i]
                l = s.L[i]; h = l['im'].shape[0]
                if f == HIT_IN: s.letter(a, i, 'w', dy=-2, sx=1.18, sy=1.18)
                elif f == HIT_IN + 1: s.letter(a, i, 'b', dy=-1, sx=1.1, sy=1.1)
                elif f == HIT_IN + 2: s.letter(a, i, 'b')
                elif k == -2:
                    im = rescale(silh(l['im'], GOLD[2]), 0.7, 2.2); blit(a, im, l['x'] + l['im'].shape[1] * 0.15, l['y'] - 78)
                elif k == -1:
                    im = rescale(silh(l['im'], GOLD[1]), 0.85, 1.7); blit(a, im, l['x'] + l['im'].shape[1] * 0.075, l['y'] - 36)
                    line(a, l['x'] + l['im'].shape[1] / 2, l['y'] - 60, l['x'] + l['im'].shape[1] / 2, l['y'] - 40, GOLD[3])
                elif k == 0:
                    s.letter(a, i, 'w', sx=1.2, sy=0.78, anchor='b')
                    line(a, l['x'] - 6, l['y'] + h - 5, l['x'] + l['im'].shape[1] + 6, l['y'] + h - 5, WHITE)
                elif k == 1: s.letter(a, i, 'b', sx=0.94, sy=1.12, anchor='b')
                elif k == 2: s.letter(a, i, 'b')
                elif k > 2: s.letter(a, i)
            if f == HIT_IN:
                star(a, s.tcx, TCY, 26, GOLD[1]); star(a, s.tx0 + 6, TCY - 8, 9, GOLD[1]); star(a, s.tx1 - 6, TCY + 6, 9, GOLD[1])
            if f == HIT_IN + 1: star(a, s.tcx, TCY, 14, GOLD[2], GOLD[1])
            dust.step_draw(a, f)
            fr.append(a)
        return fr

    # ---- pętla
    def loop(s):
        N = len(s.L); fr = []; rs = np.random.RandomState(3)
        tw = []
        for k in range(16):
            if k < 11: x = rs.uniform(s.tx0 - 8, s.tx1 + 8); y = rs.choice([AO[1] + rs.uniform(2, 10), AO[1] + rs.uniform(44, 50)]) if rs.rand() < 0.7 else rs.uniform(AO[1] + 8, AO[1] + 44)
            else: x = AO[0] + 137 + rs.choice([-1, 1]) * rs.uniform(60, 120); y = AO[1] + rs.uniform(52, 80)
            tw.append((int(x), int(y), rs.randint(0, N_LOOP), rs.randint(2, 5), GOLD[1] if rs.rand() < 0.65 else RED[2]))
        emb = [(rs.uniform(s.tx0, s.tx1), rs.randint(0, N_LOOP), rs.randint(22, 36), rs.uniform(0, 6.28), rs.uniform(0.5, 1.0), rs.rand() < 0.3) for k in range(26)]
        for f in range(N_LOOP):
            a = new(BW, BH)
            # żar unoszący się znad liter (pod napisem)
            for (x0, b, life, ph, v, red) in emb:
                age = (f - b) % N_LOOP
                if age >= life: continue
                t = age / life; rp = RED if red else GOLD
                y = AO[1] + 12 - age * v; x = x0 + math.sin(age / 5.0 + ph) * 2.5
                if t < 0.25: px(a, x, y + 1, rp[2])
                px(a, x, y, rp[min(5, 1 + int(t * 5))])
            pulse = 0.5 - 0.5 * math.cos(2 * math.pi * f / 30.0)
            rim = int(pulse * 2.99)
            g = (f - 30) * 4.2 if 30 <= f < 52 else None
            s.draw_orn(a, glint=g)
            s.draw_plate(a)
            s.plate_runner(a, f / float(N_LOOP))
            s.plate_runner(a, f / float(N_LOOP) + 0.5)
            shine = lerp(s.tx0 - 30, s.tx1 + 40, (f - 6) / 24.0) if 6 <= f <= 30 else None
            for i in range(N):
                dy = -1 if 0 <= f - (36 + i) < 3 else 0
                s.letter(a, i, dy=dy, rim=rim, shine=shine)
            for (x, y, b, r, c) in tw:
                age = (f - b) % N_LOOP
                if age < 8:
                    rr = [0, 1, r, r, r - 1, 1, 0, 0][age]
                    plus(a, x, y, rr, c) if rr > 0 else px(a, x, y, c)
                    if rr >= 3: px(a, x - 1, y - 1, c); px(a, x + 1, y + 1, c); px(a, x - 1, y + 1, c); px(a, x + 1, y - 1, c)
            fr.append(a)
        return fr

    # ---- wyjście
    def outro(s):
        N = len(s.L); fr = []
        sp = Sparks(g=0.25, drag=0.95, seed=5)
        sp.burst(s.tcx, TCY, 40, 7, sp=(2, 7), ang=(0, 360), life=(3, 5), red=0.3, jit=0)
        hw0 = (s.tx1 - s.tx0) / 2 + 8
        for f in range(N_OUT):
            a = new(BW, BH)
            if f < 5:
                s.draw_orn(a, lerp(80, 0, ease_in(f / 4.0)) if f else 999, mode='w' if f == 0 else 'n')
                s.draw_plate(a, [1.1, 1.0, 0.7, 0.4, 0.15][f], 'w' if f in (0, 4) else 'n')
            for i in range(N):
                if f == 0: s.letter(a, i, 'w', sx=1.06, sy=1.06)
                elif f == 1: s.letter(a, i, 'b')
                elif f < 6:
                    sy = [0.72, 0.45, 0.22, 0.08][f - 2]
                    l = s.L[i]; im = rescale(silh(l['im'], WHITE) if f >= 4 else lighten(l['im'], l['m'], 0.3 * (f - 1)), 1.0 + 0.04 * (f - 1), sy)
                    blit(a, im, l['x'] - (im.shape[1] - l['im'].shape[1]) / 2.0, TCY - im.shape[0] / 2.0)
            if 5 <= f < 10:
                hw = hw0 * [1.0, 0.8, 0.5, 0.22, 0.06][f - 5]
                line(a, s.tcx - hw, TCY, s.tcx + hw, TCY, WHITE)
                line(a, s.tcx - hw * 0.7, TCY - 1, s.tcx + hw * 0.7, TCY - 1, GOLD[1]); line(a, s.tcx - hw * 0.7, TCY + 1, s.tcx + hw * 0.7, TCY + 1, GOLD[2])
            if 7 <= f < 12:
                r = [4, 12, 9, 5, 2][f - 7]; star(a, s.tcx, TCY, r, GOLD[1 + (f - 7) // 2])
            sp.step_draw(a, f)
            fr.append(a)
        return fr

    # ---- uderzenie w tabliczkę (nakładka, wspólna dla języków)
    def hit(s):
        fr = []; sp = Sparks(g=0.3, drag=0.96, seed=9)
        x0, y0, x1, y1 = s.pb
        for k in range(70):
            t = sp.rs.rand(); side = sp.rs.randint(0, 4)
            if side < 2: x = AO[0] + lerp(x0, x1, t); y = AO[1] + (y0 if side == 0 else y1); a_ = math.radians(sp.rs.uniform(200, 340) if side == 0 else sp.rs.uniform(20, 160))
            else: x = AO[0] + (x0 if side == 2 else x1); y = AO[1] + lerp(y0, y1, t); a_ = math.radians(sp.rs.uniform(120, 240) if side == 2 else sp.rs.uniform(-60, 60))
            v = sp.rs.uniform(1.5, 6)
            sp.add(x, y, v * math.cos(a_), v * math.sin(a_) - 0.6, sp.rs.randint(0, 2), sp.rs.randint(6, 12), RED if sp.rs.rand() < 0.35 else GOLD, 2 if sp.rs.rand() < 0.25 else 1, trail=2)
        for f in range(N_HIT):
            a = new(BW, BH)
            if f < 9:
                r = lerp(64, 200, ease_out(f / 8.0))
                ring(a, PCX, PCY, r, 0.3, max(2, 7 - f), [WHITE, GOLD[1], GOLD[2], RED[3]] if f < 3 else [GOLD[1], GOLD[3], RED[4]], dens=1.0 - f * 0.09, seed=f // 2)
            if f < 3:
                m = s.pgmask
                d = cv2.dilate(m.astype(np.uint8), np.ones((3, 3), np.uint8), iterations=2 - f if f < 2 else 0) > 0
                ys, xs = np.where(d)
                a[AO[1] + ys, AO[0] + xs, :3] = WHITE if f < 2 else GOLD[1]; a[AO[1] + ys, AO[0] + xs, 3] = 255
                for cx_, cy_ in ((x0, y0), (x1, y0), (x0, y1), (x1, y1)): star(a, AO[0] + cx_, AO[1] + cy_, 7 - 2 * f, GOLD[1])
            sp.step_draw(a, f)
            fr.append(a)
        return fr


def amount_sprite(txt, scale=2):
    """Kwota do PODGLĄDU (w grze rysuje ją Label): Silkscreen, 1 piksel kroju = `scale` lp."""
    im = TX.small_text(txt, 16, scale, '#f6d86a', '#7a1418', 2)
    return np.asarray(im).copy()
