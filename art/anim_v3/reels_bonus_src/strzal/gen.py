#!/usr/bin/env python3
"""WIELKI STRZAŁ – generator: taśmy (out/), meta.json, podgląd w klatce gry (preview*.mp4), arkusze.
Użycie: python3 gen.py [--no-preview]"""
import json, subprocess, shutil
from fxlib import *
import banner as B, machine as M
SCR = os.environ.get('BT_BONUS_SCR') or os.path.normpath(HERE + '/../_wejscie')   # dawniej scratchpad sesji
os.makedirs(OUT, exist_ok=True); os.makedirs(HERE + '/tmp', exist_ok=True)
meta = {}

# ------------------------------------------------------------------ 1. taśmy
print('taśmy…')
BAN = {}
for lang, txt in (('pl', 'WIELKI STRZAŁ!'), ('en', 'BIG SHOT!')):
    b = B.Banner(txt); BAN[lang] = dict(intro=b.intro(), loop=b.loop(), outro=b.outro(), obj=b)
    for ph in ('intro', 'loop', 'outro'):
        meta['banner_%s_%s' % (lang, ph)] = atlas(BAN[lang][ph], '%s/banner_%s_%s.png' % (OUT, lang, ph), cols=10)
    st = new(B.BW, B.BH); b.draw_orn(st); b.draw_plate(st)
    for i in range(len(b.L)): b.letter(st, i)
    Image.fromarray(st, 'RGBA').save('%s/banner_%s_static.png' % (OUT, lang))
HIT = BAN['pl']['obj'].hit(); meta['banner_hit'] = atlas(HIT, OUT + '/banner_hit.png', cols=7)
SHEAF = M.sheaf(); meta['spire_sheaf'] = atlas(SHEAF, OUT + '/spire_sheaf.png', cols=13)
WB = M.window_burst(); meta['window_burst'] = atlas(WB, OUT + '/window_burst.png', cols=7)
CB = M.cell_burst(); meta['cell_burst'] = atlas(CB, OUT + '/cell_burst.png', cols=8)
RAYS = M.rays(); meta['rays_loop'] = atlas(RAYS, OUT + '/rays_loop.png', cols=8)
GLOW = M.frame_glow(); Image.fromarray(GLOW, 'RGBA').save(OUT + '/frame_glow.png')
FW = M.floor_wave(); meta['floor_wave'] = atlas(FW, OUT + '/floor_wave.png', cols=8)
SPR = M.sprites()
COIN = SPR['coin']; DROP = M.pad_to(SPR['drop']); SPLAT = SPR['splat']
meta['coin_spin'] = atlas(COIN, OUT + '/coin_spin.png'); meta['blood_drop'] = atlas(DROP, OUT + '/blood_drop.png'); meta['blood_splat'] = atlas(SPLAT, OUT + '/blood_splat.png')
GL = []
for r in (1, 3, 4, 2, 1):
    g = new(9, 9); (star if r >= 3 else plus)(g, 4, 4, r, GOLD[1]); GL.append(g)
meta['glint'] = atlas(GL, OUT + '/glint.png')

# ------------------------------------------------------------------ 2. oś czasu (sekundy od startu wielkiej wygranej)
TL = dict(fps=FPS, screen_flash=dict(boom=0.22, final=0.34, len=0.1), shake=dict(boom=(6, 0.22), line=(3, 0.15), amount=(3, 0.12), final=(12, 0.5)), banner_in=0.0, boom=B.HIT_IN / FPS, loop_from=B.N_IN / FPS, lines=[0.9, 2.4, 3.9], line_len=1.5, final=5.4, banner_out=6.9, end=6.9 + B.N_OUT / FPS,
          line_cell_burst=0.10, line_cell_stagger=0.06, line_sheaf=0.05, line_comet=(0.35, 0.70), dim=0.32,
          coins=dict(g=2600, per_cell=9, final=90, final_blood=55, final_spread=0.55, flight=(0.55, 1.25), target_x=(170, 1345), target_y=(480, 1000),
                     bounce=[(0.28, 46, 0.35), (0.16, 14, 0.15)], rest=0.9, blink=0.3, spin_fps=18))
