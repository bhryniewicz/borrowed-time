"""b) wielki_strzal_v3.mp4 – Wielki Strzał (2 linie naraz): zwolnienie, winieta, klatki uderzeniowe, zoom-punch napisu,
pęknięcia, krew/żar/popiół/dym, łańcuchy z tabliczką, nabijanie sumy, rozpad w popiół. Tło: prawdziwa klatka gry.
Użycie: python3 wielki_strzal.py [wyjście.mp4] [--frames t1,t2,...]"""
import sys, os, math, numpy as np, cv2
from PIL import Image
import font
from lib import (P, W, H, FPS, Video, caption, blend, glow, vignette, grade, darken, shake_region, over_rgba_center, resize_rgba,
                 ease_out_expo, ease_out_cubic, ease_in_cubic, ease_in_expo, ease_io, seg, punch, Particles, make_cracks, draw_cracks,
                 Smoke, draw_chain, to_u8, ramp, fractal_noise)
from fx import LineShow, game_frame, with_cells, PANEL, SCRATCH, cell_rect, plaque_body, heartbeat, lerp_rgba

bg = with_cells(game_frame(), {(1, 2): (0, 2)})     # dwie linie krwi: przekątna + dolny rząd
S = (699, 350)                 # środek napisu (pole gry)
SUB_Y = 540
PLQ = (699, 640)
TOTAL = 24
DUR = 7.0
T_CUT1, T_CUT2 = 0.40, 0.55
T_SLOW0, T_IMPACT = 0.62, 1.05          # zwolnienie → klatki uderzeniowe (2 kl.)
T_LAND = T_IMPACT + 2 / FPS + 0.16     # wbicie napisu
T_CHAIN = T_LAND + 0.12
T_COUNT0, T_COUNT1 = T_LAND + 0.55, T_LAND + 2.55
T_OUT = 5.25
T_END = 6.2


