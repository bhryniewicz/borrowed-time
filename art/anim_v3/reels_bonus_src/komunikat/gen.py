#!/usr/bin/env python3
"""Komunikat „SĄD CZASZEK / SKULL TRIAL" po 3 czaszkach – generator taśm, podglądu i README.
Wszystko liczone w pikselach logicznych (lp): płótno 480×270 lp = 1440×810 px ekranu (skaluj ×3 NEAREST),
lewy górny róg płótna na ekranie: (-20, 105).  Uruchom: python3 gen.py [--no-preview]"""
import os, sys, math, json, subprocess, shutil
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import text as TXT
from text import *            # base (np, cv2, Image, hexc, up, skull_img, BONE...), krój liter, style pomocnicze
ART = os.path.normpath(HERE + '/../_wejscie/bonus_art')
TAPES = HERE + '/tasmy'; STAT = HERE + '/statyczne'
LW, LH = 480, 270
SCR_X, SCR_Y, K = -20, 105, 3          # położenie płótna na ekranie i skala
CX = 240
DARK = (0x0d, 0x0c, 0x0f)
FIRE5 = [hexc(c) for c in ('#fff4c0', '#fbd35a', '#f59a2a', '#e2571e', '#b8201f', '#6e1719')]
BLOODC = [hexc(c) for c in ('#d6453c', '#b01d1d', '#8c181b', '#f0806a')]
rs_global = np.random.RandomState(7)


def H(c): return np.array(hexc(c), np.uint8)


# ------------------------------------------------------------------ narzędzia
def paste(dst, src, x, y):
    """alpha_composite z przycinaniem (PIL RGBA)."""
    x, y = int(x), int(y)
    x0, y0 = max(0, x), max(0, y); x1, y1 = min(dst.width, x + src.width), min(dst.height, y + src.height)
    if x1 <= x0 or y1 <= y0: return
    dst.alpha_composite(src.crop((x0 - x, y0 - y, x1 - x, y1 - y)), (x0, y0))


def img(a): return Image.fromarray(a, 'RGBA')


def shift2(a, dx, dy):
    """Przesunięcie tablicy bez zawijania."""
    r = np.zeros_like(a); h, w = a.shape[:2]
    ys0, ys1 = max(0, dy), min(h, h + dy); xs0, xs1 = max(0, dx), min(w, w + dx)
    if ys1 <= ys0 or xs1 <= xs0: return r
    r[ys0:ys1, xs0:xs1] = a[ys0 - dy:ys1 - dy, xs0 - dx:xs1 - dx]
    return r


class Parts:
    """Cząstki z grawitacją (lp, krok = 1 klatka)."""
    def __init__(s): s.p = []
    def add(s, x, y, vx, vy, life, cols, size=1, g=520.0, trail=None):
        s.p.append([x, y, vx, vy, 0, life, cols, size, g, trail, x, y])
    def step(s, dt):
        for q in s.p:
            q[10], q[11] = q[0], q[1]
            q[0] += q[2] * dt; q[1] += q[3] * dt; q[3] += q[8] * dt; q[4] += 1
        s.p = [q for q in s.p if q[4] < q[5]]
    def draw(s, a, ox=0, oy=0):
        h, w = a.shape[:2]
        for x, y, vx, vy, age, life, cols, size, g, trail, px, py in s.p:
            c = cols[min(len(cols) - 1, int(age / life * len(cols)))]
            if trail is not None:
                tx, ty = int(round(px - ox)), int(round(py - oy))
                if 0 <= tx < w and 0 <= ty < h: a[ty, tx] = tuple(trail) + (255,)
            sz = size if age < life * 0.6 else 1
            ix, iy = int(round(x - ox)), int(round(y - oy))
            a[max(0, iy):max(0, iy + sz), max(0, ix):max(0, ix + sz)] = tuple(c) + (255,)


META = {}


