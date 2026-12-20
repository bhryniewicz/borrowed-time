"""Klocki pokazu wygranej: tło gry (klatka z nagrania + podmiana pól), cięcie linii, puls symboli, okrzyk, plakietka kwoty."""
import math, os, subprocess, numpy as np, cv2
from PIL import Image, ImageDraw
from lib import (P, W, H, FPS, blend, glow, over_rgba_center, over_rgba, resize_rgba, ease_out_expo, ease_out_cubic, ease_in_cubic,
                 ease_io, seg, punch, Particles, make_cracks, draw_cracks, Smoke, ramp, shake_region, fractal_noise)
import font

SCRATCH = os.environ.get('BT_SCRATCH', '/tmp/claude-0/s/944135267093/scratchpad/poprawki')
SRC_VIDEO = os.path.join(SCRATCH, 'okrzyki_v3.mp4')       # nagranie gry (okrzyki v3), klatka 13,0 s = bębny po zatrzymaniu
SRC_T = 13.0

# geometria bębnów (px ekranu, zmierzone na klatce gry)
TX0, TY0, PX, PY, TW, TH = 1514, 244, 100, 109, 90, 102
PANEL = (1380, 0, 1920, 1080)
SHOUT_C = (1660, 166)       # środek okrzyku – łuk nad bębnami
PLAQUE_C = (1660, 222)      # plakietka kwoty – nad górnym rzędem


def cell_rect(c, r): return TX0 + PX * c, TY0 + PY * r, TW, TH
def cell_center(c, r): x, y, w, h = cell_rect(c, r); return x + w / 2.0, y + h / 2.0


def game_frame():
    out = os.path.join(SCRATCH, '_wyg2_bg.png')
    if not os.path.exists(out):
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-ss', str(SRC_T), '-i', SRC_VIDEO, '-frames:v', '1', out], check=True)
    return np.asarray(Image.open(out).convert('RGB'), np.float32) / 255.0


def with_cells(bg, swaps):
    """swaps: {(c,r): (c_src,r_src)} – podmiana pól (kafelek z symbolem) na kopię innego pola tej samej klatki."""
    o = bg.copy()
    for (c, r), (cs, rs) in swaps.items():
        x, y, w, h = cell_rect(c, r); xs, ys, _, _ = cell_rect(cs, rs)
        o[y:y + h, x:x + w] = bg[ys:ys + h, xs:xs + w]
    return o


def heartbeat(t):
    """Puls „lub-dub" (1,1 uderzenia/s) – ciężki, bez sprężynowania."""
    ph = (t * 1.1) % 1.0
    return math.exp(-((ph - 0.0) / 0.06) ** 2) + 0.6 * math.exp(-((ph - 0.2) / 0.06) ** 2)


def blade_poly(a, b, s0, s1, wmax, taper=0.6, n=40):
    """Wielokąt ostrza (zwężone końce) na odcinku a→b, część [s0, s1]."""
    a = np.array(a, np.float32); b = np.array(b, np.float32); d = b - a; L = np.linalg.norm(d); d /= L; nrm = np.array([-d[1], d[0]])
    ss = np.linspace(s0, s1, n)
    wv = wmax * np.sin(np.pi * np.clip((ss - s0) / max(s1 - s0, 1e-4), 0, 1)) ** taper
    pts = a[None] + d[None] * (ss[:, None] * L)
    top = pts + nrm[None] * wv[:, None] / 2; bot = pts - nrm[None] * wv[:, None] / 2
    return np.concatenate([top, bot[::-1]])


class Roi:
    """Lokalna warstwa maski w obszarze panelu (rysowanie cv2 z podpikselem)."""
    def __init__(self, x0=1380, y0=100, x1=1920, y1=700): self.x0, self.y0, self.w, self.h = x0, y0, x1 - x0, y1 - y0
    def mask(self): return np.zeros((self.h, self.w), np.uint8)
    def q(self, pts): return ((np.asarray(pts, np.float32) - (self.x0, self.y0)) * 16).astype(np.int32)


