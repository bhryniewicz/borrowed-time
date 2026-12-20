#!/usr/bin/env python3
"""WIELKI STRZAŁ v2 – generator: nowe taśmy (out/), meta.json, podgląd w klatce gry (preview*.mp4), arkusz.
Użycie: python3 gen.py [--no-preview]
Wejście: in/base_{pl,en}.png (klatka gry), stare taśmy v1 z assets/anim/reels_bigshot/ (zostają bez zmian),
taśmy przemiany z assets/anim/reels_morph/ albo BT_MORPH_TAPES (tylko do końcówki podglądu).
W repo (art/anim_v3/reels_bonus_src/strzal_v2/) są tylko źródła i out/meta.json; taśmy PNG gra bierze z assets/anim/reels_bigshot2/."""
import sys, json, subprocess
sys.dont_write_bytecode = True
from tapes import *
import tapes as T
os.makedirs(OUT, exist_ok=True); os.makedirs(HERE + '/tmp', exist_ok=True)
V1 = REPO + '/assets/anim/reels_bigshot/'
# taśmy przemiany (tylko końcówka podglądu): w repo leżą w assets/anim/reels_morph/ (dawniej ../przemiana/tasmy w scratchpadzie)
PRZ = os.environ.get('BT_MORPH_TAPES') or REPO + '/assets/anim/reels_morph'
meta = {}

# ------------------------------------------------------------------ 1. nowe taśmy
print('taśmy…')
SEED = T.seed(); meta['seed'] = atlas(SEED, OUT + '/seed.png', cols=13)
RAYL = T.rays_logo(); meta['rays_logo'] = atlas(RAYL, OUT + '/rays_logo.png', cols=8)
Image.fromarray(RAYL[0], 'RGBA').save(OUT + '/rays_logo_static.png')
LG = {}
for lang in ('pl', 'en'):
    g = dict(impact=T.impact(lang), slam=T.slam(lang), loop=T.loop(lang), bump=T.bump(lang), melt=T.melt(lang))
    g['sub'], g['sub_digit_pos'] = T.subtitle(lang); LG[lang] = g
    meta['impact_' + lang] = atlas(g['impact'], '%s/impact_%s.png' % (OUT, lang), cols=2)
    meta['slam_' + lang] = atlas(g['slam'], '%s/slam_%s.png' % (OUT, lang), cols=10)
    meta['logo_%s_loop' % lang] = atlas(g['loop'], '%s/logo_%s_loop.png' % (OUT, lang), cols=9)
    meta['logo_bump_' + lang] = atlas(g['bump'], '%s/logo_bump_%s.png' % (OUT, lang), cols=6)
    meta['melt_' + lang] = atlas(g['melt'], '%s/melt_%s.png' % (OUT, lang), cols=8)
    meta['sub_' + lang] = atlas(g['sub'], '%s/sub_%s.png' % (OUT, lang), cols=2)
    Image.fromarray(T.static(lang), 'RGBA').save('%s/logo_%s_static.png' % (OUT, lang))
DIG = T.sub_digits(); meta['sub_digits'] = atlas(DIG, OUT + '/sub_digits.png', cols=4)
PLATE, PLATE_IN, PLATE_LOOP = T.plate()
Image.fromarray(PLATE, 'RGBA').save(OUT + '/plate.png')
meta['plate_in'] = atlas(PLATE_IN, OUT + '/plate_in.png', cols=7); meta['plate_loop'] = atlas(PLATE_LOOP, OUT + '/plate_loop.png', cols=10)
SHEAD = T.stream_head(); meta['stream_head'] = atlas(SHEAD, OUT + '/stream_head.png', cols=4)
SSPL = T.stream_splash(); meta['stream_splash'] = atlas(SSPL, OUT + '/stream_splash.png', cols=10)

