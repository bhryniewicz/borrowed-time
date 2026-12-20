"""Część B: efekty na maszynie (siatka 2 px gry, współrzędne panelu) i na scenie (siatka 3 px)."""
from fxlib import *
PANEL_X = 1401
SLOTS = __import__('json').load(open(REPO + '/assets/ui/side_panel/v6/side-panel-slots.json'))
CELLS = [SLOTS['reel_%d' % i] for i in range(9)]           # x,y,w,h w px panelu
WIN = (105, 236, 306, 338)                                  # okno bębnów z ramą (px panelu)
WC = (258.5, 405.0)                                         # środek okna
SPIRE = [(85, 45), (436, 45)]                               # czubki iglic (px panelu)
K2 = 2

# --- snop z iglicy: 128×176 lp, czubek iglicy w (64,150)
SH_W, SH_H, SH_TIP, N_SHEAF, HIT_SHEAF = 128, 176, (64, 150), 26, 4


def sheaf():
    fr = []; tx, ty = SH_TIP
    sp = Sparks(g=0.26, drag=0.975, seed=21)
    sp.burst(tx, ty, 95, HIT_SHEAF, sp=(3, 10.5), ang=(-128, -52), life=(10, 20), red=0.28, jit=3, trail=2)
    sp.burst(tx, ty, 26, HIT_SHEAF, sp=(5, 11), ang=(-112, -68), life=(12, 20), size=2, red=0.2, jit=2, trail=3)
    sp.burst(tx, ty, 30, HIT_SHEAF + 2, sp=(1, 3.5), ang=(-170, -10), life=(8, 14), red=0.5, jit=4, g=0.2)
    rk = [(-104, 9.5, 3), (-90, 11.5, 0), (-76, 9.5, 2), (-118, 7.5, 5), (-62, 7.5, 6)]   # „rakiety": kąt, prędkość, opóźnienie
    pop = Sparks(g=0.2, drag=0.94, seed=4)
    for (ang, v, d) in rk:
        a_ = math.radians(ang); T = 9
        ex = tx + math.cos(a_) * v * T * 0.82; ey = ty + math.sin(a_) * v * T * 0.82 + 0.5 * 0.12 * T * T
        pop.burst(ex, ey, 16, HIT_SHEAF + d + T, sp=(1, 3.6), ang=(0, 360), life=(5, 9), red=0.4, jit=0)
    for f in range(N_SHEAF):
        a = new(SH_W, SH_H)
        if f < HIT_SHEAF:                       # ładowanie: iskry zbiegają się do czubka, czubek jarzy się
            r = [2, 3, 5, 7][f]
            for k in range(8):
                an = k * math.pi / 4 + f * 0.5; d = (HIT_SHEAF - f) * 7
                line(a, tx + math.cos(an) * d, ty + math.sin(an) * d * 0.8, tx + math.cos(an) * (d - 4), ty + math.sin(an) * (d - 4) * 0.8, GOLD[2 if k % 2 else 3])
            plus(a, tx, ty, r, GOLD[2]); plus(a, tx, ty, r // 2, GOLD[1])
        k = f - HIT_SHEAF
        if k == 0:
            star(a, tx, ty, 22, GOLD[1]); line(a, tx, ty, tx, ty - 70, WHITE); line(a, tx - 1, ty, tx - 1, ty - 50, GOLD[1]); line(a, tx + 1, ty, tx + 1, ty - 50, GOLD[1])
        if k == 1:
            star(a, tx, ty, 14, GOLD[2], GOLD[1]); line(a, tx, ty - 20, tx, ty - 95, GOLD[1])
        if k == 2: star(a, tx, ty, 8, GOLD[3], GOLD[2])
        if 0 <= k < 7:
            ring(a, tx, ty, 6 + k * 6, 0.45, max(1, 4 - k // 2), [GOLD[1], GOLD[2], RED[3]] if k < 4 else [GOLD[3], RED[4]], dens=1 - k * 0.12, seed=k, nseg=40)
        for (ang, v, d) in rk:                  # rakiety: gruba głowa + długa smuga
            kk = f - HIT_SHEAF - d
            if 0 <= kk < 9:
                a_ = math.radians(ang)
                def pos(q): return tx + math.cos(a_) * v * q * 0.82, ty + math.sin(a_) * v * q * 0.82 + 0.5 * 0.12 * q * q
                x1, y1 = pos(kk + 1); x0, y0 = pos(max(0, kk - 2.5)); xm, ym = pos(max(0, kk - 0.5))
                line(a, x0, y0, xm, ym, RED[3]); line(a, x0 + 1, y0, xm + 1, ym, GOLD[3])
                line(a, xm, ym, x1, y1, GOLD[1]); line(a, xm + 1, ym, x1 + 1, y1, GOLD[2])
                box(a, x1 - 1, y1 - 1, 3, 3, WHITE)
            if kk == 9:
                x1, y1 = (tx + math.cos(math.radians(ang)) * v * 9 * 0.82, ty + math.sin(math.radians(ang)) * v * 9 * 0.82 + 0.5 * 0.12 * 81)
                star(a, x1, y1, 7, GOLD[1])
        sp.step_draw(a, f); pop.step_draw(a, f)
        fr.append(a)
    return fr


# --- wybuch okna: 360×300 lp, lewy górny róg w px panelu (-201,105); środek okna w lp (229.75,150)
WB_W, WB_H, WB_ORG, N_WB, HIT_WB = 360, 300, (-201, 105), 28, 2


def _p2(x, y, org): return (x - org[0]) / K2, (y - org[1]) / K2


def window_burst():
    fr = []; org = WB_ORG
    wx, wy = _p2(WIN[0], WIN[1], org); ww, wh = WIN[2] / K2, WIN[3] / K2
    cx, cy = _p2(WC[0], WC[1], org)
    cells = [(_p2(c[0], c[1], org), c[2] / K2, c[3] / K2) for c in CELLS]
    sp = Sparks(g=0.34, drag=0.97, seed=31); rs = sp.rs
    def edge_pt():
        t = rs.rand(); side = rs.choice(4, p=[0.3, 0.2, 0.38, 0.12])
        if side == 0: return wx + t * ww, wy, rs.uniform(-150, -30)
        if side == 1: return wx + t * ww, wy + wh, rs.uniform(20, 160)
        if side == 2: return wx, wy + t * wh, rs.uniform(140, 250)
        return wx + ww, wy + t * wh, rs.uniform(-70, 40)
    for k in range(260):
        x, y, an = edge_pt(); v = rs.uniform(4, 19); a_ = math.radians(an)
        sp.add(x, y, v * math.cos(a_), v * math.sin(a_) - 1.2, HIT_WB + rs.randint(0, 5), rs.randint(9, 22), RED if rs.rand() < 0.3 else GOLD, rs.choice([1, 2, 2, 3]), trail=3)
    for k in range(46):                         # grudy krwi – cięższe
        x, y, an = edge_pt(); v = rs.uniform(3, 9); a_ = math.radians(an)
        sp.add(x, y, v * math.cos(a_), v * math.sin(a_) - 2.0, HIT_WB + rs.randint(0, 4), rs.randint(14, 24), RED[1:], 2, g=0.55, trail=3)
    for k in range(14):                         # komety
        an = math.radians(rs.uniform(120, 300)); v = rs.uniform(13, 22)
        sp.add(cx, cy, v * math.cos(an), v * math.sin(an), HIT_WB + rs.randint(0, 3), rs.randint(10, 16), GOLD, 3, g=0.3, trail=5)
    def rrect(a, d, c, dens, seed, th=1):
        x0, y0, x1, y1 = int(wx - d), int(wy - d), int(wx + ww + d), int(wy + wh + d); cut = int(4 + d * 0.3)
        pts = [(x0 + cut, y0), (x1 - cut, y0), (x1, y0 + cut), (x1, y1 - cut), (x1 - cut, y1), (x0 + cut, y1), (x0, y1 - cut), (x0, y0 + cut)]
        for i in range(8):
            (ax, ay), (bx, by) = pts[i], pts[(i + 1) % 8]
            n = int(max(abs(bx - ax), abs(by - ay)) / 6) + 1
            for j in range(n):
                if _h(i * 131 + j * 17 + seed) > dens: continue
                t0, t1 = j / n, (j + 1) / n
                for o in range(th):
                    ox = o if i in (1, 2, 3) else -o if i in (5, 6, 7) else 0; oy = -o if i in (7, 0, 1) else o if i in (3, 4, 5) else 0
                    line(a, lerp(ax, bx, t0) + ox, lerp(ay, by, t0) + oy, lerp(ax, bx, t1) + ox, lerp(ay, by, t1) + oy, c)
    for f in range(N_WB):
        a = new(WB_W, WB_H); k = f - HIT_WB
        if f < HIT_WB:                          # zapowiedź: szczeliny siatki rozżarzają się
            box(a, wx + 4, wy + 4, int(ww) - 8, int(wh) - 8, GOLD[3 - f])
            for (c, w_, h_) in cells: a[int(c[1]):int(c[1] + h_), int(c[0]):int(c[0] + w_)] = 0
        if k == 0:
            box(a, wx - 3, wy - 3, int(ww) + 6, int(wh) + 6, WHITE)
            for an in range(0, 360, 30):
                r1 = 150 if an % 90 == 0 else 105
                line(a, cx, cy, cx + math.cos(math.radians(an)) * r1, cy + math.sin(math.radians(an)) * r1, WHITE)
        if k == 1:
            box(a, wx, wy, int(ww), int(wh), GOLD[1])
            for (c, w_, h_) in cells: a[int(c[1]) + 2:int(c[1] + h_) - 2, int(c[0]) + 2:int(c[0] + w_) - 2] = 0
            for an in range(0, 360, 30):
                r0, r1 = 60, (165 if an % 90 == 0 else 120)
                line(a, cx + math.cos(math.radians(an)) * r0, cy + math.sin(math.radians(an)) * r0, cx + math.cos(math.radians(an)) * r1, cy + math.sin(math.radians(an)) * r1, GOLD[1])
        if k in (2, 3):
            box(a, wx + 2, wy + 2, int(ww) - 4, int(wh) - 4, GOLD[k])
            for (c, w_, h_) in cells: a[int(c[1]) - 1:int(c[1] + h_) + 1, int(c[0]) - 1:int(c[0] + w_) + 1] = 0
        if 0 <= k < 6:                          # kliny światła bijące z okna
            for n_ in range(14):
                an = n_ * 2 * math.pi / 14 + 0.22; ln = (150 if n_ % 2 == 0 else 110) * [1.0, 1.1, 1.0, 0.85, 0.6, 0.35][k]; hw_ = [0.085, 0.07, 0.05, 0.035, 0.02, 0.012][k]
                r0 = 70 + k * 9
                pts = np.array([(cx + math.cos(an - hw_) * r0, cy + math.sin(an - hw_) * r0), (cx + math.cos(an + hw_) * r0, cy + math.sin(an + hw_) * r0), (cx + math.cos(an) * (r0 + ln), cy + math.sin(an) * (r0 + ln))], np.int32)
                msk = np.zeros(a.shape[:2], np.uint8); cv2.fillPoly(msk, [pts], 1)
                if k >= 3: msk &= (bayer(WB_H, WB_W) < (0.75 if k == 3 else 0.5)).astype(np.uint8)
                col = [WHITE, GOLD[1], GOLD[1], GOLD[2], GOLD[3], RED[3]][k] if n_ % 2 == 0 else [GOLD[1], GOLD[2], RED[2], RED[3], RED[4], RED[4]][k]
                a[msk > 0, :3] = col; a[msk > 0, 3] = 255
        for j, (d0, cols) in enumerate(((0, [WHITE, GOLD[1], GOLD[2], GOLD[3], RED[3]]), (3, [GOLD[1], GOLD[3], RED[3], RED[4]]), (6, [RED[2], RED[3], RED[4], RED[5]]))):
            kk = k - d0
            if 0 <= kk < 12:
                d = lerp(2, 78 - j * 8, ease_out(kk / 11.0))
                rrect(a, d, cols[min(len(cols) - 1, kk // 3)], 1.0 - kk * 0.07, j * 7 + kk // 2, th=max(1, 3 - kk // 3))
        sp.step_draw(a, f)
        fr.append(a)
    return fr


def _h(i): return ((i * 2654435761) & 0xffffffff) / 4294967296.0


# --- wybuch pola (trafiona linia): 112×112 lp, środek pola w (56,56)
CB_W, N_CB, HIT_CB = 112, 16, 1


def cell_burst():
    fr = []; c = CB_W // 2; hw, hh = 22, 25
    sp = Sparks(g=0.28, drag=0.96, seed=41); rs = sp.rs
    for k in range(60):
        an = rs.uniform(0, 6.283); v = rs.uniform(2, 7.5)
        ex = c + math.cos(an) * hw; ey = c + math.sin(an) * hh
        sp.add(ex, ey, v * math.cos(an), v * math.sin(an) - 0.8, HIT_CB + rs.randint(0, 3), rs.randint(6, 13), RED if rs.rand() < 0.25 else GOLD, rs.choice([1, 1, 2]), trail=2)
    for f in range(N_CB):
        a = new(CB_W, CB_W); k = f - HIT_CB
        if f == 0:
            for q in ((-1, -1), (1, -1), (-1, 1), (1, 1)): plus(a, c + q[0] * hw, c + q[1] * hh, 3, GOLD[1])
        if k == 0: box(a, c - hw - 2, c - hh - 2, 2 * hw + 4, 2 * hh + 4, WHITE)
        if k == 1:
            box(a, c - hw, c - hh, 2 * hw, 2 * hh, GOLD[1]); a[c - hh + 3:c + hh - 3, c - hw + 3:c + hw - 3] = 0
            for q in ((-1, -1), (1, -1), (-1, 1), (1, 1)): star(a, c + q[0] * hw, c + q[1] * hh, 9, GOLD[1])
        if 2 <= k < 10:
            d = int(lerp(2, 26, ease_out((k - 2) / 7.0))); col = [GOLD[1], GOLD[2], GOLD[3], RED[3]][min(3, (k - 2) // 2)]
            x0, y0, x1, y1 = c - hw - d, c - hh - d, c + hw + d, c + hh + d; g = 3 + d
            for (ax, ay, bx, by) in ((x0, y0, x0 + g, y0), (x0, y0, x0, y0 + g), (x1, y0, x1 - g, y0), (x1, y0, x1, y0 + g), (x0, y1, x0 + g, y1), (x0, y1, x0, y1 - g), (x1, y1, x1 - g, y1), (x1, y1, x1, y1 - g)):
                line(a, ax, ay, bx, by, col)
            if k < 5:
                for q in ((-1, -1), (1, -1), (-1, 1), (1, 1)): star(a, c + q[0] * (hw + d), c + q[1] * (hh + d), 6 - k, GOLD[2])
        sp.step_draw(a, f); fr.append(a)
    return fr


# --- promienie zza siatki (pętla): 300×300 lp, róg w px panelu (-42,105)
RY_W, RY_ORG, N_RAYS = 300, (-42, 105), 24


def rays():
    fr = []; org = RY_ORG; cx, cy = _p2(WC[0], WC[1], org)
    Y, X = np.mgrid[0:RY_W, 0:RY_W].astype(np.float32)
    dx, dy = X - cx, Y - cy; r = np.sqrt(dx * dx + dy * dy); ang = np.arctan2(dy, dx)
    B = bayer(RY_W, RY_W)
    wx, wy = _p2(WIN[0], WIN[1], org); ww, wh = WIN[2] / K2, WIN[3] / K2
    inside = (X >= wx + 3) & (X < wx + ww - 3) & (Y >= wy + 3) & (Y < wy + wh - 3)
    hole = np.zeros((RY_W, RY_W), bool)
    for c in CELLS:
        (x0, y0) = _p2(c[0], c[1], org); hole[int(y0) - 1:int(y0 + c[3] / K2) + 1, int(x0) - 1:int(x0 + c[2] / K2) + 1] = True
    t = SLOTS['timer']; (x0, y0) = _p2(t[0], t[1], org); hole[int(y0) - 3:int(y0 + t[3] / K2) + 3, int(x0) - 3:int(x0 + t[2] / K2) + 3] = True
    NW = 8; per = 2 * math.pi / NW
    lens = [150, 118, 140, 104, 148, 112, 134, 122]
    for f in range(N_RAYS):
        a = new(RY_W, RY_W); rot = per * f / N_RAYS
        u = ((ang - rot) % (2 * math.pi)) / per; wi = np.floor(u).astype(int) % NW; fr_ = u - np.floor(u)
        L = np.array(lens, np.float32)[wi] + 6 * np.sin(2 * math.pi * (f / N_RAYS) * 2 + wi)
        dens = np.clip(1.25 - r / L, 0, 1) ** 1.3
        gold = (fr_ < 0.36); core = (fr_ > 0.14) & (fr_ < 0.22); red = (fr_ >= 0.5) & (fr_ < 0.72)
        m = gold & (B < dens) & ~inside; a[m, :3] = GOLD[2]; a[m, 3] = 255
        m = core & (B < dens * 1.5) & ~inside; a[m, :3] = GOLD[1]; a[m, 3] = 255
        m = red & (B < dens * 0.8) & ~inside; a[m, :3] = RED[4]; a[m, 3] = 255
        # światło w szczelinach siatki – pulsuje
        pl = f % 12
        m = inside & ~hole; a[m, :3] = GOLD[1] if pl < 4 else GOLD[2]; a[m, 3] = 255
        rim = inside & ~hole & (cv2.dilate(hole.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0); a[rim, :3] = WHITE if pl < 2 else GOLD[1]
        a[hole] = 0
        fr.append(a)
    return fr


# --- błysk ramy: jedna tekstura 519×1080 (światła ramy w złocie); alfa animowana w silniku
def frame_glow():
    A = REPO + '/assets/ui/side_panel/v6/'
    top = np.asarray(Image.open(A + 'side-panel-top.png').convert('RGBA')); bot = np.asarray(Image.open(A + 'side-panel-bottom.png').convert('RGBA'))
    pan = np.concatenate([top, bot], 0)
    L = pan[..., :3].astype(np.float32) @ np.array([.299, .587, .114], np.float32)
    mean = cv2.blur(L, (15, 15))
    o = new(519, 1080)
    hi = (L > mean * 1.18) & (L > 50); mid = (L > mean * 1.05) & (L > 42) & ~hi
    o[mid, :3] = GOLD[3]; o[mid, 3] = 255
    o[hi, :3] = GOLD[1]; o[hi, 3] = 255
    for c in CELLS + [SLOTS['timer']]: o[c[1] - 2:c[1] + c[3] + 2, c[0] - 2:c[0] + c[2] + 2] = 0
    o[690:] = 0
    return o


# ======================= scena (siatka 3 px)
# --- fala po posadzce: 424×214 lp, róg na ekranie (129,438); źródło fali przy krawędzi panelu (1401,800)
FW_W, FW_H, FW_ORG, N_FW, K3 = 424, 214, (129, 438), 22, 3


def floor_wave():
    fr = []; cx = (PANEL_X - FW_ORG[0]) / K3; cy = (800 - FW_ORG[1]) / K3
    sp = Sparks(g=-0.05, drag=0.9, seed=51); rs = sp.rs
    for f in range(N_FW):
        t = f / (N_FW - 1.0); r = lerp(10, 430, ease_out(t) * 0.75 + t * 0.25)
        for k in range(int(26 * (1 - t)) + 3):          # pył podrywany przez czoło fali
            an = rs.uniform(math.pi * 0.52, math.pi * 1.48)
            sp.add(cx + math.cos(an) * r, cy + math.sin(an) * r * 0.3, math.cos(an) * 1.5, -rs.uniform(0.6, 2.2), f, rs.randint(4, 9), RED if rs.rand() < 0.4 else GOLD, 1, trail=1)
    for f in range(N_FW):
        a = new(FW_W, FW_H); t = f / (N_FW - 1.0)
        r = lerp(10, 430, ease_out(t) * 0.75 + t * 0.25)
        cols = [WHITE, GOLD[1], GOLD[2], GOLD[3], RED[3], RED[4], RED[5]] if f < 5 else [GOLD[1], GOLD[2], GOLD[3], RED[3], RED[4], RED[5]] if f < 12 else [GOLD[2], GOLD[3], RED[3], RED[4], RED[5]]
        ring(a, cx, cy, r, 0.3, lerp(34, 12, t), cols, dens=1.0 - 0.7 * t, seed=f // 2, nseg=150)
        if f > 2:
            r2 = r * 0.72
            ring(a, cx, cy, r2, 0.3, lerp(14, 5, t), [RED[2], RED[3], RED[4], RED[5]], dens=0.75 - 0.6 * t, seed=40 + f // 2, nseg=110)
        if f > 5:
            ring(a, cx, cy, r * 0.45, 0.3, 5, [RED[4], RED[5]], dens=0.5 - 0.45 * t, seed=80 + f // 3, nseg=80)
        sp.step_draw(a, f)
        fr.append(a)
    return fr


# --- sprite'y cząsteczek (siatka 3 px)
def _spr(rows, pal):
    h = len(rows); w = max(len(r) for r in rows); a = new(w, h)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch in pal: a[y, x, :3] = pal[ch]; a[y, x, 3] = 255
    return a


CP = {'o': VOID, 'd': hexc('#7a5420'), 'm': hexc('#b0822e'), 'g': hexc('#dcb048'), 'h': hexc('#f8e490'), 'w': WHITE, 'k': hexc('#3e2a14')}
COIN = [
    ["...ooooo...", "..ohhhhgo..", ".ohggggmmo.", "ohggmkmgmdo", "ohgmmkmmgdo", "ohgkkkkkmdo", "ohggmkmgmdo", "ogmgmkmgmdo", ".ommmmmddo.", "..odddddo..", "...ooooo..."],
    ["....ooo....", "...ohhgo...", "..ohggmmo..", "..ohgkgmo..", ".ohggkgmdo.", ".ohgkkkmdo.", ".ohggkgmdo.", "..oggkmdo..", "..ommmddo..", "...odddo...", "....ooo...."],
    ["....ooo....", "....ohmo...", "...ohgmo...", "...ohgmdo..", "...ohgmdo..", "...ohgmdo..", "...ohgmdo..", "...ohgmdo..", "...ogmdo...", "....omdo...", "....ooo...."],
    [".....o.....", "....owo....", "....ohmo...", "....ohmo...", "....ohmo...", "....ogmo...", "....ogdo...", "....ogdo...", "....omdo...", "....odo....", ".....o....."],
]


def coin_frames():
    f = [_spr(r, CP) for r in COIN]
    return [f[0], f[1], f[2], f[3], f[2][:, ::-1].copy(), f[1][:, ::-1].copy()]


BP = {'o': hexc('#2e0f13'), 'r': hexc('#b01d1d'), 'R': hexc('#d6453c'), 'd': hexc('#8c181b'), 'w': hexc('#f0806a'), 'k': hexc('#5e1418')}
DROP = [[".oo.", "owRo", "oRro", "ordo", ".oo."], ["..o..", ".oro.", ".oRo.", "owRro", "oRrdo", "ordko", ".ooo."]]
SPLAT = [
    ["..............", "..............", "..............", "..............", ".....orRo.....", "....oRwRro....", ".....orro....."],
    ["..............", "......R.......", "...R.....r....", "..............", "...oorRRoo....", "..orRwRRrro...", "...oorrroo...."],
    [".....R........", "..r.......R...", "............r.", ".R............", "..oorrRRroo...", ".orRRwRRrrdo..", "..oorrrrdoo..."],
    ["..............", "....r....R....", ".r...........r", "..............", ".oorrrRRrroo..", "orrRRwRrrrddo.", ".oorrrrrddoo.."],
    ["..............", "..............", "...r......r...", "r............r", ".oodrrRrrdoo..", "odrrRwRrrrddko", ".oodrrrrddkoo."],
    ["..............", "..............", "..............", "..............", ".ookdrrrrdkoo.", "okdrrRRrrddkko", ".ookddrddkkoo."],
]


def sprites():
    return dict(coin=coin_frames(), drop=[_spr(r, BP) for r in DROP], splat=[_spr(r, BP) for r in SPLAT])


def pad_to(frames):
    h = max(f.shape[0] for f in frames); w = max(f.shape[1] for f in frames); o = []
    for f in frames:
        a = new(w, h); y = (h - f.shape[0]) // 2; x = (w - f.shape[1]) // 2; a[y:y + f.shape[0], x:x + f.shape[1]] = f; o.append(a)
    return o