# ------------------------------------------------------------------ plakietka
def plaque_body(w, h=40, slant=10):
    ss = 4; Wd, Hd = (w + 2 * slant + 16) * ss, (h + 16) * ss
    def P_(pts): return [(x * ss, y * ss) for x, y in pts]
    ox, oy = 8, 8
    outer = [(ox + slant, oy), (ox + slant + w, oy), (ox + w, oy + h), (ox, oy + h)]
    spikes_l = [(ox + slant * 0.5 - 2, oy + h * 0.5 - 5), (ox - 8, oy + h * 0.5), (ox + slant * 0.5 - 2, oy + h * 0.5 + 5)]
    spikes_r = [(ox + w + slant * 0.5 + 2, oy + h * 0.5 - 5), (ox + w + slant + 8, oy + h * 0.5), (ox + w + slant * 0.5 + 2, oy + h * 0.5 + 5)]
    lay = {}
    for name, polys, grow in (('edge', [outer, spikes_l, spikes_r], 3), ('body', [outer], 0)):
        im = Image.new('L', (Wd, Hd)); d = ImageDraw.Draw(im)
        for pl in polys: d.polygon(P_(pl), fill=255)
        if grow: im = Image.fromarray(cv2.dilate(np.asarray(im), np.ones((grow * ss, grow * ss), np.uint8)))
        lay[name] = np.asarray(im.resize((Wd // ss, Hd // ss), Image.BOX), np.float32) / 255
    hgt, wid = lay['body'].shape
    rgba = np.zeros((hgt, wid, 4), np.float32)
    def l(col, a):
        a = a[..., None]; rgba[..., :3] = rgba[..., :3] * (1 - a) + col * a; rgba[..., 3:4] = rgba[..., 3:4] * (1 - a) + a
    l(P['void-deep'], lay['edge'])
    # obwódka: krew u góry, strup u dołu
    Y = np.repeat(np.linspace(0, 1, hgt, dtype=np.float32)[:, None], wid, 1)
    l(ramp(Y, [(0, 'blood'), (0.5, 'scab'), (1, 'scab-dark')]), np.clip(cv2.dilate(lay['body'], np.ones((5, 5), np.uint8)) - 0.0, 0, 1))
    body = cv2.erode(lay['body'], np.ones((3, 3), np.uint8))
    l(ramp(Y, [(0, 'scab-deep'), (0.55, 'void-deep'), (1, 'ink')]), body)
    return rgba


# ------------------------------------------------------------------ okrzyk i plakietka – pamięć podręczna sprite'ów
_SP = {}
def sprite(key, fn):
    if key not in _SP: _SP[key] = fn()
    return _SP[key]


def lerp_rgba(a, b, t):
    if t <= 0: return a
    if t >= 1: return b
    h = min(a.shape[0], b.shape[0]); w = min(a.shape[1], b.shape[1])
    return a[:h, :w] * (1 - t) + b[:h, :w] * t


class LineShow:
    """Pokaz jednej wygranej linii. level: 1 zwykły, 2 mocny. cells: lista (c, r) w kolejności cięcia."""
    def __init__(self, t0, cells, level, word, amount, unit='KRWI', kind='blood', seed=1, others_dim=True, shout=True, plaque=True, dur=None):
        self.t0, self.cells, self.level, self.word, self.amount, self.unit, self.kind = t0, cells, level, word, amount, unit, kind
        self.shout, self.plaque, self.others_dim = shout, plaque, others_dim
        c0, c1 = np.array(cell_center(*cells[0])), np.array(cell_center(*cells[-1]))
        d = (c1 - c0) / np.linalg.norm(c1 - c0)
        ext = 62 if level == 1 else 80
        self.A, self.B = c0 - d * ext, c1 + d * ext
        self.L = float(np.linalg.norm(self.B - self.A))
        self.draw_s = 0.13 if level == 1 else 0.10
        # moment przejścia głowicy przez środek pola
        self.hit = []
        for c in cells:
            s = float(np.dot(np.array(cell_center(*c)) - self.A, d) / self.L)
            tt = -math.log2(max(1e-4, 1 - s)) / 10 * self.draw_s
            self.hit.append(t0 + tt)
        self.parts = Particles(seed)
        self.roi = Roi()
        self.emitted = set()
        self.cracks = []
        if level >= 2:
            ang = math.atan2(d[1], d[0])
            self.cracks.append((0, make_cracks(seed * 31, tuple(self.A + d * 18), 4, 85, 0.9, ang + math.pi, 0.45)))
            self.cracks.append((len(cells) - 1, make_cracks(seed * 31 + 1, tuple(self.B - d * 18), 4, 85, 0.9, ang, 0.45)))
            for i in range(len(cells) - 1):
                g = (np.array(cell_center(*cells[i])) + np.array(cell_center(*cells[i + 1]))) / 2
                self.cracks.append((i + 1, make_cracks(seed * 31 + 2 + i, tuple(g), 3, 55, math.pi, -math.pi / 2, 0.3)))
        self.smoke = Smoke(seed + 3, 6, ((self.A[0] + self.B[0]) / 2, (self.A[1] + self.B[1]) / 2), 70, (110, 60), 'ash-light', -50) if level >= 2 else None
        self.cap = 44 if level == 1 else 62
        self.t_shout = self.hit[-1] + 0.02
        self.t_plaque = self.t_shout + 0.10
        self.dur = 1.55 if level == 1 else 2.0
        if dur: self.dur = dur
        self.t_exit = t0 + self.dur
        self.noise = fractal_noise(160, 480, seed + 11, 4, 5)

    # -------------------------------------------------------------- tło (pod cięciem)
    def env(self, t):
        return seg(t, self.t0 - 0.02, self.t0 + 0.12) * (1 - seg(t, self.t_exit + 0.05, self.t_exit + 0.45))

    def draw_cells(self, canvas, bg, t):
        e = self.env(t)
        if e <= 0: return
        win = set(self.cells)
        for r in range(3):
            for c in range(3):
                if (c, r) in win or not self.others_dim: continue
                x, y, w, h = cell_rect(c, r)
                canvas[y:y + h, x:x + w] += (P['void-deep'] - canvas[y:y + h, x:x + w]) * (0.62 * e)
        for i, (c, r) in enumerate(self.cells):
            th = self.hit[i]
            if t < th - 0.01:
                continue
            x, y, w, h = cell_rect(c, r)
            amp = 0.16 if self.level == 1 else 0.24
            sc = 1 + punch(t, th, amp, 0.09) + 0.035 * heartbeat(t - th) * e
            fl = punch(t, th, 0.75, 0.07)
            # poświata wokół kafla
            m = np.zeros((h + 40, w + 40), np.float32); m[20:20 + h, 20:20 + w] = 1
            glow(canvas, m, x - 20, y - 20, 10 if self.level == 1 else 14, 'blood', (0.55 + 0.25 * heartbeat(t - th) + fl) * e)
            # symbol: wnętrze pola powiększone (gładko), miękkie krawędzie
            ins = 6; src = bg[y + ins:y + h - ins, x + ins:x + w - ins]
            sh, sw = src.shape[:2]
            big = cv2.resize(src, (int(sw * sc), int(sh * sc)), interpolation=cv2.INTER_CUBIC)
            bh, bw = big.shape[:2]
            fm = np.ones((bh, bw), np.float32); f = 6
            ramp_ = np.clip(np.arange(f, dtype=np.float32) / f, 0, 1)
            fm[:f] *= ramp_[:, None]; fm[-f:] *= ramp_[::-1, None]; fm[:, :f] *= ramp_[None]; fm[:, -f:] *= ramp_[None, ::-1]
            cx, cy = x + w / 2, y + h / 2
            blend(canvas, big, fm * e, int(round(cx - bw / 2)), int(round(cy - bh / 2)))
            # błysk – przejście do kości
            if fl > 0.02:
                blend(canvas, P['bone'], fm * fl * 0.55 * e, int(round(cx - bw / 2)), int(round(cy - bh / 2)))
            # ramka trafienia (gładka)
            rm = np.zeros((bh + 8, bw + 8), np.uint8)
            cv2.rectangle(rm, (4 * 16, 4 * 16), ((bw + 3) * 16, (bh + 3) * 16), 255, 2, cv2.LINE_AA, 4)
            blend(canvas, P['alarm'] if fl > 0.3 else P['blood'], rm / 255.0 * e, int(round(cx - bw / 2)) - 4, int(round(cy - bh / 2)) - 4)

    # -------------------------------------------------------------- cięcie
    def draw_cut(self, canvas, t):
        t0 = self.t0
        if t < t0: return
        head = ease_out_expo(seg(t, t0, t0 + self.draw_s))
        age = t - (t0 + self.draw_s)
        R = self.roi
        fade = 1 - seg(t, self.t_exit - 0.1, self.t_exit + 0.45)
        if fade <= 0: return
        wmax = 12 if self.level == 1 else 18
        tail = ease_in_cubic(seg(t, t0 + 0.04, t0 + self.draw_s + 0.18))
        # 1) rana – ciemna szczelina z żarem, zostaje
        m_g = R.mask()
        cv2.fillPoly(m_g, [R.q(blade_poly(self.A, self.B, 0, head, wmax * 0.55, 0.5))], 255, cv2.LINE_AA, 4)
        gm = m_g / 255.0
        ember = math.exp(-max(0, age) / 0.5) if age > 0 else 1.0
        glow(canvas, gm, R.x0, R.y0, 14 if self.level == 1 else 20, 'blood', (0.7 + 0.5 * ember) * fade)
        glow(canvas, gm, R.x0, R.y0, 5, 'alarm', 0.6 * ember * fade)
        blend(canvas, P['ink'], gm * 0.9 * fade, R.x0, R.y0)
        m_e = R.mask()
        cv2.fillPoly(m_e, [R.q(blade_poly(self.A, self.B, 0.02, head * 0.98, wmax * 0.16, 0.5))], 255, cv2.LINE_AA, 4)
        col = ramp(np.array(min(1, max(0, age) / 0.9)), [(0, 'alarm'), (0.4, 'blood'), (1, 'scab')])
        blend(canvas, col, m_e / 255.0 * fade, R.x0, R.y0)
        # 2) ostrze – jasny rdzeń, przelatuje i gaśnie od ogona
        if tail < 1:
            m_c = R.mask()
            cv2.fillPoly(m_c, [R.q(blade_poly(self.A, self.B, tail, head, wmax * (1 - tail * 0.5), 0.45))], 255, cv2.LINE_AA, 4)
            cm = m_c / 255.0
            glow(canvas, cm, R.x0, R.y0, 8, 'bone', 0.7)
            blend(canvas, P['bone'], cm, R.x0, R.y0)
        # 3) błysk głowicy (soczewkowy, wzdłuż cięcia + krótki krzyż)
        fl = (1 - seg(t, t0 + self.draw_s * 0.6, t0 + self.draw_s + 0.16))
        if fl > 0:
            d = (self.B - self.A) / self.L; hp = self.A + d * self.L * head
            nrm = np.array([-d[1], d[0]])
            m_f = R.mask()
            ln = (90 if self.level == 1 else 140) * (0.6 + 0.4 * fl)
            cv2.fillPoly(m_f, [R.q(np.array([hp - d * ln, hp + nrm * 3, hp + d * ln * 0.5, hp - nrm * 3]))], 255, cv2.LINE_AA, 4)
            cv2.fillPoly(m_f, [R.q(np.array([hp - nrm * ln * 0.35, hp + d * 2.5, hp + nrm * ln * 0.35, hp - d * 2.5]))], 255, cv2.LINE_AA, 4)
            fm = m_f / 255.0
            glow(canvas, fm, R.x0, R.y0, 10, 'blood', 0.9 * fl)
            blend(canvas, P['bone'], fm * fl, R.x0, R.y0)
        # iskry wzdłuż świeżo przeciętego odcinka
        k = int(head * 10)
        for j in range(k):
            if j in self.emitted: continue
            self.emitted.add(j)
            a_ = self.A + (self.B - self.A) * (j / 10); b_ = self.A + (self.B - self.A) * ((j + 1) / 10)
            n = 5 if self.level == 1 else 9
            self.parts.emit_line(n, a_.tolist(), b_.tolist(), 0.5, (150, 520 if self.level == 1 else 760), (0.15, 0.45), 'spark', (1.2, 2.4))
            if self.level >= 2:
                self.parts.emit_line(4, a_.tolist(), b_.tolist(), 0.7, (120, 420), (0.4, 0.9), 'blood', (2, 4.5))

    # -------------------------------------------------------------- okrzyk
    def shout_sprites(self):
        k = (self.word, self.cap, self.kind)
        base = sprite(k + ('n',), lambda: font.style(self.word, self.cap, self.kind))
        hot = sprite(k + ('h',), lambda: font.style(self.word, self.cap, self.kind, hot=1.0))
        return base, hot

    def sweep_sprite(self, u):
        q = round(u * 20) / 20
        return sprite((self.word, self.cap, self.kind, 's', q), lambda: font.style(self.word, self.cap, self.kind, sweep=q))

    def draw_shout(self, canvas, t):
        if not self.shout or t < self.t_shout: return
        base, hot = self.shout_sprites()
        ts = t - self.t_shout
        cx, cy = SHOUT_C
        ex = self.t_exit
        if t >= ex:
            return self.draw_shout_exit(canvas, t, base)
        if self.level == 1:
            p = ease_out_expo(seg(ts, 0, 0.16))
            dx = -70 * (1 - p); sc = 1.0 + 0.25 * (1 - p)
            a = seg(ts, 0, 0.05)
            # smuga – blade kopie z tyłu
            for g in range(3, 0, -1):
                if ts < 0.018 * g: continue
                pg = ease_out_expo(seg(ts - 0.018 * g, 0, 0.16))
                if pg >= 0.999: continue
                over_rgba_center(canvas, font.silhouette(base, 'blood'), cx - 70 * (1 - pg) - 8 * g, cy - 4 * (1 - pg), 0.22 * a * (1 - pg) / g, 1 + 0.25 * (1 - pg))
        else:
            p = ease_out_expo(seg(ts, 0, 0.14))
            dx = 0; sc = 1.0 + 1.1 * (1 - p)
            a = seg(ts, 0, 0.04)
            for g in range(4, 0, -1):
                if ts < 0.02 * g: continue
                pg = ease_out_expo(seg(ts - 0.02 * g, 0, 0.14))
                if pg >= 0.999: continue
                over_rgba_center(canvas, font.silhouette(base, 'scab'), cx, cy, 0.25 * a * (1 - pg), 1 + 1.1 * (1 - pg) + 0.15 * g)
        drift = -6 * ease_out_cubic(seg(ts, 0.15, 1.4))
        hp = punch(ts, 0.1 if self.level == 1 else 0.13, 1.0, 0.06)
        spr = lerp_rgba(base, hot, min(1, hp))
        if ts > 0.35 and hp < 0.05:
            u = seg(ts, 0.35, 0.85)
            if 0 < u < 1: spr = self.sweep_sprite(u)
        landed = 1 + punch(ts, 0.13, 0.08, 0.08) if self.level == 2 else 1
        if self.level == 2:
            self.impact_lines(canvas, ts, cx, cy)
        over_rgba_center(canvas, spr, cx + dx, cy + drift, a, sc * landed)

    def impact_lines(self, canvas, ts, cx, cy):
        """Linie uderzenia (manga, ale w bordo) – krótko po wbiciu okrzyku."""
        u = seg(ts, 0.12, 0.45)
        if u <= 0 or u >= 1: return
        rng = np.random.default_rng(5)
        m = np.zeros((360, 620), np.uint8); ox, oy = cx - 310, cy - 180
        for i in range(26):
            ang = rng.uniform(0, 2 * math.pi); r0 = 120 + rng.uniform(0, 30) + 90 * ease_out_cubic(u); r1 = r0 + rng.uniform(40, 110) * (1 - u)
            p0 = (cx + math.cos(ang) * r0 * 1.4 - ox, cy + math.sin(ang) * r0 * 0.55 - oy)
            p1 = (cx + math.cos(ang) * r1 * 1.4 - ox, cy + math.sin(ang) * r1 * 0.55 - oy)
            cv2.line(m, (int(p0[0] * 16), int(p0[1] * 16)), (int(p1[0] * 16), int(p1[1] * 16)), 255, 2, cv2.LINE_AA, 4)
        blend(canvas, P['blood'], m / 255.0 * (1 - u) * 0.85, int(ox), int(oy))

    def draw_shout_exit(self, canvas, t, base):
        cx, cy = SHOUT_C; cy -= 6
        u = seg(t, self.t_exit, self.t_exit + (0.28 if self.level == 1 else 0.5))
        if u >= 1: return
        h, w = base.shape[:2]
        if self.level == 1:
            # rozcięcie po skosie: górna połowa w górę-prawo, dolna w dół-lewo
            Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
            line = (Y - h / 2) - (X - w / 2) * 0.18
            top = (line < 0).astype(np.float32); bot = 1 - top
            e = ease_out_cubic(u); a = 1 - ease_in_cubic(u)
            for half, sgn in ((top, -1), (bot, 1)):
                spr = base.copy(); spr[..., 3] *= half
                over_rgba_center(canvas, spr, cx - sgn * 26 * e, cy + sgn * 10 * e, a)
            if u < 0.35:
                m = np.zeros((h + 40, w + 120), np.uint8)
                x0 = int(cx - w / 2 - 60); y0 = int(cy - h / 2 - 20)
                p0 = (0, int((h / 2 + 20 + (-w / 2 - 60) * 0.18))); p1 = (w + 120, int(h / 2 + 20 + (w / 2 + 60) * 0.18))
                cv2.line(m, (p0[0] * 16, p0[1] * 16), (p1[0] * 16, p1[1] * 16), 255, 3, cv2.LINE_AA, 4)
                fm = m / 255.0 * (1 - u / 0.35)
                glow(canvas, fm, x0, y0, 6, 'blood', 0.9); blend(canvas, P['bone'], fm, x0, y0)
        else:
            # rozpad w popiół – próg szumu rośnie, na krawędzi żar
            n = cv2.resize(self.noise, (w, h))
            Y = np.linspace(0, 1, h, dtype=np.float32)[:, None]
            nn = n * 0.75 + (1 - Y) * 0.25
            thr = u * 1.15
            keep = np.clip((nn - thr) / 0.05, 0, 1)
            edge = np.clip(1 - np.abs(nn - thr) / 0.06, 0, 1) * (base[..., 3] > 0.3)
            spr = base.copy(); spr[..., 3] *= keep
            col = ramp(np.array(0.3), [(0, 'alarm'), (1, 'blood')])
            spr[..., :3] = spr[..., :3] * (1 - edge[..., None]) + col * edge[..., None]
            spr[..., 3] = np.maximum(spr[..., 3], edge * (1 - u))
            over_rgba_center(canvas, spr, cx, cy - 10 * u, 1.0)
            if int(t * FPS) % 2 == 0:
                ys, xs = np.where(edge > 0.5)
                if len(xs):
                    idx = self.parts.rng.choice(len(xs), min(10, len(xs)), replace=False)
                    for i in idx:
                        k = 'ash' if self.parts.rng.random() < 0.6 else 'ember'
                        self.parts.emit(1, (cx - w / 2 + xs[i], cy - h / 2 + ys[i]), (0.3, -1), 0.8, (30, 140), (0.6, 1.4), k, (1.5, 3.2))

    # -------------------------------------------------------------- plakietka kwoty
    def draw_plaque(self, canvas, t):
        if not self.plaque or t < self.t_plaque: return
        ts = t - self.t_plaque
        out = seg(t, self.t_exit - 0.05, self.t_exit + 0.2)
        if out >= 1: return
        cnt_d = 0.40 if self.level == 1 else 0.55
        v = int(round(self.amount * ease_out_cubic(seg(ts, 0.06, 0.06 + cnt_d))))
        num = f'+{v}'
        cap_n = 26 if self.level == 1 else 30
        ns = sprite(('pn', num, cap_n), lambda: font.style(num, cap_n, 'bone'))
        us = sprite(('pu', self.unit, 15), lambda: font.style(self.unit, 15, self.kind))
        nhot = sprite(('pnh', num, cap_n), lambda: font.style(num, cap_n, 'bone', hot=1.0))
        full = sprite(('pn', f'+{self.amount}', cap_n), lambda: font.style(f'+{self.amount}', cap_n, 'bone'))
        wbody = full.shape[1] + us.shape[1] + 20
        body = sprite(('pb', wbody), lambda: plaque_body(wbody, 38, 10))
        cx, cy = PLAQUE_C
        # wejście: rozwinięcie od środka w poziomie
        o = ease_out_expo(seg(ts, 0, 0.16))
        ao = 1 - ease_in_cubic(out)
        if o <= 0.01 or ao <= 0.01: return
        bh, bw = body.shape[:2]
        cw = max(2, int(bw * o))
        b2 = body[:, (bw - cw) // 2:(bw - cw) // 2 + cw].copy()
        b2[..., 3] *= 0.92
        over_rgba_center(canvas, b2, cx, cy + 2 - 6 * out, ao)
        if o < 0.8: return
        cy -= 6 * out
        # nabijanie: mikro-uderzenie przy każdej zmianie, mocne na końcu
        tick_t = ts - (0.06 + cnt_d * (v / max(1, self.amount)) ** 3)  # przybliżenie – wystarcza do pulsu
        fin = 0.06 + cnt_d
        p_end = punch(ts, fin, 0.28 if self.level == 2 else 0.2, 0.09)
        flick = 0.06 * (1 if (int(ts * FPS) % 4 < 2 and ts < fin) else 0)
        sc = 1 + p_end + flick
        hp = punch(ts, fin, 1.0, 0.07)
        spr = lerp_rgba(ns, nhot, min(1, hp)) if v == self.amount else ns
        gap = 8
        tw = ns.shape[1] * sc + gap + us.shape[1]
        nx = cx - tw / 2 + ns.shape[1] * sc / 2
        ux = cx + tw / 2 - us.shape[1] / 2
        over_rgba_center(canvas, spr, nx, cy, ao, sc)
        over_rgba_center(canvas, us, ux, cy + 4, ao)
        if abs(ts - fin) < 1 / FPS and ('fin',) not in self.emitted:
            self.emitted.add(('fin',))
            self.parts.emit(14 if self.level == 1 else 26, (cx, cy), (0, -1), math.pi, (80, 300), (0.4, 0.9), 'ember', (1.5, 2.8), (40, 6))

    # -------------------------------------------------------------- całość
    def shake(self, t):
        if self.level < 2: return 0.0, 0.0
        a = 0
        for th in self.hit[-1:]:
            a += punch(t, th, 7.0, 0.09)
        a += punch(t, self.t_shout + 0.13, 4.0, 0.08)
        return a * math.sin(t * 91), a * 0.6 * math.cos(t * 77)

    def draw(self, canvas, bg, t, dt):
        if t < self.t0 - 0.05 or t > self.t_exit + 1.2: 
            self.parts.step(dt) if t > self.t0 else None
            return
        for i, cr in self.cracks:
            if t >= self.hit[i]:
                g = ease_out_expo(seg(t, self.hit[i], self.hit[i] + 0.3))
                draw_cracks(canvas, cr, g, (1 - seg(t, self.t_exit, self.t_exit + 0.5)) * 0.9, ember=0.3 + 0.7 * math.exp(-(t - self.hit[i]) / 0.6))
        self.draw_cells(canvas, bg, t)
        self.draw_cut(canvas, t)
        if self.level >= 2:
            fl = punch(t, self.hit[-1], 0.28, 0.07)
            if fl > 0.01:
                R = self.roi; m = R.mask()
                cv2.line(m, tuple(R.q(self.A)), tuple(R.q(self.B)), 255, 40, cv2.LINE_AA, 4)
                glow(canvas, m / 255.0, R.x0, R.y0, 60, 'blood', fl * 2.4)
            if self.smoke is not None and t > self.hit[-1]:
                self.smoke.draw(canvas, t - self.hit[-1], 0.9 * (1 - seg(t, self.t_exit - 0.3, self.t_exit + 0.6)))
            if self.hit and abs(t - self.hit[-1]) < 0.5 / FPS and ('burst',) not in self.emitted:
                self.emitted.add(('burst',))
                for c in self.cells:
                    self.parts.emit(18, cell_center(*c), (0, -1), math.pi, (200, 650), (0.5, 1.1), 'blood', (2.5, 5.5), (25, 25))
                    self.parts.emit(10, cell_center(*c), (0, -1), 1.2, (60, 260), (0.6, 1.4), 'ember', (1.5, 3), (30, 30))
        dx, dy = self.shake(t)
        if dx or dy: shake_region(canvas, dx, dy, PANEL)
        self.parts.step(dt)
        self.parts.draw(canvas)
        self.draw_plaque(canvas, t)
        self.draw_shout(canvas, t)