def title(scale=1.0, hot=0.0, sweep=None, outline=True):
    """Dwuwierszowy napis jako jedno RGBA (środek = środek kompozycji)."""
    a = font.style('WIELKI', 70 * scale, 'bone', hot=hot, sweep=sweep, outline=outline)
    b = font.style('STRZAŁ!', 150 * scale, 'blood', hot=hot, sweep=sweep, outline=outline)
    wv = max(a.shape[1] + int(60 * scale), b.shape[1]); hv = a.shape[0] + b.shape[0] - int(22 * scale)
    out = np.zeros((hv, wv, 4), np.float32)
    def put(spr, x, y):
        h, w = spr.shape[:2]; reg = out[y:y + h, x:x + w]
        al = spr[..., 3:4]
        reg[..., :3] = reg[..., :3] * (1 - al) + spr[..., :3] * al; reg[..., 3:4] = reg[..., 3:4] * (1 - al) + al
    put(b, (wv - b.shape[1]) // 2, hv - b.shape[0])
    put(a, (wv - b.shape[1]) // 2 + int(20 * scale), 0)
    return out


_C = {}
def C(k, f):
    if k not in _C: _C[k] = f()
    return _C[k]


class Scene:
    def __init__(self):
        self.l1 = LineShow(T_CUT1, [(0, 2), (1, 1), (2, 0)], 2, '', 12, seed=21, others_dim=False, shout=False, plaque=False, dur=T_OUT - T_CUT1)
        self.l2 = LineShow(T_CUT2, [(0, 2), (1, 2), (2, 2)], 2, '', 12, seed=22, others_dim=False, shout=False, plaque=False, dur=T_OUT - T_CUT2)
        self.l1.cracks = []; self.l2.cracks = []
        self.parts = Particles(77)
        self.cracks = make_cracks(5, (S[0], S[1] + 150), 9, 460, 1.35, math.pi / 2, 0.5)
        self.cracks2 = make_cracks(6, (PLQ[0], PLQ[1] + 50), 6, 300, 1.2, math.pi / 2, 0.4)
        self.smoke = Smoke(31, 16, (S[0], 900), 170, (760, 90), 'ash-light', -35)
        self.smoke2 = Smoke(32, 10, (S[0], 760), 130, (520, 120), 'scab-dark', -25)
        self.big = C('big', lambda: title(1.8))
        self.base = C('base', lambda: title(1.0))
        self.hot = C('hot', lambda: title(1.0, hot=1.0))
        self.sil = C('sil', lambda: title(1.0, outline=False))
        self.noise = fractal_noise(300, 800, 9, 5, 6)
        self.fired = set()
        sub = font.style('2 LINIE NARAZ', 26, 'bone')
        self.sub = sub
        self.unit = font.style('KRWI', 34, 'blood')
        self.body = plaque_body(470, 96, 24)
        self.ash_acc = 0.0

    def once(self, k):
        if k in self.fired: return False
        self.fired.add(k); return True

    def frame(self, t, dt):
        c = bg.copy()
        # -- zwolnienie czasu: cząsteczki i cięcia w ¼ tempa, potem powrót
        slow = 1.0 - 0.8 * seg(t, T_SLOW0, T_SLOW0 + 0.15) * (1 - seg(t, T_IMPACT, T_IMPACT + 0.01))
        dts = dt * slow
        # -- dim pól spoza linii
        env = seg(t, T_CUT1, T_CUT1 + 0.12) * (1 - seg(t, T_OUT, T_OUT + 0.4))
        win = set(self.l1.cells) | set(self.l2.cells)
        for r in range(3):
            for cc in range(3):
                if (cc, r) in win: continue
                x, y, w, h = cell_rect(cc, r); c[y:y + h, x:x + w] += (P['void-deep'] - c[y:y + h, x:x + w]) * 0.65 * env
        self.l1.draw(c, bg, t, dts); self.l2.draw(c, bg, t, dts)
        # -- mroczny grading i winieta (narasta w zwolnieniu, trzyma, puszcza na wyjściu)
        g_in = ease_io(seg(t, T_SLOW0, T_IMPACT)); g_out = ease_io(seg(t, T_OUT + 0.2, T_END))
        gr = g_in * (1 - g_out)
        grade(c, 0.55 * gr, (0, 0, PANEL[0], H)); grade(c, 0.25 * gr, PANEL)
        darken(c, 0.35 * gr, 'void-deep', (0, 0, PANEL[0], H))
        vignette(c, 0.85 * gr, S[0], S[1] + 60, 0.15, 0.95)
        # -- pęknięcia w posadzce pod napisem
        if t >= T_LAND:
            gcr = ease_out_expo(seg(t, T_LAND, T_LAND + 0.35))
            ca = 1 - seg(t, T_OUT, T_OUT + 0.6)
            draw_cracks(c, self.cracks, gcr, 0.95 * ca, ember=0.35 + 0.65 * math.exp(-(t - T_LAND) / 0.7), thick=2)
            draw_cracks(c, self.cracks2, ease_out_expo(seg(t, T_COUNT1, T_COUNT1 + 0.3)), 0.9 * ca, ember=math.exp(-max(0, t - T_COUNT1) / 0.6), thick=2)
        # -- dym przy posadzce
        if t > T_LAND:
            sa = seg(t, T_LAND, T_LAND + 0.4) * (1 - seg(t, T_OUT + 0.3, T_END))
            self.smoke2.draw(c, t - T_LAND, 0.8 * sa); self.smoke.draw(c, t - T_LAND, 0.7 * sa)
        # -- popiół z góry i żar od dołu przez cały pokaz
        if T_SLOW0 < t < T_OUT + 0.4:
            self.ash_acc += dts * 70
            while self.ash_acc >= 1:
                self.ash_acc -= 1
                r = self.parts.rng
                if r.random() < 0.6:
                    self.parts.emit(1, (r.uniform(40, PANEL[0] - 40), r.uniform(-20, 200)), (0, 1), 0.6, (10, 50), (2.5, 4.5), 'ash', (1.5, 3.5))
                else:
                    self.parts.emit(1, (r.uniform(150, PANEL[0] - 150), r.uniform(820, 1060)), (0, -1), 0.4, (60, 170), (1.2, 2.6), 'ember', (1.4, 2.6))
        self.title_and_plaque(c, t)
        self.parts.step(dts); self.parts.draw(c)
        # -- wstrząs całego ekranu
        a = punch(t, T_LAND, 16, 0.11) + punch(t, T_COUNT1, 10, 0.09) + punch(t, T_CUT1, 3, 0.06)
        if a > 0.05: shake_region(c, a * math.sin(t * 97), a * 0.7 * math.cos(t * 83))
        # -- klatki uderzeniowe
        if T_IMPACT <= t < T_IMPACT + 2 / FPS:
            k = int(round((t - T_IMPACT) * FPS))
            sil = self.sil.copy()
            if k == 0:
                c[:] = P['void-deep']; sil[..., :3] = P['bone']
            else:
                c[:] = P['scab']; sil[..., :3] = P['void-deep']
            self.speed_lines(c, 'bone' if k == 0 else 'void-deep', 0.9)
            over_rgba_center(c, sil, S[0], S[1], 1.0, 1.25 if k == 0 else 1.12)
        caption(c, 'WIELKI STRZAŁ v3 – 2 LINIE NARAZ', 24, 1040)
        return c

    def speed_lines(self, c, col, a, r0=260):
        rng = np.random.default_rng(3); m = np.zeros((H, W), np.uint8)
        for i in range(90):
            ang = rng.uniform(0, 2 * math.pi); rr = r0 + rng.uniform(0, 120)
            p0 = np.array(S) + np.array([math.cos(ang) * rr * 1.5, math.sin(ang) * rr]); p1 = np.array(S) + np.array([math.cos(ang), math.sin(ang)]) * 2200
            pts = np.array([p0 + np.array([-math.sin(ang), math.cos(ang)]) * 0.5, p1 + np.array([-math.sin(ang), math.cos(ang)]) * rng.uniform(4, 12),
                            p1 - np.array([-math.sin(ang), math.cos(ang)]) * rng.uniform(4, 12)])
            cv2.fillPoly(m, [(pts * 16).astype(np.int32)], 255, cv2.LINE_AA, 4)
        blend(c, P[col], m / 255.0 * a, 0, 0)

    def title_and_plaque(self, c, t):
        if t < T_IMPACT + 2 / FPS: return
        ts = t - (T_IMPACT + 2 / FPS)
        cx, cy = S
        # fala uderzeniowa po posadzce (cienka, pyłowa) – pod napisem i tabliczką
        for t0, rmax, yy in ((T_LAND, 700, S[1] + 150), (T_COUNT1, 480, PLQ[1] + 60)):
            u = seg(t, t0, t0 + 0.5)
            if 0 < u < 1:
                r = rmax * ease_out_expo(u); m = np.zeros((H, PANEL[0]), np.uint8)
                th = max(1, int(10 * (1 - u)))
                cv2.ellipse(m, (int(cx * 16), int(yy * 16)), (int(r * 16), int(r * 0.22 * 16)), 0, 0, 360, 255, th, cv2.LINE_AA, 4)
                mf = m / 255.0
                glow(c, mf, 0, 0, 10, 'blood', 0.8 * (1 - u))
                blend(c, P['bone-shade'], mf * 0.6 * (1 - u) ** 2, 0, 0)
        self.plaque(c, t)
        if t < T_OUT:
            p = ease_out_expo(seg(ts, 0, 0.16))
            if p < 1:
                # wjazd z ogromnej skali + smuga (kopie w bordo)
                for g in range(5, 0, -1):
                    if ts < 0.016 * g: continue
                    pg = ease_out_expo(seg(ts - 0.016 * g, 0, 0.16))
                    sc = 1 + 1.4 * (1 - pg)
                    sil = self.big.copy(); sil[..., :3] = P['scab']
                    over_rgba_center(c, sil, cx, cy, 0.25 * (1 - pg) * (1 - g / 6), sc / 1.8)
                sc = 1 + 1.4 * (1 - p)
                over_rgba_center(c, self.big, cx, cy, seg(ts, 0, 0.03), sc / 1.8)
            else:
                tl = t - T_LAND
                hp = punch(t, T_LAND, 1.0, 0.08) + punch(t, T_COUNT1, 0.7, 0.07)
                spr = self.base
                ph = (tl - 0.4) % 1.6
                if hp < 0.04 and tl > 0.4 and ph < 0.55:
                    q = round(ph / 0.55 * 16) / 16
                    spr = C(('sw', q), lambda: title(1.0, sweep=q))
                spr = lerp_rgba(spr, self.hot, min(1, hp))
                sc = 1 + punch(t, T_LAND, 0.07, 0.1) + punch(t, T_COUNT1, 0.06, 0.1) + 0.012 * heartbeat(tl)
                # poświata pod napisem: krew
                m = spr[..., 3]
                glow(c, m, int(cx - m.shape[1] / 2), int(cy - m.shape[0] / 2), 26, 'blood', 0.55 + 0.25 * heartbeat(tl) + 0.6 * hp)
                over_rgba_center(c, spr, cx, cy, 1.0, sc)
        else:
            self.title_exit(c, t)
        if t >= T_LAND and self.once('land'):
            self.parts.emit(70, (cx, cy + 40), (0, -1), math.pi, (300, 1100), (0.5, 1.3), 'blood', (3, 7), (200, 40))
            self.parts.emit(60, (cx, cy + 60), (0, -1), 1.3, (100, 420), (0.8, 1.8), 'ember', (1.5, 3.2), (260, 40))
            self.parts.emit(30, (cx, cy + 80), (0, -1), 1.4, (40, 160), (1.5, 3.0), 'ash', (2, 4), (300, 30))

    def title_exit(self, c, t):
        u = seg(t, T_OUT, T_OUT + 0.75)
        if u >= 1: return
        spr = self.base; h, w = spr.shape[:2]; cx, cy = S
        n = cv2.resize(self.noise, (w, h))
        X = np.linspace(0, 1, w, dtype=np.float32)[None, :]
        nn = n * 0.7 + X * 0.3                    # rozpad od lewej do prawej, z szumem
        thr = u * 1.2 - 0.05
        keep = np.clip((nn - thr) / 0.04, 0, 1)
        edge = np.clip(1 - np.abs(nn - thr) / 0.05, 0, 1) * (spr[..., 3] > 0.3)
        o = spr.copy(); o[..., 3] *= keep
        o[..., :3] = o[..., :3] * (1 - edge[..., None]) + P['alarm'] * edge[..., None]
        o[..., 3] = np.maximum(o[..., 3], edge * 0.9)
        m = o[..., 3]
        glow(c, m, int(cx - w / 2), int(cy - h / 2), 22, 'blood', 0.6 * (1 - u))
        over_rgba_center(c, o, cx, cy - 8 * u, 1.0)
        ys, xs = np.where(edge > 0.5)
        if len(xs):
            idx = self.parts.rng.choice(len(xs), min(26, len(xs)), replace=False)
            for i in idx:
                k = 'ash' if self.parts.rng.random() < 0.65 else 'ember'
                self.parts.emit(1, (cx - w / 2 + xs[i], cy - h / 2 + ys[i]), (0.5, -1), 0.7, (40, 200), (0.7, 1.6), k, (1.8, 4.0))

    def plaque(self, c, t):
        if t < T_CHAIN: return
        cx, cy = PLQ
        tin = ease_out_cubic(seg(t, T_CHAIN, T_CHAIN + 0.32))
        tout = ease_in_cubic(seg(t, T_OUT + 0.1, T_OUT + 0.55))
        if tout >= 1: return
        y = cy - (1 - tin) * 700 - tout * 800
        # ciężkie dosiadanie bez odbicia: krótkie przysiadanie po zatrzymaniu
        y += punch(t, T_CHAIN + 0.32, 9, 0.07)
        sway = 0.035 * math.sin((t - T_CHAIN) * 2.2) * math.exp(-max(0, t - T_CHAIN) / 1.6)
        bh, bw = self.body.shape[:2]
        for sx in (-150, 150):
            draw_chain(c, cx + sx, -30, y - bh / 2 + 10, sway)
        if t >= T_CHAIN + 0.32 and self.once('plq'):
            self.parts.emit(16, (cx, y + bh / 2), (0, -1), 1.4, (40, 200), (0.6, 1.4), 'ash', (2, 4), (180, 4))
        m = self.body[..., 3]
        glow(c, m, int(cx - bw / 2), int(y - bh / 2), 18, 'blood', 0.35)
        over_rgba_center(c, self.body, cx, y, 0.96)
        # podpis „2 LINIE NARAZ" – nad tabliczką, wjeżdża z boku
        su = ease_out_expo(seg(t, T_LAND + 0.25, T_LAND + 0.5)) * (1 - tout)
        if su > 0.01:
            over_rgba_center(c, self.sub, S[0] - 60 * (1 - su), SUB_Y, su)
        # liczba
        k = seg(t, T_COUNT0, T_COUNT1)
        v = int(round(TOTAL * (1 - (1 - k) ** 2.2))) if t >= T_COUNT0 else 0
        num = f'+{v}'
        ns = C(('n', num), lambda: font.style(num, 66, 'bone'))
        nh = C(('nh', num), lambda: font.style(num, 66, 'bone', hot=1.0))
        # mikro-uderzenia przy każdej zmianie wartości, mocne na końcu
        if not hasattr(self, '_lastv'): self._lastv, self._lastt = 0, -9
        if v != self._lastv: self._lastv, self._lastt = v, t
        micro = punch(t, self._lastt, 0.09, 0.05) if t < T_COUNT1 else 0
        big = punch(t, T_COUNT1, 0.42, 0.1)
        hp = punch(t, self._lastt, 0.5, 0.04) if t < T_COUNT1 else punch(t, T_COUNT1, 1.0, 0.09)
        spr = lerp_rgba(ns, nh, min(1, hp))
        sc = 1 + micro + big
        gap = 14; uw = self.unit.shape[1]
        full_w = C(('n', f'+{TOTAL}'), lambda: font.style(f'+{TOTAL}', 66, 'bone')).shape[1]
        tw = full_w + gap + uw
        nx = cx - tw / 2 + full_w / 2; ux = cx + tw / 2 - uw / 2
        over_rgba_center(c, spr, nx, y + 2, 1 - tout, sc)
        over_rgba_center(c, self.unit, ux, y + 8, 1 - tout)
        if t >= T_COUNT1 and self.once('fin'):
            self.parts.emit(90, (cx, y), (0, -1), math.pi, (300, 1000), (0.5, 1.3), 'blood', (3, 7), (120, 20))
            self.parts.emit(50, (cx, y), (0, -1), 1.2, (100, 380), (0.7, 1.6), 'ember', (1.5, 3.2), (160, 20))


if __name__ == '__main__':
    args = sys.argv[1:]
    out = args[0] if args and not args[0].startswith('--') else os.path.join(SCRATCH, 'wielki_strzal_v3.mp4')
    sc = Scene(); n = int(DUR * FPS)
    if '--frames' in args:
        want = {int(round(float(x) * FPS)) for x in args[args.index('--frames') + 1].split(',')}
        for i in range(max(want) + 1):
            c = sc.frame(i / FPS, 1 / FPS)
            if i in want: Image.fromarray(to_u8(c)).save(os.path.join(SCRATCH, f'_ws_{i / FPS:.2f}.png'))
        sys.exit()
    v = Video(out)
    for i in range(n): v.write(sc.frame(i / FPS, 1 / FPS))
    v.close(); print(out)