def save_tape(name, frames, fps, anchor, loop=False, hit=None, note=''):
    """frames: lista np RGBA o stałym rozmiarze -> atlas (siatka), wpis do META. anchor = (x,y) lp lewego górnego rogu klatki na płótnie."""
    fh, fw = frames[0].shape[:2]; n = len(frames)
    cols = min(n, 4096 // fw); rows = int(math.ceil(n / cols))
    at = np.zeros((rows * fh, cols * fw, 4), np.uint8)
    for i, f in enumerate(frames):
        at[(i // cols) * fh:(i // cols + 1) * fh, (i % cols) * fw:(i % cols + 1) * fw] = f
    img(at).save('%s/%s.png' % (TAPES, name))
    META[name] = dict(file='tasmy/%s.png' % name, frame=[fw, fh], frames=n, fps=fps, grid=[cols, rows], atlas=[cols * fw, rows * fh],
                      mb=round(cols * fw * rows * fh * 4 / 1e6, 2), anchor_lp=list(anchor) if anchor else None,
                      anchor_px=[anchor[0] * K + SCR_X, anchor[1] * K + SCR_Y] if anchor else None,
                      frame_px=[fw * K, fh * K], dur=round(n / fps, 3), loop=loop, hit_frame=hit, note=note)
    return frames


def save_static(name, a, anchor, note=''):
    img(a).save('%s/%s.png' % (STAT, name))
    META['static:' + name] = dict(file='statyczne/%s.png' % name, frame=[a.shape[1], a.shape[0]], anchor_lp=list(anchor),
                                  anchor_px=[anchor[0] * K + SCR_X, anchor[1] * K + SCR_Y], note=note)


# ------------------------------------------------------------------ pas tła
def band_arr(y0, y1, alpha=205, rules=True):
    a = np.zeros((LH, LW, 4), np.uint8)
    yy, xx = np.mgrid[0:LH, 0:LW]
    if y1 - y0 < 2: return a
    e = min(4, (y1 - y0) // 2 - 0)
    core = (yy >= y0 + e) & (yy < y1 - e)
    a[core] = DARK + (alpha,)
    for d, al in ((3, 0.75), (2, 0.5), (1, 0.3), (0, 0.15)):
        if d >= e: continue
        for rows in (y0 + d, y1 - 1 - d):
            sel = (yy == rows) & (((xx + yy) % 2 == 0) | (al > 0.6))
            a[sel] = DARK + (int(alpha * al),)
    fade = np.clip(np.minimum(xx, LW - 1 - xx) / 70.0, 0, 1); fade = np.floor(fade * 6) / 6
    a[..., 3] = (a[..., 3] * fade).astype(np.uint8)
    if rules and y1 - y0 > 14:
        for y, s in ((y0 + 5, 1), (y1 - 6, -1)):
            a[(yy == y) & (fade > 0.3)] = hexc('#6e1719') + (255,)
            a[(yy == y + s) & (fade > 0.3)] = hexc('#2e0f13') + (255,)
    return a


BY0, BY1 = 92, 186
BAND_CROP = (0, 88, 480, 102)          # x, y, w, h


def make_band():
    x, y, w, h = BAND_CROP; mid = (BY0 + BY1) // 2
    fr = []
    hh_seq = [1, 6, 18, 34, 46, 50, 48, 47]
    for k, hh in enumerate(hh_seq):
        a = band_arr(mid - hh, mid + hh)
        if k < 4:                       # błysk linii, która rozcina scenę od środka na boki
            half = [60, 150, 230, 240][k]
            c = [hexc('#ffd8c8'), hexc('#f0806a'), hexc('#d6453c'), hexc('#8c181b')][k]
            for yy_ in ((mid,) if k == 0 else (mid - hh, mid + hh - 1)):
                a[yy_, max(0, CX - half):min(LW, CX + half)] = c + (255,)
        fr.append(a[y:y + h, x:x + w].copy())
    fr[-1] = band_arr(BY0, BY1)[y:y + h, x:x + w].copy()
    save_tape('pas_in', fr, 30, (x, y), note='pas przyciemnienia otwiera się od środka; wyjście = ta sama taśma od tyłu')
    save_static('pas', fr[-1], (x, y), 'pas przyciemnienia (stan końcowy)')
    return fr


# ------------------------------------------------------------------ napisy
def fill_maps(m, cap, nb, tail=None, tailband=2):
    """Indeks pasa barwy i rodzaj krawędzi (1 = światło, 2 = cień) dla maski litery."""
    h, w = m.shape
    t = np.clip((np.arange(h) - cap[0]) / max(1, cap[1] - cap[0]), 0, 0.999)
    I = np.repeat((t * nb).astype(np.int8)[:, None], w, 1)
    if tail is not None: I[tail] = tailband
    top = m & (~np.roll(m, 1, 0) | ~np.roll(m, 1, 1))
    bot = m & (~np.roll(m, -1, 0) | ~np.roll(m, -1, 1)) & ~top
    kind = np.zeros((h, w), np.int8); kind[top] = 1; kind[bot] = 2
    return I, kind


def colorize(I, kind, bands, hi, lo, shift=0):
    cols = np.array([hexc(c) for c in bands], np.uint8)
    rgb = cols[np.clip(I.astype(int) - shift, 0, len(bands) - 1)]
    rgb[kind == 1] = hexc(hi) if shift < 2 else (255, 255, 255)
    if shift == 0: rgb[kind == 2] = hexc(lo)
    elif shift == 1: rgb[kind == 2] = cols[3]
    return rgb


def outline(body, rgb, rim, out=2, shadow=3, halo=None):
    """body bool, rgb kolory wnętrza -> RGBA z czarnym obrysem, obwódką i cieniem."""
    h, w = body.shape
    res = np.zeros((h, w, 4), np.uint8)
    o1 = dil(body, out); o2 = dil(o1, 1, K4)
    if shadow: res[shift2(o2, shadow, shadow)] = DARK + (150,)
    if halo is not None: res[dil(o2, 1, K4)] = hexc(halo) + (255,)
    res[o2] = hexc(rim) + (255,)
    res[o1] = DARK + (255,)
    res[body, :3] = rgb[body]; res[body, 3] = 255
    return res


class Title:
    """Napis tytułowy w regionie RX,RY,RW,RH (lp)."""
    RX, RY, RW, RH = 76, 84, 328, 102
    CAP_TOP = 109
    def __init__(s, txt, unit=4.9, gap=1.4, seed=4, ndrips=8):
        TXT.TAIL_NIB = 0.62
        s.txt = txt
        ms, tails, by = letter_masks(txt, unit, gap=gap, nib=(1.12, 0.52))
        un = np.any(ms, 0); ys, xs = np.where(un)
        s.width = xs.max() - xs.min() + 1
        cap_h = int(round(6 * unit))
        ox = (CX - s.RX) - (xs.min() + xs.max() + 1) // 2          # wyśrodkuj w poziomie
        oy = (s.CAP_TOP - s.RY) - (by - cap_h)
        s.base = by + oy; s.cap = (by - cap_h + oy, by + oy)
        s.L = []
        for c, m, t in zip(txt, ms, tails):
            if c == ' ': continue
            M = np.zeros((s.RH, s.RW), bool); T = np.zeros_like(M)
            src = shift2(np.pad(m, ((0, 200), (0, 400))), ox, oy)[:s.RH, :s.RW]; M |= src
            T |= shift2(np.pad(t, ((0, 200), (0, 400))), ox, oy)[:s.RH, :s.RW]
            I, kind = fill_maps(M, s.cap, 6, T)
            lx = np.where(M.any(0))[0]
            s.L.append(dict(ch=c, m=M, tail=T, I=I, kind=kind, x0=lx.min(), x1=lx.max(), cx=(lx.min() + lx.max()) // 2))
        s.n = len(s.L)
        # ---- zacieki: tylko z dolnych krawędzi przy linii bazowej, z dala od ogonków
        rs = np.random.RandomState(seed)
        allm = np.any([l['m'] for l in s.L], 0); tailx = np.any([l['tail'] for l in s.L], 0).any(0)
        tailx = dil(tailx[None, :], 5)[0]
        cand = []
        for x in range(2, s.RW - 3):
            col = np.where(allm[:, x])[0]
            if not len(col) or tailx[x]: continue
            yb = col.max()
            if yb < s.base - 3 or not allm[yb, x + 1] or allm[yb + 1:, x - 1:x + 3].any(): continue
            cand.append((x, yb))
        rs.shuffle(cand); s.drips = []
        for x, yb in cand:
            if all(abs(x - d['x']) >= 15 for d in s.drips) and len(s.drips) < ndrips:
                li = [i for i, l in enumerate(s.L) if l['x0'] <= x <= l['x1']][0]
                s.drips.append(dict(x=x, yb=yb + 1, ln=int(rs.randint(4, 11)), li=li))
        s.drips.sort(key=lambda d: d['x'])
        for i, d in enumerate(s.drips): d['ln'] = max(d['ln'], 4) if i % 2 else min(10, d['ln'] + 3)
        em = [d for d in s.drips if d['ln'] >= 5]
        em = [em[i] for i in np.linspace(0, len(em) - 1, 4).round().astype(int)] if len(em) >= 4 else em
        for d, ph in zip(em, (4, 13, 8, 18)): d['phase'] = ph
        s.FLOOR = 178 - s.RY

    # stan zacieku -> maska
    def drip_mask(s, dm, d, ln, bulb=1):
        x, yb = d['x'], d['yb']
        if ln <= 0: return
        dm[yb:yb + ln, x:x + 2] = True
        if ln >= 3 and bulb >= 1:
            dm[yb + ln - 1:yb + ln + 2, x - 1:x + 3] = True; dm[yb + ln + 2, x:x + 2] = True
        if bulb >= 2: dm[yb + ln + 1:yb + ln + 3, x - 1:x + 3] = True; dm[yb + ln + 3, x:x + 2] = True
        if bulb >= 3: dm[yb + ln + 3, x - 1:x + 3] = True; dm[yb + ln + 4, x:x + 2] = True

    def render(s, states, drip_len, bulbs=None, glint=None):
        """states: {i: (dy, shift)} liter osadzonych; drip_len: lista długości; -> RGBA regionu."""
        M = np.zeros((s.RH, s.RW), bool); RGB = np.zeros((s.RH, s.RW, 3), np.uint8)
        for i, (dy, sh) in states.items():
            l = s.L[i]
            mm = shift2(l['m'], 0, dy)
            rgb = colorize(shift2(l['I'], 0, dy), shift2(l['kind'], 0, dy), RED_BANDS, '#ffd8c8', '#2e0f13', sh)
            M |= mm; RGB[mm] = rgb[mm]
        if glint is not None:
            yy, xx = np.mgrid[0:s.RH, 0:s.RW]
            sdist = np.abs(xx + (yy - s.base + 14) * 0.6 - glint)
            cols = np.array([hexc(c) for c in RED_BANDS], np.uint8)
            g1 = M & (sdist < 6); g0 = M & (sdist < 2)
            Iall = np.zeros((s.RH, s.RW), int)
            for i in states: Iall[s.L[i]['m']] = s.L[i]['I'][s.L[i]['m']]
            RGB[g1] = cols[np.clip(Iall - 2, 0, 5)][g1]; RGB[g0] = (255, 232, 216)
        dm = np.zeros_like(M)
        for k, d in enumerate(s.drips):
            if d['li'] in states: s.drip_mask(dm, d, drip_len[k], 1 if bulbs is None else bulbs[k])
        dm &= ~M
        res = outline(M | dm, RGB, '#8c181b', 2, 3)
        res[dm, :3] = hexc('#b01d1d'); res[dm & ~np.roll(dm, 1, 1), :3] = hexc('#d6453c')
        return res

    def sprite(s, i, flat=None, shift=0):
        """Pojedyncza litera z własnym obrysem (do klatek wbijania)."""
        l = s.L[i]
        rgb = colorize(l['I'], l['kind'], RED_BANDS, '#ffd8c8', '#2e0f13', shift)
        if flat is not None: rgb[:] = hexc(flat)
        return outline(l['m'], rgb, '#d6453c' if flat else '#8c181b', 2, 0)

    # ---------------- wejście
    def make_in(s, lang):
        NIN = 50
        hits = [3 + 2 * i for i in range(s.n)]; hits[-1] += 3          # ostatnia litera z zawieszeniem
        s.hits = hits; P = Parts(); rs = np.random.RandomState(21); fr = []
        for f in range(NIN):
            states = {}; flying = []
            for i, h in enumerate(hits):
                r = f - h
                if r >= 0:
                    dy = {0: 2, 1: 1, 2: -1}.get(r, 0); sh = {0: 2, 1: 1}.get(r, 0)
                    states[i] = [dy, sh]
                elif r >= -2: flying.append((i, r))
            for i, h in enumerate(hits):                               # sąsiad podskakuje od uderzenia
                if f == h and i > 0 and (i - 1) in states: states[i - 1][0] += 1
            last = f - hits[-1]
            if 0 <= last <= 2:
                for i in states: states[i][1] = max(states[i][1], 3 - last if last < 2 else 1)
            dl = []
            for d in s.drips:
                u = (f - hits[d['li']] - 4) / 20.0
                dl.append(int(round(d['ln'] * (1 - (1 - min(1, max(0, u))) ** 2))))
            a = s.render({i: tuple(v) for i, v in states.items()}, dl)
            lay = img(a)
            for i, r in flying:                                        # litera nadlatuje „z kamery"
                l = s.L[i]
                if r == -2:
                    sp = img(s.sprite(i, flat='#ffd8c8'))
                    bb = (l['x0'] - 4, s.cap[0] - 4, l['x1'] + 5, s.base + 12)
                    c = sp.crop(bb); c = c.resize((c.width * 2, c.height * 2), Image.NEAREST)
                    paste(lay, c, l['cx'] - c.width // 2, (s.cap[0] + s.base) // 2 - c.height // 2 - 7)
                else:
                    paste(lay, img(shift2(s.sprite(i, shift=3), 0, -5)), 0, 0)
            a = np.asarray(lay).copy()
            for i, h in enumerate(hits):
                l = s.L[i]; big = i == s.n - 1
                if f == h:
                    for _ in range(80 if big else 20):
                        x = rs.uniform(s.L[0]['x0'], l['x1']) if big and rs.rand() < 0.7 else rs.uniform(l['x0'], l['x1'])
                        an = math.radians(rs.uniform(-165, -15)); v = rs.uniform(50, 190 if big else 150)
                        P.add(x, s.base + rs.uniform(-10, 2), math.cos(an) * v, math.sin(an) * v * 0.9, rs.randint(7, 16),
                              [BLOODC[rs.randint(0, 3)]] * 3 + [BLOODC[2]], size=(3 if big and rs.rand() < 0.3 else 2) if rs.rand() < 0.5 else 1, trail=hexc('#6e1719'))
                    y = s.base + 5                                      # linia uderzenia pod literą
                    x0, x1 = (s.L[0]['x0'] - 8, l['x1'] + 8) if big else (l['x0'] - 5, l['x1'] + 6)
                    a[y, max(0, x0):x1] = (255, 232, 216, 255)
                elif f == h + 1:
                    y = s.base + 5; x0, x1 = (s.L[0]['x0'] - 14, l['x1'] + 14) if big else (l['x0'] - 9, l['x1'] + 10)
                    a[y, max(0, x0):x0 + 7] = hexc('#d6453c') + (255,); a[y, x1 - 7:x1] = hexc('#d6453c') + (255,)
            P.draw(a); P.step(1 / 30.0)
            fr.append(a)
        s.final = s.render({i: (0, 0) for i in range(s.n)}, [d['ln'] for d in s.drips])
        assert not P.p and (fr[-1] == s.final).all(), 'koniec wejścia musi równać się klatce 0 pętli'
        save_tape('napis_in_' + lang, fr, 30, (s.RX, s.RY), hit=hits[-1],
                  note='litery wbijają się po kolei (uderzenia w klatkach %s), rozbryzgi, rosnące zacieki' % hits)
        save_static('napis_' + lang, s.final, (s.RX, s.RY), 'napis w spoczynku (wariant „ogranicz ruch")')
        return fr

    # ---------------- pętla
    def make_loop(s, lang, N=30):
        fr = []; st = {i: (0, 0) for i in range(s.n)}
        for k in range(N):
            bulbs = []; drops = []
            for d in s.drips:
                b = 1
                if 'phase' in d:
                    r = k - d['phase']
                    if r in (-3,): b = 2
                    elif r in (-2, -1): b = 3
                    elif 0 <= r <= 2: b = 0
                    if r >= 0:
                        y = d['yb'] + d['ln'] + 2 + 0.5 * 330 * (r / 15.0) ** 2
                        drops.append((d['x'], y, r))
                bulbs.append(b)
            g = None
            if 19 <= k <= 28: g = -20 + (k - 19) / 9.0 * (s.RW + 40)
            a = s.render(st, [d['ln'] for d in s.drips], bulbs, g)
            for x, y, r in drops:
                if y < s.FLOOR - 3:
                    y = int(y); ln = 3 if r < 3 else 5
                    a[y - 1:y + ln + 1, x - 1:x + 3] = DARK + (255,)
                    a[y:y + ln, x:x + 2] = hexc('#b01d1d') + (255,); a[y + ln - 2:y + ln, x:x + 2] = hexc('#d6453c') + (255,)
                    if ln == 5: a[y, x:x + 2] = hexc('#6e1719') + (255,)
                else:                                                   # rozprysk na dolnym pręcie
                    t0 = math.sqrt((s.FLOOR - 3 - d_y0(s, x)) * 2 / 330.0) * 15
                    q = int(r - t0)
                    if 0 <= q <= 3:
                        for sx_, sy_ in (((-2, -1), (3, -1), (0, 0), (1, 0)), ((-4, -3), (5, -3), (-1, -1), (2, -1)), ((-5, -3), (6, -3), (-3, 0), (4, 0)), ((-6, -1), (7, -1)))[q]:
                            a[s.FLOOR + sy_, x + sx_] = hexc('#d6453c' if q < 2 else '#8c181b') + (255,)
            fr.append(a)
        assert (fr[0] == s.final).all()
        save_tape('napis_loop_' + lang, fr, 15, (s.RX, s.RY), loop=True,
                  note='krople odrywają się z zacieków i rozpryskują na dolnym pręcie, połysk przebiega po literach (klatki 19–28)')
        return fr

    # ---------------- wyjście
    def make_out(s, lang, N=15):
        A = s.final; rs = np.random.RandomState(5); fr = []
        nz = rs.rand(s.RW // 2 + 2); nz = np.convolve(nz, np.ones(5) / 5, 'same') * 0.7 + rs.rand(len(nz)) * 0.3
        delay = 2 + nz * 5
        for f in range(N):
            if f < 2:
                a = s.render({i: (0, 3 - f) for i in range(s.n)}, [d['ln'] for d in s.drips])
                fr.append(a); continue
            a = np.zeros_like(A)
            for x in range(s.RW):
                t = f - delay[x // 2]
                col = A[:, x]
                if t <= 0: a[:, x] = col; continue
                off = int(0.9 * t * t)
                cut = int(t * 7)                                         # góra litery „zjada się", dół spływa
                src = col.copy(); ys = np.where(src[:, 3] > 0)[0]
                if not len(ys): continue
                top = ys.min() + cut
                src[:top] = 0
                body = (src[:, 3] == 255) & (src[:, :3].sum(1) > 120)
                src[body, :3] = hexc('#b01d1d') if (x // 2) % 2 else hexc('#8c181b')
                moved = np.zeros_like(src)
                if off < s.RH: moved[off:] = src[:s.RH - off]
                a[:, x] = moved
                if top < s.RH and (x // 2) % 3 == 0:                     # smuga krwi za spływającą kolumną
                    y0_, y1_ = min(s.RH, top), min(s.RH, top + off)
                    seg = a[y0_:y1_, x]; seg[seg[:, 3] == 0] = hexc('#6e1719') + (255,)
            if f >= N - 4:
                yy, xx = np.mgrid[0:s.RH, 0:s.RW]
                a[((xx + yy) % 2 == 0) | (f >= N - 2) & ((xx % 2 == 0) | (yy % 2 == 0))] = 0
            if f == N - 1: a[:] = 0
            fr.append(a)
        save_tape('napis_out_' + lang, fr, 30, (s.RX, s.RY), hit=0, note='błysk, potem litery spływają krwią w dół; ostatnia klatka pusta')
        return fr


def d_y0(s, x):
    d = [q for q in s.drips if q['x'] == x][0]
    return d['yb'] + d['ln'] + 2


class Sub:
    """Podtytuł (kość) z rombami i strzałkami w stronę wajchy."""
    RX, RY, RW, RH = 96, 146, 288, 36
    PULSE = ['#6e1719', '#8c181b', '#b01d1d', '#d6453c']
    def __init__(s, txt, unit=2.5, gap=1.4):
        TXT.TAIL_NIB = 0.8
        ms, tails, by = letter_masks(txt, unit, gap=gap, nib=(1.12, 0.52))
        m = np.any(ms, 0); t = np.any(tails, 0); ys, xs = np.where(m)
        cap_h = int(round(6 * unit))
        ox = (CX - s.RX) - (xs.min() + xs.max() + 1) // 2; oy = (157 - s.RY) - (by - cap_h)
        pad = lambda q: shift2(np.pad(q, ((0, 100), (0, 300))), ox, oy)[:s.RH, :s.RW]
        s.m = pad(m); s.tail = pad(t); s.cap = (by - cap_h + oy, by + oy)
        s.I, s.kind = fill_maps(s.m, s.cap, 6, s.tail, 3)
        s.w = xs.max() - xs.min() + 1
        s.cy = (s.cap[0] + s.cap[1]) // 2
        s.dx = s.w // 2 + 12                                           # romby
    def render(s, p=0, chev=-1, reveal=None):
        rgb = colorize(s.I, s.kind, BONE_BANDS, '#ffffff', '#5d4a52', 1 if p >= 3 else 0)
        m = s.m
        if reveal is not None:
            xx = np.abs(np.arange(s.RW) - (CX - s.RX))[None, :].repeat(s.RH, 0)
            m = s.m & (xx <= reveal); rgb[(xx > reveal - 7) & m] = (255, 255, 255)
        a = outline(m, rgb, s.PULSE[p], 2, 2, halo='#6e1719' if p >= 3 else None)
        if reveal is not None and reveal < s.dx + 6: return a
        c = CX - s.RX
        for sg in (-1, 1):                                              # romby z żelaza, żarzą się w pulsie
            x = c + sg * s.dx
            for r_, col in ((6, DARK), (5, hexc(s.PULSE[p])), (4, DARK), (3, hexc('#353441') if p < 2 else hexc(s.PULSE[p]))):
                for dy in range(-r_, r_ + 1):
                    a[s.cy + dy, x - (r_ - abs(dy)):x + (r_ - abs(dy)) + 1] = col + (255,)
            if p < 2: a[s.cy - 2, x - 1:x + 1] = hexc('#77758a') + (255,)
            else: a[s.cy - 1:s.cy + 1, x - 1:x + 1] = (255, 216, 200, 255)
            for j in range(3):                                          # strzałki »»» w stronę wajchy
                xc = c + sg * (s.dx + 12 + 7 * j) + (0 if sg > 0 else -3)
                jj = j if sg > 0 else 2 - j
                on = (chev == jj) if sg > 0 else (chev == jj)
                col = hexc('#d6453c') if on else hexc('#6e1719')
                for dy in range(-3, 4):
                    xq = xc + (3 - abs(dy))
                    a[s.cy + dy, xq - 2:xq + 2] = DARK + (255,)
                for dy in range(-2, 3):
                    xq = xc + (3 - abs(dy)); a[s.cy + dy, xq - 1:xq + 1] = col + (255,)
                    if on and dy == 0: a[s.cy, xq] = (255, 216, 200, 255)
        return a
    def make(s, lang):
        fin_ = s.render(0)
        fr = [s.render(0, reveal=r) for r in (4, 24, 52, 84, 118)] + [fin_]
        save_tape('podtytul_in_' + lang, fr, 30, (s.RX, s.RY), note='odsłonięcie od środka z białą krawędzią; wyjście = od tyłu')
        seq = [0, 0, 1, 2, 3, 3, 2, 1, 0, 0, 0, 0, 0, 0, 0]
        ch = [-1, -1, -1, -1, -1, -1, -1, 0, 0, 1, 1, 2, 2, -1, -1]
        lp = [s.render(seq[k % 15], ch[k % 15]) for k in range(30)]
        assert (lp[0] == fin_).all()
        save_tape('podtytul_loop_' + lang, lp, 15, (s.RX, s.RY), loop=True, hit=4,
                  note='puls obwódki i rombów co 1 s (szczyt w klatkach 4–5 i 19–20), po nim strzałki biegną w prawo, ku wajsze')
        save_static('podtytul_' + lang, fin_, (s.RX, s.RY), 'podtytuł w spoczynku')
        return fr, lp


# ------------------------------------------------------------------ ornamenty z mapą czasu
class TIron:
    S = 4
    def __init__(s): s.ops = []
    def stroke(s, pts):
        for (x0, y0, r0, t0), (x1, y1, r1, t1) in zip(pts, pts[1:]):
            n = int(max(abs(x1 - x0), abs(y1 - y0)) * s.S / 2) + 2
            for i in range(n + 1):
                u = i / n
                s.ops.append((t0 + (t1 - t0) * u, 'c', (x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, r0 + (r1 - r0) * u)))
    def spiral(s, cx, cy, r0, r1, a0, turns, w0, w1, t0, tk=0.75, n=90):
        pts = []; ln = 0; prev = None
        for i in range(n + 1):
            u = i / n; r = r0 + (r1 - r0) * u; a = a0 + turns * 2 * math.pi * u
            p = (cx + r * math.cos(a), cy + r * math.sin(a))
            if prev: ln += math.hypot(p[0] - prev[0], p[1] - prev[1])
            prev = p; pts.append(p + (w0 + (w1 - w0) * u, t0 + ln * tk))
        s.stroke(pts); return pts[-1][3]
    def poly(s, pts, t): s.ops.append((t, 'p', pts))
    def thorn(s, x, y, ang, ln, w, t0, steps=6):
        a = math.radians(ang); dx, dy = math.cos(a), math.sin(a)
        for j in range(steps, 0, -1):
            f = j / steps
            s.poly([(x - dy * w, y + dx * w), (x + dy * w, y - dx * w), (x + dx * ln * f, y + dy * ln * f)], t0 + ln * f * 1.5)
    def render(s):
        T = np.full((LH * s.S, LW * s.S), 1e6, np.float32)
        for t, kind, d in sorted(s.ops, key=lambda o: -o[0]):
            if kind == 'c': cv2.circle(T, (int(d[0] * s.S), int(d[1] * s.S)), max(1, int(d[2] * s.S)), float(t), -1)
            else: cv2.fillPoly(T, [np.array([(x * s.S, y * s.S) for x, y in d], np.int32)], float(t))
        return T


def build_ornament(sx_lp, cy):
    """Zwraca (T, Tex): mapy czasu dotarcia żelaza (nadpróbkowane) – podstawowa i z wydłużonymi cierniami."""
    irs = []
    for extra in (0, 3.5):
        ir = TIron()
        def thorn(x, y, ang, ln, w, t0): ir.thorn(x, y, ang, ln + extra, w, t0)
        for sg in (-1, 1):
            ax = CX + sg * (sx_lp + 23); ay = cy; tb = 128; ln = 44
            ir.stroke([(ax, ay, 2.4, tb), (ax + sg * ln * 0.6, ay, 1.8, tb + ln * 0.6), (ax + sg * ln, ay, 0.8, tb + ln)])
            thorn(ax + sg * ln, ay, 0 if sg > 0 else 180, 9, 2.0, tb + ln)
            for vs in (-1, 1):
                a0 = math.pi / 2 * vs
                ir.spiral(ax + sg * 18, ay - vs * 13, 12.5, 3.2, -a0, -sg * vs * 1.05, 2.2, 0.9, tb + 18)
                ir.spiral(ax + sg * 36, ay - vs * 7.5, 7, 2.2, -a0, -sg * vs * 1.0, 1.7, 0.8, tb + 36)
                thorn(ax + sg * 27, ay, -90 * vs, 5, 1.3, tb + 27)
                thorn(ax + sg * 18, ay - vs * 25, -90 * vs, 7, 1.6, tb + 30)
                thorn(ax + sg * 8, ay - vs * 13, (180 if sg > 0 else 0), 5, 1.4, tb + 24)
            for y, vs in ((98, -1), (180, 1)):
                L = 168
                ir.stroke([(CX, y, 1.5, 0), (CX + sg * L * 0.7, y, 1.2, L * 0.7), (CX + sg * L, y, 0.5, L)])
                for i, d in enumerate(range(34, L - 8, 13)):
                    thorn(CX + sg * d, y, 90 * (1 if i % 2 else -1) + sg * 18, 5 if i % 2 else 6, 1.3, d)
                te = ir.spiral(CX + sg * 13, y + vs * 10, 10, 2.8, -vs * math.pi / 2, sg * vs * 1.0, 1.9, 0.8, 13)
                thorn(CX + sg * 13, y + vs * 20, 90 * vs, 6, 1.5, 30)
                ir.poly([(CX - 4, y), (CX, y - 5), (CX + 4, y), (CX, y + 5)], 0)
        irs.append(ir.render())
    return irs


def ds_mask(B):
    S = TIron.S
    return B.reshape(LH, S, LW, S).mean((1, 3)) > 0.5


def iron_frame(m, heat=None, wave=None):
    """m bool lp; heat = (g - T) dla żaru świeżo wyrosłego żelaza; wave = odległość od fali żaru w pętli."""
    res = np.zeros((LH, LW, 4), np.uint8)
    o1 = dil(m, 1, K4); o2 = dil(o1, 1, K4)
    res[shift2(o2, 2, 2)] = DARK + (140,)
    res[o2] = hexc('#8c181b') + (255,); res[o1] = DARK + (255,)
    res[m] = (0x35, 0x34, 0x41, 255)
    top = m & (~np.roll(m, 1, 0) | ~np.roll(m, 1, 1))
    bot = m & (~np.roll(m, -1, 0) | ~np.roll(m, -1, 1)) & ~top
    res[bot, :3] = hexc('#1b1a1d'); res[top, :3] = hexc('#77758a')
    if heat is not None:
        for lim, c in ((34, FIRE5[5]), (24, FIRE5[4]), (16, FIRE5[3]), (10, FIRE5[2]), (6, FIRE5[1]), (3, FIRE5[0])):
            sel = m & (heat < lim)
            res[sel, :3] = c
            if lim == 24:
                hot = dil(sel, 2, K4) & o2 & ~o1; res[hot, :3] = hexc('#f0806a')
            if lim == 34: res[sel & top, :3] = hexc('#d6453c')
    if wave is not None:
        w1 = m & (wave >= 0) & (wave < 16)
        res[w1 & top, :3] = hexc('#f0806a'); res[w1 & ~top & ~bot, :3] = hexc('#6e1719')
        w0 = m & (wave >= 0) & (wave < 5); res[w0 & top, :3] = (255, 216, 200); res[w0 & ~top & ~bot, :3] = hexc('#b01d1d')
        hot = dil(w1, 2, K4) & o2 & ~o1; res[hot, :3] = hexc('#d6453c')
    return res


def make_ornament(sx_lp, cy):
    T, Tex = build_ornament(sx_lp, cy)
    S = TIron.S
    Tl = T.reshape(LH, S, LW, S).min((1, 3)); Texl = Tex.reshape(LH, S, LW, S).min((1, 3))
    full = ds_mask(T < 1e5); fullex = ds_mask(Tex < 1e5)
    tmax = float(T[T < 1e5].max())
    ys, xs = np.where(dil(fullex, 4)); y0, y1 = ys.min() - 3, ys.max() + 6
    crops = {'l': (0, y0, CX, y1 - y0), 'r': (CX, y0, CX, y1 - y0)}
    NG = 22; NIN = 30
    fin_ = iron_frame(full)
    fr_in = []; P = Parts(); rs = np.random.RandomState(3)
    for k in range(NIN):
        if k <= NG:
            u = k / NG; g = tmax * (0.25 * u + 0.75 * (1 - (1 - u) ** 2)) + 2
        else: g = tmax + 2 + (k - NG) * 7
        m = ds_mask(T <= g)
        a = iron_frame(m, heat=np.where(m, g - Tl, 1e6))
        if k <= NG - 2:
            fy, fx = np.where(m & (g - Tl < 9))
            for j in rs.permutation(len(fy))[:10]:
                P.add(fx[j], fy[j], rs.uniform(-35, 35), rs.uniform(-70, 10), rs.randint(4, 9), [FIRE5[0], FIRE5[1], FIRE5[2], FIRE5[3], FIRE5[4]], g=260)
        P.draw(a); P.step(1 / 30.0)
        fr_in.append(a)
    assert (fr_in[-1] == fin_).all()
    fr_lp = []
    for k in range(30):
        if 1 <= k <= 20:
            w = -10 + (k - 1) / 19.0 * (tmax + 40)
            tw = ds_mask((Tex < 1e5) & (np.abs(w - 8 - Tex) < 18))
            a = iron_frame(full | (fullex & tw), wave=np.where(Texl < 1e5, w - Texl, -1))
        else: a = fin_
        fr_lp.append(a)
    out = {}
    for sd, (x, y, w, h) in crops.items():
        c = lambda fr: [f[y:y + h, x:x + w].copy() for f in fr]
        out[sd + '_in'] = save_tape('ornament_%s_in' % sd, c(fr_in), 30, (x, y), hit=NG,
                                    note='ciernie wyrastają od środka na bok, rozżarzony czubek stygnie; wyjście = od tyłu, 2× szybciej')
        out[sd + '_loop'] = save_tape('ornament_%s_loop' % sd, c(fr_lp), 15, (x, y), loop=True,
                                      note='fala żaru biegnie od środka (klatki 1–20), ciernie drgają (wysuwają się o 3 lp), reszta pętli spokojna')
        save_static('ornament_' + sd, fin_[y:y + h, x:x + w].copy(), (x, y), 'ornament w spoczynku')
    return out, crops


# ------------------------------------------------------------------ czaszka
SK_W, SK_H = 64, 80


class Skull:
    def __init__(s):
        im = np.asarray(skull_img(BONE, 1.0, eye=('#ff00fe', '#00ff01'))).copy()
        ey, ex = np.where((im[..., :3] == (0, 255, 1)).all(-1))
        mg = (im[..., :3] == (255, 0, 254)).all(-1) | (im[..., :3] == (0, 255, 1)).all(-1)
        im[mg, :3] = DARK
        s.eyes = sorted(zip(ex.tolist(), ey.tolist())); s.im = im
        s.h, s.w = im.shape[:2]
        s.ox = (SK_W - s.w) // 2; s.oy = SK_H - s.h - 4
        s.jaw_y = s.eyes[0][1] + 11
        s.center = (s.ox + s.w // 2, s.oy + s.h // 2)                  # środek czaszki w klatce
    def base(s, jaw=0):
        a = np.zeros((SK_H, SK_W, 4), np.uint8)
        im = s.im
        if jaw:
            top = im[:s.jaw_y]; bot = im[s.jaw_y:]
            gap = im[s.jaw_y - 1:s.jaw_y].copy()
            inner = (gap[..., 3] == 255) & ~((gap[..., :3] == hexc('#8c181b')).all(-1)) & (gap[..., :3].sum(-1) > 60)
            gap[inner, :3] = (0x1b, 0x0c, 0x10)
            im = np.concatenate([top] + [gap] * jaw + [bot], 0)
        hh = min(im.shape[0], SK_H - s.oy)
        a[s.oy:s.oy + hh, s.ox:s.ox + s.w] = im[:hh]
        return a
    def flames(s, a, hts, ph, glow=2, spark=None):
        """Płomyki z oczodołów: hts = wysokości (L,P), ph = faza 0..1 (okresowa)."""
        for (ex, ey), ht, sgn in zip(s.eyes, hts, (-1, 1)):
            X, Y = s.ox + ex, s.oy + ey
            if glow >= 1:
                a[Y - 1:Y + 2, X - 1:X + 2, :3] = FIRE5[4]; a[Y - 1:Y + 2, X - 1:X + 2, 3] = 255
                a[Y - 2, X, :3] = FIRE5[4]; a[Y, X - 2:X + 3, :3] = FIRE5[3]
                a[Y - 1:Y + 1, X, :3] = FIRE5[2]
            if glow >= 2: a[Y, X, :3] = FIRE5[0]; a[Y - 1, X, :3] = FIRE5[1]; a[Y, X - 1:X + 2, :3] = FIRE5[1]; a[Y, X, :3] = FIRE5[0]
            for k in range(int(ht)):
                u = k / max(1.0, ht)
                wob = math.sin(2 * math.pi * (ph * 2 + k * 0.13 + (0.3 if sgn > 0 else 0))) * (0.6 + 1.6 * u)
                xc = X + sgn * (1.5 * u * 3) + wob; y = Y - 3 - k
                hw = 2.4 * (1 - u) ** 0.8 + 0.3
                for lim, c in ((hw, FIRE5[4]), (hw - 0.9, FIRE5[3]), (hw - 1.7, FIRE5[1])):
                    if lim <= 0: continue
                    x0, x1 = int(round(xc - lim)), int(round(xc + lim)) + 1
                    if 0 <= y < SK_H and (c is not FIRE5[1] or u < 0.5): a[y, max(0, x0):min(SK_W, x1)] = c + (255,)
        return a
    def make(s):
        dark = s.base(0)
        N = 30
        def lp_frame(k):
            ph = k / N
            jaw = 1 if k in (16, 17, 20) else 0
            a = s.base(jaw)
            hts = (8 + 2.5 * math.sin(2 * math.pi * (3 * ph)) + 1.5 * math.sin(2 * math.pi * (5 * ph + 0.2)),
                   8 + 2.5 * math.sin(2 * math.pi * (3 * ph + 0.45)) + 1.5 * math.sin(2 * math.pi * (4 * ph + 0.7)))
            s.flames(a, hts, ph)
            for j, (ex, ey) in enumerate(s.eyes):                       # iskierki unoszące się z oczu (okresowo)
                for q in range(3):
                    t = (ph * 2 + q / 3.0 + j * 0.17) % 1.0
                    x = s.ox + ex + int(round((j * 2 - 1) * (3 + 6 * t) + 2 * math.sin(6.28 * (t + q))))
                    y = s.oy + ey - 10 - int(t * 22)
                    if 0 <= y < SK_H and t < 0.85: a[y, x] = (FIRE5[1] if t < 0.3 else FIRE5[3] if t < 0.6 else FIRE5[4]) + (255,)
            return a
        loop = [lp_frame(k) for k in range(N)]
        ig = [dark.copy(), dark.copy()]
        a = dark.copy()
        for ex, ey in s.eyes: a[s.oy + ey, s.ox + ex] = (255, 255, 255, 255)
        ig.append(a)
        a = s.base(2)
        for ex, ey in s.eyes:                                            # błysk-gwiazda w oczodołach
            X, Y = s.ox + ex, s.oy + ey
            a[Y - 5:Y + 6, X] = FIRE5[1] + (255,); a[Y, X - 5:X + 6] = FIRE5[1] + (255,)
            a[Y - 2:Y + 3, X - 2:X + 3] = FIRE5[0] + (255,); a[Y - 1:Y + 2, X - 1:X + 2] = (255, 255, 255, 255)
            for d in (-3, 3):
                a[Y + d, X + d] = FIRE5[2] + (255,); a[Y + d, X - d] = FIRE5[2] + (255,)
        ig.append(a)
        seq = [(2, 24), (2, 27), (1, 24), (0, 20), (1, 17), (1, 14), (0, 12), (0, 10)]
        for j, (jaw, ht) in enumerate(seq):
            a = s.base(jaw)
            s.flames(a, (ht, ht - 1), j / 12.0)
            ig.append(a)
        ig.append(loop[0])
        save_tape('czaszka_in', ig, 30, None, hit=3, note='zapłon oczu + kłapnięcie szczęką; klatka 0 = czaszka zgaszona (tą klatką czaszka wlatuje); ostatnia = klatka 0 pętli. Prawa czaszka: flip_h')
        save_tape('czaszka_loop', loop, 15, None, loop=True, note='żar i płomyki w oczodołach, iskierki, kłapnięcie w klatkach 16–20')
        save_static('czaszka', loop[0], (0, 0), 'czaszka z żarem (spoczynek); środek czaszki w klatce = %s' % (s.center,))
        return ig, loop, dark


def make_impact():
    """Iskry uderzenia czaszki (kość + żar)."""
    Wd = 72; P = Parts(); rs = np.random.RandomState(9); fr = []
    cols_b = [hexc('#f3d8d8'), hexc('#d8b5b5'), hexc('#b18b8b'), hexc('#5d4a52')]
    for i in range(26):
        an = rs.uniform(0, 2 * math.pi); v = rs.uniform(50, 200)
        P.add(36, 36, math.cos(an) * v, math.sin(an) * v - 30, rs.randint(5, 11), cols_b if rs.rand() < 0.5 else FIRE5[:5], size=2 if rs.rand() < 0.3 else 1, g=380)
    for f in range(10):
        a = np.zeros((Wd, Wd, 4), np.uint8)
        if f < 3:
            r = [5, 10, 14][f]; c = [(255, 255, 255), FIRE5[1], FIRE5[3]][f]
            for an in range(0, 360, 45):
                for q in range(r // 2 if f else 0, r):
                    x = int(round(36 + math.cos(math.radians(an)) * q)); y = int(round(36 + math.sin(math.radians(an)) * q))
                    a[y, x] = c + (255,)
            if f == 0: a[33:40, 33:40] = (255, 255, 255, 255)
        P.draw(a); P.step(1 / 30.0)
        fr.append(a)
    fr[-1][:] = 0
    save_tape('uderzenie', fr, 30, None, hit=0, note='iskry w chwili osadzenia czaszki; środek klatki = punkt uderzenia')
    return fr


# ------------------------------------------------------------------ podgląd w klatce gry
GS = 519 / 869
PX0 = 1920 - 519


def game_bg():
    sl = json.load(open(REPO + '/assets/ui/side_panel/v6/side-panel-slots.json'))
    frame = Image.open(ART + '/frame_end.png')
    f = frame.convert('RGBA')
    pan = Image.open(ART + '/best/side-panel-frame.png').convert('RGBA')
    hud = frame.crop((PX0, 0, 1920, 1080)).convert('RGBA')
    f.alpha_composite(pan, (PX0, 0))
    ha = np.asarray(hud).astype(int); pa = np.asarray(f.crop((PX0, 0, 1920, 1080))).copy()
    for (x, y, w, h) in ([150, 610, 225, 70], [113, 763, 300, 60]):
        reg = ha[y:y + h, x:x + w]; m = reg[..., :3].sum(-1) > 330
        pa[y:y + h, x:x + w][m] = reg[m]
    f.paste(Image.fromarray(pa.astype(np.uint8), 'RGBA'), (PX0, 0))
    for i in (0, 2, 4, 6, 8)[:0]: pass
    for i, k in enumerate(['skull'] * 0):
        pass
    for n, k in (('side-panel-lever.png', 'lever_rod'), ('side-panel-lever-knob.png', 'lever_knob')):
        f.alpha_composite(Image.open(ART + '/best/' + n), (PX0 + sl[k][0], sl[k][1]))
    return f


def preview(lang, tp, geo, out_mp4, sheet=None):
    """Składa taśmy + ruchy „silnikowe" dokładnie wg README (30 fps)."""
    bg = game_bg(); panel = bg.crop((PX0, 0, 1920, 1080))
    E = 150; NF = E + 15 + 12
    sk = geo['skull']; tmp = HERE + '/_frames_' + lang
    shutil.rmtree(tmp, ignore_errors=True); os.makedirs(tmp)
    hits = geo['hits_' + lang]
    def tape(name, i): return img(tp[name][max(0, min(len(tp[name]) - 1, int(i)))])
    def loop(name, F0, F): return img(tp[name][((F - F0) // 2) % len(tp[name])])
    keys = []
    for F in range(NF):
        C = Image.new('RGBA', (LW, LH), (0, 0, 0, 0))
        x_ = F - E                                                       # klatka wyjścia
        # --- wstrząs (silnik): po każdym uderzeniu litery, mocniej po ostatnim i po czaszkach
        shx = shy = 0
        for i, h in enumerate(hits):
            r = F - (36 + h)
            amp = 3 if i == len(hits) - 1 else 1
            if 0 <= r < (6 if amp == 3 else 2): shy += [amp, -amp + 1, amp - 1, -1, 1, 0][r] if amp == 3 else [1, 0][r]; shx += [0, 2, -2, 1, -1, 0][r] if amp == 3 else 0
        r = F - 31
        if 0 <= r < 4: shx += [2, -2, 1, 0][r]
        # --- pas
        if x_ < 7: bi = F
        else: bi = 7 - (x_ - 7)
        if bi >= 0: paste(C, tape('pas_in', bi), BAND_CROP[0], BAND_CROP[1])
        L = Image.new('RGBA', (LW, LH), (0, 0, 0, 0))
        # --- ornamenty
        for sd in 'lr':
            cx, cy, cw, ch = geo['orn'][sd]
            if x_ >= 0:
                oi = 22 - x_ * 2
                if oi >= 0: paste(L, tape('ornament_%s_in' % sd, oi), cx, cy)
            elif F >= 5:
                if F - 5 < 30: paste(L, tape('ornament_%s_in' % sd, F - 5), cx, cy)
                else: paste(L, loop('ornament_%s_loop' % sd, 35, F), cx, cy)
        # --- czaszki
        for sg in (-1, 1):
            tx = CX + sg * geo['sx']; ty = geo['cy']
            def pos(F):
                if F < 24: return None
                if F <= 31:
                    u = (F - 24) / 7.0
                    return tx - sg * 130 * (1 - u * u), ty - 26 * (1 - u) ** 2
                if F < E + 2: return tx - sg * {32: -5, 33: -2, 34: 1}.get(F, 0), ty
                t = F - E - 2
                return tx + 3.2 * t * t + (0 if sg > 0 else 0) - (6 if t == 0 else 0), ty - 10 * math.sin(min(1, t / 9.0) * math.pi)
            p = pos(F)
            if p is None: continue
            if F < 33: fr_ = tape('czaszka_in', 0)
            elif F < 33 + 14 - 1: fr_ = tape('czaszka_in', F - 33)
            else: fr_ = loop('czaszka_loop', 46, F)
            if sg > 0: fr_ = fr_.transpose(Image.FLIP_LEFT_RIGHT)
            ccx = sk.center[0] if sg < 0 else SK_W - sk.center[0]
            moving = F <= 31 or F >= E + 3
            if moving:                                                   # smuga: 2 duchy
                for back, al in ((2, 70), (1, 130)):
                    q = pos(F - back)
                    if q is None: continue
                    g = fr_.copy(); g.putalpha(g.getchannel('A').point(lambda v: al if v else 0))
                    paste(L, g, round(q[0]) - ccx, round(q[1]) - sk.center[1])
            paste(L, fr_, round(p[0]) - ccx, round(p[1]) - sk.center[1])
            if 31 <= F < 41: paste(L, tape('uderzenie', F - 31), tx + sg * 18 - 36, ty - 36 + 4)
        # --- napis
        tx0, ty0 = Title.RX, Title.RY
        if x_ >= 0: paste(L, tape('napis_out_' + lang, x_), tx0, ty0)
        elif F >= 36:
            if F - 36 < 50: paste(L, tape('napis_in_' + lang, F - 36), tx0, ty0)
            else: paste(L, loop('napis_loop_' + lang, 86, F), tx0, ty0)
        # --- podtytuł
        if x_ >= 0:
            if 5 - x_ >= 0: paste(L, tape('podtytul_in_' + lang, 5 - x_), Sub.RX, Sub.RY)
        elif F >= 60:
            if F - 60 < 6: paste(L, tape('podtytul_in_' + lang, F - 60), Sub.RX, Sub.RY)
            else: paste(L, loop('podtytul_loop_' + lang, 66, F), Sub.RX, Sub.RY)
        paste(C, L, shx, shy)
        # --- ekran
        fr = bg.copy()
        da = 90 * min(1, F / 8.0) if x_ < 5 else 90 * max(0, 1 - (x_ - 5) / 10.0)
        fr.alpha_composite(Image.new('RGBA', (PX0, 1080), DARK + (int(da),)), (0, 0))
        paste(fr, C.resize((LW * K, LH * K), Image.NEAREST), SCR_X, SCR_Y)
        fr.paste(panel, (PX0, 0))
        fr.convert('RGB').save('%s/%04d.png' % (tmp, F), compress_level=1)
        if sheet is not None and F in sheet: keys.append((F, fr.convert('RGB')))
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-framerate', '30', '-i', tmp + '/%04d.png', '-c:v', 'libx264', '-pix_fmt', 'yuv420p',
                    '-crf', '14', out_mp4], check=True)
    shutil.rmtree(tmp)
    return keys


def contact(keys, path):
    from PIL import ImageDraw, ImageFont
    f = ImageFont.truetype(FONT, 16)
    cw, chh = 640, 360; cols = 4; rows = int(math.ceil(len(keys) / cols))
    sh = Image.new('RGB', (cols * cw, rows * (chh + 26)), (0x1b, 0x1a, 0x1d)); d = ImageDraw.Draw(sh)
    for i, (F, im) in enumerate(keys):
        x, y = (i % cols) * cw, (i // cols) * (chh + 26)
        sh.paste(im.resize((cw, chh), Image.LANCZOS), (x, y))
        d.text((x + 8, y + chh + 4), 'KLATKA %d · %.2f S' % (F, F / 30.0), font=f, fill=(0xf3, 0xd8, 0xd8))
    sh.save(path)


def write_readme(info):
    rows = []
    for k, m in META.items():
        if 'mb' not in m: continue
        an = 'ruchomy (silnik)' if not m['anchor_px'] else '(%d, %d)' % tuple(m['anchor_px'])
        rows.append('| `%s` | %d×%d (×3 → %d×%d) | %d | %d | %d×%d | %s | %s | %.2f s | %s | %.1f MB | %s |' % (
            m['file'], m['frame'][0], m['frame'][1], m['frame_px'][0], m['frame_px'][1], m['frames'], m['fps'], m['grid'][0], m['grid'][1], an,
            '–' if m['hit_frame'] is None else m['hit_frame'], m['dur'], 'tak' if m['loop'] else 'nie', m['mb'], m['note']))
    st = ['| `%s` | %d×%d | (%d, %d) | %s |' % (m['file'], m['frame'][0], m['frame'][1], m['anchor_px'][0], m['anchor_px'][1], m['note']) for k, m in META.items() if 'mb' not in m]
    sk = info['skull_center_lp']; P = lambda p: '(%d, %d)' % (p[0] * K + SCR_X, p[1] * K + SCR_Y)
    tpl = open(HERE + '/README.tpl.md').read()
    tpl = tpl.replace('{{TASMY}}', '\n'.join(rows)).replace('{{STATYCZNE}}', '\n'.join(st))
    tpl = tpl.replace('{{SKULL_L}}', P(sk['l'])).replace('{{SKULL_R}}', P(sk['r'])).replace('{{SKULL_C}}', str(tuple(info['skull_center_in_frame'])))
    tpl = tpl.replace('{{HITS_PL}}', str(info['hits']['pl'])).replace('{{HITS_EN}}', str(info['hits']['en']))
    open(HERE + '/README.md', 'w').write(tpl)


def main():
    for d in (TAPES, STAT):
        shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
    tp = {}; geo = {}
    tp['pas_in'] = make_band()
    T = {'pl': Title('SĄD CZASZEK', gap=1.4, seed=4), 'en': Title('SKULL TRIAL', gap=1.75, seed=6)}
    S = {'pl': Sub('CIĄGNIJ WAJCHĘ'), 'en': Sub('PULL THE LEVER')}
    geo['sx'] = T['pl'].width // 2 + 24; geo['cy'] = 124
    for lg in ('pl', 'en'):
        tp['napis_in_' + lg] = T[lg].make_in(lg); tp['napis_loop_' + lg] = T[lg].make_loop(lg); tp['napis_out_' + lg] = T[lg].make_out(lg)
        tp['podtytul_in_' + lg], tp['podtytul_loop_' + lg] = S[lg].make(lg)
        geo['hits_' + lg] = T[lg].hits
    orn, crops = make_ornament(geo['sx'], geo['cy'])
    for k, v in orn.items(): tp['ornament_' + k] = v
    geo['orn'] = crops
    sk = Skull(); tp['czaszka_in'], tp['czaszka_loop'], _ = sk.make(); geo['skull'] = sk
    tp['uderzenie'] = make_impact()
    # złożenie statyczne (wariant „ogranicz ruch" / kontrola)
    for lg in ('pl', 'en'):
        C = Image.new('RGBA', (LW, LH), (0, 0, 0, 0))
        paste(C, img(tp['pas_in'][-1]), BAND_CROP[0], BAND_CROP[1])
        for sd in 'lr': paste(C, img(orn[sd + '_in'][-1]), crops[sd][0], crops[sd][1])
        for sg in (-1, 1):
            f = img(tp['czaszka_loop'][0]); ccx = sk.center[0]
            if sg > 0: f = f.transpose(Image.FLIP_LEFT_RIGHT); ccx = SK_W - ccx
            paste(C, f, CX + sg * geo['sx'] - ccx, geo['cy'] - sk.center[1])
        paste(C, img(T[lg].final), Title.RX, Title.RY); paste(C, img(tp['podtytul_loop_' + lg][0]), Sub.RX, Sub.RY)
        C.save('%s/zlozenie_%s.png' % (STAT, lg))
        b = Image.new('RGBA', (LW * K, LH * K), (38, 34, 44, 255)); b.alpha_composite(C.resize((LW * K, LH * K), Image.NEAREST))
        b.convert('RGB').save('%s/_kontrola_%s.png' % (HERE, lg))
    info = dict(canvas_lp=[LW, LH], scale=K, canvas_screen_px=[SCR_X, SCR_Y], skull_center_lp={'l': [CX - geo['sx'], geo['cy']], 'r': [CX + geo['sx'], geo['cy']]},
                skull_center_in_frame=list(sk.center), hits={lg: geo['hits_' + lg] for lg in ('pl', 'en')}, tapes=META)
    json.dump(info, open(HERE + '/tasmy.json', 'w'), indent=1, ensure_ascii=False, default=lambda o: int(o) if isinstance(o, np.integer) else list(o))
    if '--no-preview' not in sys.argv:
        ks = [2, 6, 14, 22, 29, 32, 37, 44, 52, 60, 62, 70, 100, 124, 152, 158]
        keys = preview('pl', tp, geo, HERE + '/preview.mp4', ks)
        contact(keys, HERE + '/sheet.png')
        preview('en', tp, geo, HERE + '/preview_en.mp4')
    write_readme(info)
    tot = sum(m['mb'] for k, m in META.items() if 'mb' in m)
    print('tasmy: %d, razem %.1f MB nieskompresowane' % (len([1 for m in META.values() if 'mb' in m]), tot))
    for k, m in META.items():
        if 'mb' in m: print('  %-20s %4dx%-4d x%-3d %2d fps  atlas %s  %.2f MB' % (k, m['frame'][0], m['frame'][1], m['frames'], m['fps'], m['atlas'], m['mb']))


if __name__ == '__main__':
    main()