BX, BY = 102, 0                              # róg płótna napisu na ekranie (×3)
PX0 = M.PANEL_X
meta['_timeline'] = TL
meta['_anchors'] = dict(banner=dict(screen=[BX, BY], scale=3, amount_center_screen=[BX + B.PCX * 3, BY + B.PCY * 3], amount_box_screen=[BX + B.PLATE[0] * 3, BY + B.PLATE[1] * 3, B.PLATE[2] * 3, B.PLATE[3] * 3]),
                        spire_sheaf=dict(scale=2, tip_in_frame=list(M.SH_TIP), spire_tips_panel=M.SPIRE, hit_frame=M.HIT_SHEAF),
                        window_burst=dict(scale=2, panel=list(M.WB_ORG), hit_frame=M.HIT_WB), cell_burst=dict(scale=2, center_in_frame=[56, 56], hit_frame=M.HIT_CB),
                        rays_loop=dict(scale=2, panel=list(M.RY_ORG)), frame_glow=dict(scale=1, panel=[0, 0]), floor_wave=dict(scale=3, screen=list(M.FW_ORG), hit_frame=0),
                        banner_intro_hit_frame=B.HIT_IN)
json.dump(meta, open(OUT + '/meta.json', 'w'), indent=1, ensure_ascii=False)
for k, v in meta.items():
    if 'file' in v: print('  %-22s %4dx%-4d ×%2d  atlas %s  %.1f MB' % (v['file'], v['frame'][0], v['frame'][1], v['frames'], v['atlas'], v['mb']))
if '--no-preview' in sys.argv: sys.exit()