# ------------------------------------------------------------------ 2. oś czasu i kotwice (sekundy od startu pokazu, px ekranu)
PX0 = 1401
STAGE_PX = (STAGE[0] * 3, STAGE[1] * 3)                # (699, 429) środek pola gry
TOP_PX = (699, 180)                                    # środek napisu po uniesieniu
SUB_OFF = (0, 186)                                     # środek podpisu względem środka napisu
PLATE_C = (700.5, 453.0)                               # środek tabliczki kwoty
PLATE_XY = (102, int(PLATE_C[1]) - (70 - T.PL_Y0) * 3)   # lewy-górny róg taśm plate*
HIT_XY = (102, int(PLATE_C[1]) - 210)                  # lewy-górny róg starej taśmy banner_hit
EYES = [(PX0 + 238, 118), (PX0 + 259, 138), (PX0 + 281, 118)]   # lewy oczodół, nos, prawy oczodół czaszki w łuku
TL = dict(fps=FPS, dim=0.55, dim_in=0.2, cell_flash=(0.0, 1 / 30.0), seed=0.2, silence=1.0, impact=1.0 + 2 / 30.0, slam=1.0 + 4 / 30.0,
          sub=1.30, lift=(1.50, 1.75), plate_in=1.60, loop_from=1.0 + 4 / 30.0 + N_SLAM / 30.0, lines=[1.75, 2.40, 3.05], line_len=0.65,
          line_sheaf=0.03, line_cell=0.05, line_cell_stagger=0.06, line_comet=(0.25, 0.50), count=0.30, final=3.70, handoff=4.40,
          stream_launch=[4.40 + (MELT_LAUNCH + j) / 30.0 for j in range(3)], stream_flight=0.30, stream_tail=40, stream_tail_dt=0.004, skull=4.90, end=5.60,
          rays_logo=dict(alpha=0.75, fade_in=0.2, fps=15, final_alpha=1.0, final_fps=30, fade_out=(4.40, 4.65)),
          flash=dict(slam=(0.30, 0.1), final=(0.34, 0.1)), shake=dict(slam=(9, 0.25), line=(3, 0.15), amount=(3, 0.12), final=(12, 0.5), skull=(4, 0.35)),
          coins=dict(g=2600, per_cell=9, final=90, final_blood=55, final_spread=0.55, flight=(0.55, 1.25), target_x=(170, 1345), target_y=(560, 1000),
                     bounce=[(0.28, 46, 0.35), (0.16, 14, 0.15)], rest=0.9, blink=0.3, spin_fps=18))
meta['_timeline'] = TL
meta['_anchors'] = dict(scale=3, stage_center=list(STAGE_PX), top_center=list(TOP_PX),
                        seed=dict(center_in_frame=[120, 120], at='stage_center'), impact=dict(screen=[0, 0]),
                        slam=dict(center_in_frame=list(SC)), logo_loop=dict(center_in_frame=list(LC)), logo_bump=dict(center_in_frame=list(BC)),
                        melt=dict(center_in_frame=list(LC), stream_sources_frame_lp=MELT_SRC, launch_frame=MELT_LAUNCH),
                        rays_logo=dict(center_in_frame=list(RC)), sub=dict(center_in_frame=[66, 10], offset_from_logo_center_px=list(SUB_OFF),
                                                                              digit_pos_lp=dict(pl=list(LG['pl']['sub_digit_pos']), en=list(LG['en']['sub_digit_pos']))),
                        plate=dict(screen=list(PLATE_XY), amount_center_screen=list(PLATE_C), amount_box_screen=[540, int(PLATE_C[1]) - 39, 321, 78]),
                        banner_hit_v1=dict(screen=list(HIT_XY)), skull_targets_screen=EYES)
json.dump(meta, open(OUT + '/meta.json', 'w'), indent=1, ensure_ascii=False)
for k, v in meta.items():
    if 'file' in v: print('  %-22s %4dx%-4d ×%2d  atlas %s  %.1f MB' % (v['file'], v['frame'][0], v['frame'][1], v['frames'], v['atlas'], v['mb']))
if '--no-preview' in sys.argv: sys.exit()

# ------------------------------------------------------------------ 3. podgląd w klatce gry (60 kl./s; taśmy 30 kl./s)
print('podgląd…')
PFPS = 60


def load(path, fw, fh, n):
    A = np.asarray(Image.open(path).convert('RGBA')); cols = A.shape[1] // fw
    return [A[(i // cols) * fh:(i // cols + 1) * fh, (i % cols) * fw:(i % cols + 1) * fw] for i in range(n)]


SHEAF = load(V1 + 'spire_sheaf.png', 128, 176, 26); WB = load(V1 + 'window_burst.png', 360, 300, 28); CB = load(V1 + 'cell_burst.png', 112, 112, 16)
RAYS = load(V1 + 'rays_loop.png', 300, 300, 24); FW = load(V1 + 'floor_wave.png', 424, 214, 22); GLOW = np.asarray(Image.open(V1 + 'frame_glow.png').convert('RGBA'))
COIN = load(V1 + 'coin_spin.png', 11, 11, 6); DROP = load(V1 + 'blood_drop.png', 5, 7, 2); SPLAT = load(V1 + 'blood_splat.png', 14, 7, 6)
GLT = load(V1 + 'glint.png', 9, 9, 5); HIT = load(V1 + 'banner_hit.png', 400, 132, 14)
SKULL = load(PRZ + '/luk_czaszka.png', 168, 180, 20); CRACK = load(PRZ + '/pekniecia.png', 173, 360, 19)
SLOTS = json.load(open(REPO + '/assets/ui/side_panel/v6/side-panel-slots.json'))
CELLS = [SLOTS['reel_%d' % i] for i in range(9)]
WC = (258.5, 405.0); SPIRE = [(85, 45), (436, 45)]; SH_TIP = (64, 150); HIT_SHEAF, HIT_WB, HIT_CB = 4, 2, 1
WB_ORG, RY_ORG, FW_ORG = (-201, 105), (-42, 105), (129, 438)
STEEL = [hexc(c) for c in ('#ffffff', '#cfe0f0', '#8fb4d8', '#5f86b8', '#3f5f8f', '#2a3f66')]
LCOL = [STEEL, RED, BONEC]


def put(dst, fr, x, y, k, alpha=1.0, flip=False):
    if flip: fr = fr[:, ::-1]
    s = up(fr, k) if k > 1 else fr
    if alpha < 1.0: s = s.copy(); s[..., 3] = (s[..., 3] * alpha).astype(np.uint8)
    blit(dst, s, x, y)


def play(dst, tape, t, t0, x, y, k, alpha=1.0, flip=False, loop=False, fps=FPS):
    i = int(math.floor((t - t0) * fps + 1e-6))
    if i < 0: return
    if loop: i %= len(tape)
    elif i >= len(tape): return
    put(dst, tape[i], x, y, k, alpha, flip)


def cell_c(i):
    x, y, w, h = CELLS[i]; return PX0 + x + w / 2.0, y + h / 2.0


def snap(v): return int(round(v / 3.0)) * 3


class Coins:
    """Emiter monet i kropli jak w v1 (w grze: cząsteczki)."""
    def __init__(s, seed=1): s.rs = np.random.RandomState(seed); s.p = []
    def emit(s, t0, sx, sy, kind='coin'):
        c = TL['coins']; rs = s.rs
        tx = c['target_x'][1] - abs(rs.normal(0, 430)); tx = min(max(tx, c['target_x'][0]), c['target_x'][1]) if tx > c['target_x'][0] else rs.uniform(*c['target_x'])
        ty = rs.uniform(*c['target_y'])
        Tt = min(c['flight'][1], c['flight'][0] + abs(tx - sx) / 2400.0 + rs.uniform(0, 0.25))
        s.p.append(dict(t0=t0, sx=sx, sy=sy, tx=tx, ty=ty, T=Tt, kind=kind, ph=rs.randint(0, 6), vx=(tx - sx) / Tt, vy=(ty - sy - 0.5 * c['g'] * Tt * Tt) / Tt))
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
            gx, gy = snap(x), snap(y)
            if p['kind'] == 'blood':
                if st == 'fly':
                    for j, (du, sz) in enumerate(((0.066, 3), (0.033, 6))):
                        uu = max(0, u - du); xx = snap(p['sx'] + p['vx'] * uu); yy = snap(p['sy'] + p['vy'] * uu + 0.5 * c['g'] * uu * uu)
                        if 0 <= yy < 1080 and 0 <= xx < 1920: dst[yy:yy + sz, xx:xx + sz] = RED[4 - j]
                    put(dst, DROP[1 if p['vy'] + c['g'] * u > 500 else 0], gx - 7, gy - 10, 3)
                else:
                    i = min(5, int(u * 20)); put(dst, SPLAT[i], gx - 21, gy - 15, 3, alpha=1.0 if u < 1.0 else max(0, (1.3 - u) / 0.3))
            else:
                if st == 'rest' and u > c['rest'] and int(u * 30) % 2: continue
                fi = 0 if st == 'rest' else (int(u * c['spin_fps']) + p['ph']) % 6
                put(dst, COIN[fi], gx - 16, gy - 16, 3)
                if st == 'bounce' and u < 0.13: put(dst, GLT[min(4, int(u * 30) + 1)], gx - 13, gy - 13, 3)
                if st == 'rest' and (int(u * 30) + p['ph'] * 5) % 28 < 3: put(dst, GLT[1 + (int(u * 30) + p['ph'] * 5) % 28], gx - 22, gy - 22, 3)


def fmt(v):
    s = '%d' % v; return '+' + (s[:-3] + ' ' + s[-3:] if len(s) > 3 else s)


def smooth(q): q = min(1.0, max(0.0, q)); return q * q * (3 - 2 * q)


def bez(p0, p1, p2, q):
    return ((1 - q) ** 2 * p0[0] + 2 * q * (1 - q) * p1[0] + q * q * p2[0], (1 - q) ** 2 * p0[1] + 2 * q * (1 - q) * p1[1] + q * q * p2[1])


SHEET_T = [0.02, 0.45, 0.80, 0.97, 1.04, 1.075, 1.11, 1.14, 1.18, 1.27, 1.45, 1.64, 1.86, 2.27, 2.93, 3.58, 3.72, 3.80, 4.05, 4.36, 4.52, 4.66, 4.80, 4.93, 5.02, 5.30, 5.55, 5.58]
SHEET_T = SHEET_T[:24]


def render(lang, path, nlines=3):
    G = LG[lang]; coins = Coins(5); F_ = TL['final']
    BASE = np.asarray(Image.open('%s/in/base_%s.png' % (HERE, lang)).convert('RGB')).copy()
    amounts = [300, 700, 1250]
    for k, L0 in enumerate(TL['lines']):
        for j in range(3):
            cx, cy = cell_c(k * 3 + j); tc = L0 + TL['line_cell'] + j * TL['line_cell_stagger']
            for n in range(TL['coins']['per_cell']): coins.emit(tc + 0.04 + n * 0.022, cx + coins.rs.uniform(-25, 25), cy + coins.rs.uniform(-25, 25))
            for n in range(3): coins.emit(tc + 0.04 + n * 0.05, cx, cy, 'blood')
    for n in range(TL['coins']['final']): coins.emit(F_ + coins.rs.uniform(0, 1) ** 1.6 * TL['coins']['final_spread'], PX0 + WC[0] + coins.rs.uniform(-130, 130), WC[1] + coins.rs.uniform(-150, 150))
    for n in range(TL['coins']['final_blood']): coins.emit(F_ + coins.rs.uniform(0, 0.4), PX0 + WC[0] + coins.rs.uniform(-130, 130), WC[1] + coins.rs.uniform(-150, 150), 'blood')
    arrive = [L0 + TL['line_comet'][1] for L0 in TL['lines']]
    sk = TL['shake']
    impulses = [(TL['slam'],) + sk['slam']] + [(L0 + TL['line_cell'] + 0.03,) + sk['line'] for L0 in TL['lines']] + [(a,) + sk['amount'] for a in arrive] + [(F_,) + sk['final'], (TL['skull'],) + sk['skull']]
    glows = [(TL['slam'], 0.8)] + [(L0 + 0.08, 0.6) for L0 in TL['lines']] + [(F_, 1.0), (F_ + 0.35, 0.8)]
    HO = TL['handoff']; RL = TL['rays_logo']
    # strugi: start na napisie (u góry), cel w czaszce
    lx0, ly0 = TOP_PX[0] - LC[0] * 3, TOP_PX[1] - LC[1] * 3
    streams = []
    for j in range(3):
        s0 = (lx0 + MELT_SRC[j][0] * 3, ly0 + MELT_SRC[j][1] * 3); e = EYES[j]
        streams.append((TL['stream_launch'][j], s0, ((s0[0] + e[0]) / 2.0, 118 - 150 - 40 * j), e))
    nfr = int((TL['end'] + 0.4) * PFPS)
    ff = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', '1920x1080', '-r', str(PFPS), '-i', '-', '-c:v', 'libx264', '-crf', '15', '-pix_fmt', 'yuv420p', '-preset', 'medium', path], stdin=subprocess.PIPE)
    keep = {}; want = set(int(round(q * PFPS)) for q in SHEET_T)
    for f in range(-int(0.5 * PFPS), nfr):
        t = f / float(PFPS) + 1e-6; d = BASE.copy()
        if TL['impact'] <= t < TL['slam']:                       # klatki uderzeniowe: cały ekran
            d = up(G['impact'][int((t - TL['impact']) * FPS)], 3)[..., :3].copy()
            ff.stdin.write(np.ascontiguousarray(d).tobytes())
            if f in want: keep[f] = d
            continue
        env = min(1.0, max(0.0, t / TL['dim_in'])) * min(1.0, max(0.0, (TL['skull'] - t) / 0.35))
        if env > 0: d[:, :PX0] = (d[:, :PX0] * (1 - TL['dim'] * env) + np.array(DEEP) * TL['dim'] * env).astype(np.uint8)
        if TL['cell_flash'][0] <= t < TL['cell_flash'][1]:       # zamarcie: trafione pola błyskają kością
            for (x, y, w, h) in CELLS: d[y:y + h, PX0 + x:PX0 + x + w] = BONE
        play(d, FW, t, F_ + 0.03, FW_ORG[0], FW_ORG[1], 3)
        # panel: promienie zza siatki i światła ramy (v1)
        ra = 0.0 if t < TL['slam'] else min(0.55, (t - TL['slam']) / 0.3 * 0.55)
        if t >= F_: ra = 1.0
        ra *= min(1.0, max(0.0, (HO + 0.3 - t) / 0.3))
        if ra > 0: play(d, RAYS, t, 0, PX0 + RY_ORG[0], RY_ORG[1], 2, alpha=ra, loop=True, fps=12 if t < F_ else 24)
        ga = max([a * math.exp(-(t - t0) / 0.16) for (t0, a) in glows if t >= t0] + [0.0])
        if F_ <= t < HO: ga = max(ga, 0.28 + 0.14 * math.sin((t - F_) * 14))
        if ga > 0.02: put(d, GLOW, PX0, 0, 1, alpha=min(1.0, ga))
        for k, L0 in enumerate(TL['lines']):                     # zaznaczenie linii (w grze: animacje symboli)
            if L0 <= t < HO:
                for j in range(3):
                    x, y, w, h = CELLS[k * 3 + j]; u = t - L0 - j * TL['line_cell_stagger']
                    if u < TL['line_cell']: continue
                    c = LCOL[k][1] if (int(u * 6) % 2 == 0 or t >= F_) else LCOL[k][2]
                    if t >= F_ and int((t - F_) * 10 + k) % 3 == 0: c = WHITE
                    for o in range(4): cv2.rectangle(d, (PX0 + x - 1 - o, y - 1 - o), (PX0 + x + w + o, y + h + o), c if o < 3 else VOID, 1)
        for k, L0 in enumerate(TL['lines']):
            for j in range(3):
                cx, cy = cell_c(k * 3 + j)
                play(d, CB, t, L0 + TL['line_cell'] + j * TL['line_cell_stagger'] - HIT_CB / FPS, int(cx) - 112, int(cy) - 112, 2)
            for sdi in ([0], [1], [0, 1])[k]:
                play(d, SHEAF, t, L0 + TL['line_sheaf'], PX0 + SPIRE[sdi][0] - SH_TIP[0] * 2, SPIRE[sdi][1] - SH_TIP[1] * 2, 2, flip=bool(sdi))
        play(d, WB, t, F_ - HIT_WB / FPS, PX0 + WB_ORG[0], WB_ORG[1], 2)
        for dt in (-HIT_SHEAF / FPS, 0.3):
            for sdi in (0, 1):
                play(d, SHEAF, t, F_ + dt + sdi * 0.05 * (dt > 0), PX0 + SPIRE[sdi][0] - SH_TIP[0] * 2, SPIRE[sdi][1] - SH_TIP[1] * 2, 2, flip=bool(sdi))
        # początek przemiany (dla kontekstu): czaszka w łuku i pęknięcia
        play(d, CRACK, t, TL['skull'], PX0, 0, 3)
        if t >= TL['skull'] - 1 / 30.0:
            i = int((t - TL['skull'] + 1 / 30.0) * FPS); i = i if i < 18 else 18 + (i - 18) % 2
            put(d, SKULL[i], PX0 + 176, 56, 1)
        coins.draw(d, t)
        # zalążek
        play(d, SEED, t, TL['seed'], STAGE_PX[0] - 360, STAGE_PX[1] - 360, 3)
        # pozycja napisu
        q = smooth((t - TL['lift'][0]) / (TL['lift'][1] - TL['lift'][0]))
        lcx, lcy = STAGE_PX[0], snap(lerp(STAGE_PX[1], TOP_PX[1], q))
        # promienie za napisem
        if t >= TL['slam']:
            al = min(RL['alpha'], (t - TL['slam']) / RL['fade_in'] * RL['alpha']) if t < F_ else RL['final_alpha']
            al *= min(1.0, max(0.0, (RL['fade_out'][1] - t) / (RL['fade_out'][1] - RL['fade_out'][0])))
            ph = (min(t, F_) - TL['slam']) * RL['fps'] + max(0.0, t - F_) * RL['final_fps']
            if al > 0: put(d, RAYL[int(ph) % N_RAYS], lcx - RC[0] * 3, lcy - RC[1] * 3, 3, alpha=al)
        # tabliczka kwoty
        if TL['plate_in'] <= t < HO:
            i = int((t - TL['plate_in']) * FPS)
            put(d, PLATE_IN[i] if i < 7 else PLATE_LOOP[(i - 7) % 60], PLATE_XY[0], PLATE_XY[1], 3)
        elif HO <= t < HO + 7 / 30.0: put(d, PLATE_IN[6 - int((t - HO) * FPS)], PLATE_XY[0], PLATE_XY[1], 3)
        pcx, pcy = PLATE_C
        if arrive[0] <= t < HO:
            k = max(i for i in range(3) if t >= arrive[i]); u = t - arrive[k]
            v0 = amounts[k - 1] if k else 0; v = v0 + (amounts[k] - v0) * ease_out(u / TL['count'])
            sc = 3 if (u < 0.1 or 0 <= t - F_ < 0.13) else 2
            sp_ = OB.amount_sprite(fmt(int(round(v / 5.0) * 5)), sc)
            if 0 <= t - F_ < 0.07 or u < 0.034: sp_ = sp_.copy(); sp_[(sp_[..., 1] > 150) & (sp_[..., 3] == 255), :3] = (255, 255, 255)
            put(d, sp_, int(pcx / 3 - sp_.shape[1] / 2.0) * 3, int(pcy / 3 - sp_.shape[0] / 2.0) * 3 + (3 if sc == 2 else 0), 3)
        # napis: wbicie → pętla → topnienie
        if TL['slam'] <= t < TL['loop_from']: put(d, G['slam'][int((t - TL['slam']) * FPS)], lcx - SC[0] * 3, lcy - SC[1] * 3, 3)
        elif TL['loop_from'] <= t < HO: put(d, G['loop'][int((t - TL['loop_from']) * 15) % N_LOOP], lcx - LC[0] * 3, lcy - LC[1] * 3, 3)
        elif HO <= t: play(d, G['melt'], t, HO, lcx - LC[0] * 3, lcy - LC[1] * 3, 3)
        # podpis
        if TL['sub'] <= t < HO + 2 / 30.0:
            sx_, sy_ = lcx + SUB_OFF[0] - 66 * 3, lcy + SUB_OFF[1] - 10 * 3
            if t < TL['sub'] + 2 / 30.0 or t >= HO: put(d, G['sub'][0], sx_, sy_, 3)
            else:
                put(d, G['sub'][1], sx_, sy_, 3); put(d, DIG[nlines - 2], sx_ + G['sub_digit_pos'][0] * 3, sy_ + G['sub_digit_pos'][1] * 3, 3)
        # uderzenie napisu przy doliczeniu i w finale
        for a_ in arrive + [F_]: play(d, G['bump'], t, a_, lcx - BC[0] * 3, lcy - BC[1] * 3, 3)
        # komety linia → tabliczka
        for k, L0 in enumerate(TL['lines']):
            c0, c1 = L0 + TL['line_comet'][0], L0 + TL['line_comet'][1]
            sx, sy = cell_c(k * 3 + 1); mx, my = (sx + pcx) / 2, min(sy, pcy) - 150
            for j in range(9, -1, -1):
                q = (t - j * 0.012 - c0) / (c1 - c0)
                if not (0 <= q <= 1): continue
                q = q * q * (3 - 2 * q) * 0.5 + q * 0.5
                x, y = bez((sx, sy), (mx, my), (pcx, pcy), q)
                x, y = int(x / 3) * 3, int(y / 3) * 3; r = [9, 9, 6, 6, 6, 3, 3, 3, 3, 3][j]; col = LCOL[k][min(5, 1 + j // 2)]
                d[max(0, y - r):y + r + 3, max(0, x - r):x + r + 3] = WHITE if j == 0 else col
                if j == 0:
                    d[max(0, y - 21):y + 24, x:x + 3] = LCOL[k][1]; d[y:y + 3, max(0, x - 21):x + 24] = LCOL[k][1]; d[max(0, y - 6):y + 9, max(0, x - 6):x + 9] = WHITE
        for a_ in arrive + [F_]: play(d, HIT, t, a_, HIT_XY[0], HIT_XY[1], 3)
        # strugi krwi: głowa + ogon po łuku
        for (t0, p0, p1, p2) in streams:
            pts = []
            for j in range(TL['stream_tail'], -1, -1):
                u = (t - j * TL['stream_tail_dt'] - t0) / TL['stream_flight']
                if 0 <= u <= 1: pts.append((j,) + tuple(snap(v) for v in bez(p0, p1, p2, u ** 1.5)))
            for ps in (0, 1):                                    # ogon: najpierw ciemny obrys, potem krew
                for (j, x, y) in pts:
                    if j == 0: continue
                    r = 9 if j < 12 else 6 if j < 26 else 3; col = RED[3] if j < 12 else RED[4] if j < 26 else RED[5]
                    if ps == 0: r += 3; col = VOID
                    if 0 <= y - r and y + r + 3 < 1080 and 0 <= x - r and x + r + 3 < 1920: d[y - r:y + r + 3, x - r:x + r + 3] = col
            for (j, x, y) in pts:
                if j == 0: put(d, SHEAD[int((t - t0) * 20) % 4], x - 24, y - 24, 3)
            play(d, SSPL, t, t0 + TL['stream_flight'], p2[0] - 84, p2[1] - 84, 3)
        # błysk ekranu (kość) i wstrząs
        for (t0, (a, ln)) in ((TL['slam'], TL['flash']['slam']), (F_, TL['flash']['final'])):
            if 0 <= t - t0 < ln: fa = a * (1 - (t - t0) / ln); d[:] = (d * (1 - fa) + np.array(BONE) * fa).astype(np.uint8)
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


ONLY = [a.split('=')[1] for a in sys.argv if a.startswith('--lang=')]
for lang, name in (('pl', 'preview.mp4'), ('en', 'preview_en.mp4')):
    if ONLY and lang not in ONLY: continue
    keep = render(lang, HERE + '/' + name, nlines=3)
    tiles = [np.asarray(Image.fromarray(keep[int(round(t * PFPS))]).resize((960, 540), Image.LANCZOS)) for t in SHEET_T]
    S = np.zeros((6 * 540, 4 * 960, 3), np.uint8)
    for i, tl in enumerate(tiles): S[(i // 4) * 540:(i // 4 + 1) * 540, (i % 4) * 960:(i % 4 + 1) * 960] = tl
    Image.fromarray(S).save(HERE + ('/sheet.png' if lang == 'pl' else '/sheet_en.png'))
    for r in range(3): Image.fromarray(S[r * 1080:(r + 1) * 1080]).resize((1920, 540), Image.LANCZOS).save('%s/tmp/sheet_%s_%d.png' % (HERE, lang, r))
print('gotowe')