# ------------------------------------------------------------------ 3. podgląd w klatce gry
print('podgląd…')
GS = 519 / 869.0
SYMS = ['crown'] * 3 + ['skull'] * 3 + ['blood'] * 3
LCOL = [GOLD, BONEC, RED]
def base_frame():
    fr = np.asarray(Image.open(SCR + '/bonus_art/_robocze/fr_9.png').convert('RGB')).copy()
    top = np.asarray(Image.open(REPO + '/assets/ui/side_panel/v6/side-panel-top.png').convert('RGBA'))
    fr[195:600, PX0:PX0 + 440] = top[195:600, 0:440, :3]
    for i, k in enumerate(SYMS):
        s = Image.open(SCR + '/mock_symbols_final/%s.png' % k).convert('RGBA'); s = np.asarray(s.resize((round(s.width * GS), round(s.height * GS)), Image.LANCZOS))
        x, y, w, h = M.CELLS[i]; blit(fr, s, PX0 + x + (w - s.shape[1]) // 2, y + (h - s.shape[0]) // 2)
    return fr
BASE = base_frame()
Image.fromarray(BASE).save(HERE + '/tmp/base.png')


def put(dst, fr, x, y, k, alpha=1.0, flip=False):
    if flip: fr = fr[:, ::-1]
    s = up(fr, k)
    if alpha < 1.0: s = s.copy(); s[..., 3] = (s[..., 3] * alpha).astype(np.uint8)
    blit(dst, s, x, y)


def play(dst, tape, t, t0, x, y, k, alpha=1.0, flip=False, loop=False, fps=FPS):
    i = int(math.floor((t - t0) * fps + 1e-6))
    if i < 0: return
    if loop: i %= len(tape)
    elif i >= len(tape): return
    put(dst, tape[i], x, y, k, alpha, flip)


def cell_c(i):
    x, y, w, h = M.CELLS[i]; return PX0 + x + w / 2.0, y + h / 2.0


class Coins:
    """Symulacja emitera wg opisu z README (to, co w grze zrobią cząsteczki)."""
    def __init__(s, seed=1): s.rs = np.random.RandomState(seed); s.p = []
    def emit(s, t0, sx, sy, kind='coin'):
        c = TL['coins']; rs = s.rs
        tx = c['target_x'][1] - abs(rs.normal(0, 430)); tx = min(max(tx, c['target_x'][0]), c['target_x'][1]) if tx > c['target_x'][0] else rs.uniform(*c['target_x'])
        ty = rs.uniform(*c['target_y'])
        T = min(c['flight'][1], c['flight'][0] + abs(tx - sx) / 2400.0 + rs.uniform(0, 0.25))
        s.p.append(dict(t0=t0, sx=sx, sy=sy, tx=tx, ty=ty, T=T, kind=kind, ph=rs.randint(0, 6), vx=(tx - sx) / T, vy=(ty - sy - 0.5 * c['g'] * T * T) / T))
    def draw(s, dst, t):
        c = TL['coins']; items = []
        for p in s.p:
            u = t - p['t0']
            if u < 0: continue
            if u < p['T']:
                x = p['sx'] + p['vx'] * u; y = p['sy'] + p['vy'] * u + 0.5 * c['g'] * u * u
                items.append((2000 + p['ty'], p, x, y, 'fly', u)); continue
            u2 = u - p['T']
            if p['kind'] == 'blood':
                if u2 < 1.3: items.append((p['ty'], p, p['tx'], p['ty'], 'splat', u2))
                continue
            x = p['tx']; y = p['ty']; st = 'rest'
            for (d, h, kx) in c['bounce']:
                if u2 < d:
                    q = u2 / d; y = p['ty'] - h * 4 * q * (1 - q); x += p['vx'] * kx * u2; st = 'bounce'; break
                x += p['vx'] * kx * d; u2 -= d
            if st == 'rest' and u2 > c['rest'] + c['blink']: continue
            items.append((p['ty'] if st == 'rest' else 2000 + p['ty'], p, x, y, st, u2))
        for (_, p, x, y, st, u) in sorted(items, key=lambda q: q[0]):
            gx, gy = int(round(x / 3.0)) * 3, int(round(y / 3.0)) * 3
            if p['kind'] == 'blood':
                if st == 'fly':
                    for j, (du, sz) in enumerate(((0.066, 3), (0.033, 6))):
                        uu = max(0, u - du); xx = p['sx'] + p['vx'] * uu; yy = p['sy'] + p['vy'] * uu + 0.5 * c['g'] * uu * uu
                        xx, yy = int(round(xx / 3.0)) * 3, int(round(yy / 3.0)) * 3
                        dst[max(0, yy):yy + sz, max(0, xx):xx + sz] = RED[4 - j] if 0 <= yy < 1080 and 0 <= xx < 1920 else 0
                    put(dst, DROP[1 if p['vy'] + c['g'] * u > 500 else 0], gx - 7, gy - 10, 3)
                else:
                    i = min(5, int(u * 20)); put(dst, SPLAT[i], gx - 21, gy - 15, 3, alpha=1.0 if u < 1.0 else max(0, (1.3 - u) / 0.3))
            else:
                if st == 'rest' and u > c['rest'] and int(u * 30) % 2: continue
                fi = 0 if st == 'rest' else (int(u * c['spin_fps']) + p['ph']) % 6
                put(dst, COIN[fi], gx - 16, gy - 16 - (0 if st != 'rest' else 0), 3)
                if st == 'bounce' and u < 0.13: put(dst, GL[min(4, int(u * 30) + 1)], gx - 13, gy - 13, 3)
                if st == 'rest' and (int(u * 30) + p['ph'] * 5) % 28 < 3: put(dst, GL[1 + (int(u * 30) + p['ph'] * 5) % 28], gx - 22, gy - 22, 3)


def fmt(v):
    s = '%d' % v; return '+' + (s[:-3] + ' ' + s[-3:] if len(s) > 3 else s)


SHEET_T = [0.07, 0.27, 0.43, 0.5, 0.57, 0.77, 1.07, 1.3, 1.6, 2.6, 4.15, 4.6, 5.4, 5.47, 5.6, 5.8, 6.1, 6.5, 6.93, 7.1]
ONLY = None


def render(lang, path):
    Bn = BAN[lang]; coins = Coins(5)
    amounts = [300, 700, 1250]
    for k, L0 in enumerate(TL['lines']):
        for j in range(3):
            cx, cy = cell_c(k * 3 + j)
            for n in range(TL['coins']['per_cell']): coins.emit(L0 + TL['line_cell_burst'] + j * TL['line_cell_stagger'] + 0.04 + n * 0.022, cx + coins.rs.uniform(-25, 25), cy + coins.rs.uniform(-25, 25))
            for n in range(3): coins.emit(L0 + TL['line_cell_burst'] + j * 0.06 + 0.04 + n * 0.05, cx, cy, 'blood')
    F = TL['final']
    for n in range(TL['coins']['final']): coins.emit(F + coins.rs.uniform(0, 1) ** 1.6 * TL['coins']['final_spread'], PX0 + M.WC[0] + coins.rs.uniform(-130, 130), M.WC[1] + coins.rs.uniform(-150, 150))
    for n in range(TL['coins']['final_blood']): coins.emit(F + coins.rs.uniform(0, 0.4), PX0 + M.WC[0] + coins.rs.uniform(-130, 130), M.WC[1] + coins.rs.uniform(-150, 150), 'blood')
    arrive = [L0 + TL['line_comet'][1] for L0 in TL['lines']]
    impulses = [(TL['boom'], 6, 0.22)] + [(L0 + TL['line_cell_burst'] + 0.03, 3, 0.15) for L0 in TL['lines']] + [(a, 3, 0.12) for a in arrive] + [(F, 12, 0.5)]
    glows = [(TL['boom'], 0.8)] + [(L0 + 0.13, 0.6) for L0 in TL['lines']] + [(F, 1.0), (F + 0.35, 0.8)]
    nfr = int((TL['end'] + 0.5) * FPS)
    ff = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', '1920x1080', '-r', str(FPS), '-i', '-', '-c:v', 'libx264', '-crf', '15', '-pix_fmt', 'yuv420p', '-preset', 'medium', path], stdin=subprocess.PIPE)
    keep = {}; want = set(int(round(q * FPS)) for q in SHEET_T) | set(range(*ONLY)) if ONLY else set(int(round(q * FPS)) for q in SHEET_T)
    for f in range(-12, nfr):
        t = f / float(FPS); d = BASE.copy()
        env = min(1.0, max(0.0, t / 0.3)) * min(1.0, max(0.0, (TL['end'] - t) / 0.3))
        if env > 0: d[:, :PX0] = (d[:, :PX0] * (1 - TL['dim'] * env) + np.array(DEEP) * TL['dim'] * env).astype(np.uint8)
        # posadzka
        play(d, FW, t, F + 0.03, M.FW_ORG[0], M.FW_ORG[1], 3)
        # panel: promienie, błysk ramy
        ra = 0.0 if t < TL['boom'] else min(0.55, (t - TL['boom']) / 0.3 * 0.55)
        if t >= F: ra = 1.0
        ra *= min(1.0, max(0.0, (TL['end'] - 0.1 - t) / 0.3))
        if ra > 0: play(d, RAYS, t, 0, PX0 + M.RY_ORG[0], M.RY_ORG[1], 2, alpha=ra, loop=True, fps=12 if t < F else 24)
        ga = max([a * math.exp(-(t - t0) / 0.16) for (t0, a) in glows if t >= t0] + [0.0])
        if F <= t < TL['banner_out']: ga = max(ga, 0.28 + 0.14 * math.sin((t - F) * 14))
        if ga > 0.02: put(d, GLOW, PX0, 0, 1, alpha=min(1.0, ga))
        # podświetlenie linii (w grze: istniejące animacje symboli – tu tylko zaznaczenie)
        for k, L0 in enumerate(TL['lines']):
            if L0 <= t < (L0 + TL['line_len'] if t < F else TL['banner_out']):
                for j in range(3):
                    x, y, w, h = M.CELLS[k * 3 + j]; u = t - L0 - j * TL['line_cell_stagger']
                    if u < TL['line_cell_burst']: continue
                    c = LCOL[k][1] if (int(u * 6) % 2 == 0 or t >= F) else LCOL[k][2]
                    if t >= F and int((t - F) * 10 + k) % 3 == 0: c = WHITE
                    for o in range(4): cv2.rectangle(d, (PX0 + x - 1 - o, y - 1 - o), (PX0 + x + w + o, y + h + o), c if o < 3 else VOID, 1)
        for k, L0 in enumerate(TL['lines']):
            for j in range(3):
                cx, cy = cell_c(k * 3 + j)
                play(d, CB, t, L0 + TL['line_cell_burst'] + j * TL['line_cell_stagger'] - M.HIT_CB / FPS, int(cx) - 112, int(cy) - 112, 2)
            for sdi in ([0], [1], [0, 1])[k]:
                play(d, SHEAF, t, L0 + TL['line_sheaf'], PX0 + M.SPIRE[sdi][0] - M.SH_TIP[0] * 2, M.SPIRE[sdi][1] - M.SH_TIP[1] * 2, 2, flip=bool(sdi))
        play(d, WB, t, F - M.HIT_WB / FPS, PX0 + M.WB_ORG[0], M.WB_ORG[1], 2)
        for dt in (-M.HIT_SHEAF / FPS, 0.3, 0.62):
            for sdi in (0, 1):
                play(d, SHEAF, t, F + dt + sdi * 0.05 * (dt > 0), PX0 + M.SPIRE[sdi][0] - M.SH_TIP[0] * 2, M.SPIRE[sdi][1] - M.SH_TIP[1] * 2, 2, flip=bool(sdi))
        coins.draw(d, t)
        # napis
        bt = t - TL['banner_in']
        if 0 <= bt < TL['loop_from']: put(d, Bn['intro'][int(bt * FPS + 1e-6)], BX, BY, 3)
        elif TL['loop_from'] <= t < TL['banner_out']: put(d, Bn['loop'][int((t - TL['loop_from']) * FPS + 1e-6) % B.N_LOOP], BX, BY, 3)
        elif TL['banner_out'] <= t < TL['end']: put(d, Bn['outro'][min(B.N_OUT - 1, int((t - TL['banner_out']) * FPS + 1e-6))], BX, BY, 3)
        # kwota (w grze Label) + komety z linii do tabliczki
        pcx, pcy = BX + B.PCX * 3, BY + B.PCY * 3
        if arrive[0] <= t < TL['banner_out'] + 2 / FPS:
            k = max(i for i in range(3) if t >= arrive[i]); u = t - arrive[k]
            v0 = amounts[k - 1] if k else 0; v = v0 + (amounts[k] - v0) * ease_out(u / 0.45)
            sc = 3 if (u < 0.1 or 0 <= t - F < 0.13) else 2
            sp = B.amount_sprite(fmt(int(round(v / 5.0) * 5)), sc)
            if 0 <= t - F < 0.07 or u < 0.034: sp = sp.copy(); sp[(sp[..., 1] > 150) & (sp[..., 3] == 255), :3] = (255, 255, 255)
            put(d, sp, int(pcx / 3 - sp.shape[1] / 2.0) * 3, int(pcy / 3 - sp.shape[0] / 2.0) * 3 + (3 if sc == 2 else 0), 3)
        for k, L0 in enumerate(TL['lines']):
            c0, c1 = L0 + TL['line_comet'][0], L0 + TL['line_comet'][1]
            sx, sy = cell_c(k * 3 + 1); mx, my = (sx + pcx) / 2, min(sy, pcy) - 150
            for j in range(9, -1, -1):
                q = (t - j * 0.012 - c0) / (c1 - c0)
                if not (0 <= q <= 1): continue
                q = q * q * (3 - 2 * q) * 0.5 + q * 0.5
                x = (1 - q) ** 2 * sx + 2 * q * (1 - q) * mx + q * q * pcx; y = (1 - q) ** 2 * sy + 2 * q * (1 - q) * my + q * q * pcy
                x, y = int(x / 3) * 3, int(y / 3) * 3; r = [9, 9, 6, 6, 6, 3, 3, 3, 3, 3][j]; col = LCOL[k][min(5, 1 + j // 2)]
                d[max(0, y - r):y + r + 3, max(0, x - r):x + r + 3] = WHITE if j == 0 else col
                if j == 0:
                    d[max(0, y - 21):y + 24, x:x + 3] = LCOL[k][1]; d[y:y + 3, max(0, x - 21):x + 24] = LCOL[k][1]; d[max(0, y - 6):y + 9, max(0, x - 6):x + 9] = WHITE
        for a_ in arrive: play(d, HIT, t, a_, BX, BY, 3)
        play(d, HIT, t, F, BX, BY, 3)
        # błysk ekranu i wstrząs
        for (t0, a) in ((TL['boom'], 0.22), (F, 0.34)):
            if 0 <= t - t0 < 0.1: fa = a * (1 - (t - t0) / 0.1); d[:] = (d * (1 - fa) + np.array(WHITE) * fa).astype(np.uint8)
        sx_ = sy_ = 0
        for (t0, amp, dur) in impulses:
            if 0 <= t - t0 < dur:
                kf = int((t - t0) * FPS); a_ = amp * (1 - (t - t0) / dur)
                sx_ += int(round(a_ * math.cos(kf * 2.4) / 3.0)) * 3; sy_ += int(round(a_ * math.sin(kf * 3.1 + 1) / 3.0)) * 3
        if sx_ or sy_: d = cv2.warpAffine(d, np.float32([[1, 0, sx_], [0, 1, sy_]]), (1920, 1080), borderMode=cv2.BORDER_REPLICATE)
        ff.stdin.write(np.ascontiguousarray(d).tobytes())
        if f in want: keep[f] = d
    ff.stdin.close(); ff.wait()
    return keep


for lang, name in (('pl', 'preview.mp4'), ('en', 'preview_en.mp4')):
    keep = render(lang, HERE + '/' + name)
    for f_, d_ in keep.items(): Image.fromarray(d_).save('%s/tmp/k_%s_%03d.png' % (HERE, lang, f_))
    if lang == 'pl':
        tiles = [np.asarray(Image.fromarray(keep[int(round(t * FPS))]).resize((960, 540), Image.LANCZOS)) for t in SHEET_T]
        S = np.zeros((5 * 540, 4 * 960, 3), np.uint8)
        for i, tl in enumerate(tiles): S[(i // 4) * 540:(i // 4 + 1) * 540, (i % 4) * 960:(i % 4 + 1) * 960] = tl
        Image.fromarray(S).save(HERE + '/sheet.png')
        Image.fromarray(S).resize((1920, 1350), Image.LANCZOS).save(HERE + '/tmp/sheet_small.png')
print('gotowe')
