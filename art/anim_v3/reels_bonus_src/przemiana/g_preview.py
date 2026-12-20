"""Podgląd w klatce gry: zwykła maszyna -> przemiana -> spoczynek maszyny bonusowej -> powrót. 60 kl./s, 1920x1080.
Składa taśmy DOKŁADNIE tak, jak opisano w README (ta funkcja jest wzorcem dla silnika)."""
import subprocess
from g_common import *

S = SLOTS
T_PRE, T_IDLE, T_POST = 1.0, 3.4, 0.8
SKULL_CELLS = [3, 4, 5]
NORMAL_SYMS = ['blood', 'key', 'crown', 'skull', 'skull', 'skull', 'soul', 'hourglass', 'blood']
AFTER_SYMS = ['key', 'soul', 'blood', 'crown', 'blood', 'hourglass', 'seal', 'key', 'soul']
BONUS_SYMS = ['big_blood', 'schematic', 'big_souls', 'scar', 'jackpot', 'big_sand', 'big_souls', 'big_blood', 'schematic']
ARCH_EYES = [(237, 120), (281, 120)]
KNOB_C = (int(round(S['lever_knob_c'][0])), int(round(S['lever_knob_c'][1])))
# punkty błysków spoczynkowych (px gry względem panelu)
GLINT_PTS = [(84, 41), (435, 41), (258, 9), (104, 234), (208, 234), (308, 234), (413, 234), (104, 350), (413, 350), (208, 458), (308, 458),
             (104, 578), (413, 578), (168, 640), (350, 640), (258, 83)]
BEAM_XS = [6, 15, 27, 34, 52, 61, 78, 96, 103, 121, 133, 150, 158, 171]
BEAM_LN = [9, 20, 6, 13, 26, 8, 12, 5, 17, 9, 30, 7, 14, 10]
DRIP_TIPS = [(int(round((55 + x) * 3 * K)), int(round((123 + l) * 3 * GH / H)) + 1) for x, l in zip(BEAM_XS, BEAM_LN)]
DRIP_FLOOR = 349


def game_frame():
    p = TMP + '/game0.png'
    if not os.path.exists(p) and not os.path.exists(SCR + '/gra_v3/probny_spin_z_wygrana.mp4'):
        p = HERE + '/../sym_scar_jackpot/_game.png'      # ta sama klatka (1 s) z nagrania gry
    if not os.path.exists(p):
        subprocess.check_call(['ffmpeg', '-v', 'error', '-y', '-ss', '1', '-i', SCR + '/gra_v3/probny_spin_z_wygrana.mp4', '-frames:v', '1', p])
    return np.asarray(Image.open(p).convert('RGB')).copy()


def build_panels(bg):
    top = Image.open(REPO + '/assets/ui/side_panel/v6/side-panel-top.png').convert('RGBA')
    bot = Image.open(REPO + '/assets/ui/side_panel/v6/side-panel-bottom.png').convert('RGBA')
    nf = Image.new('RGBA', (GW, GH)); nf.paste(top, (0, 0)); nf.paste(bot, (0, 956))
    bf = Image.open(ART + '/best/side-panel-frame.png').convert('RGBA')
    hud = np.zeros((GH, GW, 4), np.uint8)
    g = bg[:, PANEL_X:PANEL_X + GW]
    for (x, y, w, h) in ([150, 610, 225, 70], [113, 763, 300, 60]):
        reg = g[y:y + h, x:x + w]; m = reg.astype(int).sum(-1) > 330
        hud[y:y + h, x:x + w][m] = np.concatenate([reg[m], np.full((m.sum(), 1), 255, np.uint8)], -1)
    hud = Image.fromarray(hud, 'RGBA')

    def mk(frame, syms, bonus):
        im = frame.copy()
        for i, k in enumerate(syms):
            if bonus:
                s = Image.open(ART + '/sym_%s.png' % k).convert('RGBA'); s = s.resize((round(s.width * K), round(s.height * K)), Image.LANCZOS)
            else:
                s = Image.open(REPO + '/assets/ui/reels/sym_%s.png' % k).convert('RGBA')
            x, y, w, h = S['reel_%d' % i]
            im.alpha_composite(s, (x + (w - s.width) // 2, y + (h - s.height) // 2))
        d = (ART + '/best/') if bonus else (REPO + '/assets/ui/side_panel/v6/')
        for n, k in (('side-panel-lever.png', 'lever_rod'), ('side-panel-lever-knob.png', 'lever_knob')):
            im.alpha_composite(Image.open(d + n).convert('RGBA'), (S[k][0], S[k][1]))
        im.alpha_composite(hud)
        return np.asarray(im.convert('RGB')).copy()
    return mk(nf, NORMAL_SYMS, False), mk(bf, BONUS_SYMS, True), mk(nf, AFTER_SYMS, False)


class Kit:
    def __init__(s):
        s.st = {k: load_strip(k) for k in MANIFEST}
        s.m = MANIFEST
        s.up = {}
    def c(s, name, i):
        key = (name, i)
        if key not in s.up: s.up[key] = c_up(s.st[name][i])
        return s.up[key]


def cell_center(i):
    x, y, w, h = S['reel_%d' % i]; return x + w // 2, y + h // 2


def shake_in(te):
    a = 0.0
    if T_CRACK <= te < T_CUR: a = 1.0 + 3.5 * (te - T_CRACK) / (T_CUR - T_CRACK)
    elif T_CUR <= te < T_CUR + 0.55: a = 7.0 * (1 - (te - T_CUR) / 0.55) ** 2
    if T_FLASH <= te < T_FLASH + 0.22: a = max(a, 4.0 * (1 - (te - T_FLASH) / 0.22))
    return int(round(a * 0.45 * math.sin(2 * math.pi * 31 * te))), int(round(a * math.sin(2 * math.pi * 23 * te + 1.0)))


def idle_layers(K_, pan, ti, alpha_knob=1.0):
    """Pętla spoczynku maszyny bonusowej (ti = czas od końca wejścia)."""
    m = K_.m
    i = int(ti * 15) % m['idle_medalion']['frames']
    over(pan, K_.st['idle_medalion'][i], *m['idle_medalion']['pos'])
    # kapiąca krew: 5 zacieków, każdy co 2.6 s z przesunięciem
    for j, k in enumerate((1, 4, 8, 10, 12)):
        tx, ty = DRIP_TIPS[k]
        ph = (ti + j * 0.57) % 2.6
        fr = K_.st['idle_kropla']; fw, fh = m['idle_kropla']['frame']
        if ph < 8 / 15.0: over(pan, fr[int(ph * 15)], tx - fw // 2, ty - 2)
        elif ph < 8 / 15.0 + 0.30:
            q = (ph - 8 / 15.0) / 0.30; y = ty + 10 + (DRIP_FLOOR - ty - 10) * q * q
            over(pan, fr[8], tx - fw // 2, int(y) - fh // 2)
        elif ph < 8 / 15.0 + 0.30 + 6 / 15.0:
            over(pan, fr[9 + int((ph - 8 / 15.0 - 0.30) * 15)], tx - fw // 2, DRIP_FLOOR - fh + 2)
    # błyski na złocie
    fw = m['idle_blysk']['frame'][0]
    for j, (gx, gy) in enumerate(GLINT_PTS):
        per = 2.3 + 1.9 * hash2(j, 3, 1); ph = (ti + per * hash2(j, 5, 2)) % per
        if ph < 8 / 15.0: over(pan, K_.st['idle_blysk'][int(ph * 15)], gx - fw // 2, gy - fw // 2)
    # gałka
    fw = m['idle_galka']['frame'][0]
    f = K_.st['idle_galka'][int(ti * 15) % 20]
    if alpha_knob < 1: f = f.copy(); f[..., 3] = (f[..., 3] * alpha_knob).astype(np.uint8)
    over(pan, f, KNOB_C[0] - fw // 2, KNOB_C[1] - fw // 2)


def element_layers(K_, pan, idx):
    """idx: nazwa -> numer klatki taśmy (albo None = ukryta)."""
    for name, i in idx.items():
        if i is None: continue
        e = K_.m[name]; i = int(clamp(i, 0, e['frames'] - 1))
        over(pan, K_.st[name][i], *e['pos'])


def render():
    bg = game_frame()
    N, B, N2 = build_panels(bg)
    K_ = Kit(); m = K_.m
    rev_in = m['kurtyna_we']['reveal_y']; rev_out = m['kurtyna_wy']['reveal_y']
    glow = c_up(K_.st['poswiata'][0]); gw = glow.shape[1]
    total = T_PRE + T_IN + T_IDLE + T_OUT + T_POST
    nfr = int(round(total * 60))
    cmd = ['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', '1920x1080', '-r', '60', '-i', '-',
           '-c:v', 'libx264', '-preset', 'medium', '-crf', '15', '-pix_fmt', 'yuv420p', HERE + '/preview.mp4']
    ff = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    keys = {}
    key_t = [0.9, 1.22, 1.42, 1.62, 1.86, 2.0, 2.16, 2.34, 2.5, 2.66, 2.86, 3.0, 3.16, 3.24, 3.4, 5.0, 7.0, 7.3, 7.6, 7.9]
    for fi in range(nfr):
        T = fi / 60.0
        frame = bg.copy()
        dx = dy = 0; ga = 0.0; flash = 0.0
        if T < T_PRE:
            pan = N.copy()
        elif T < T_PRE + T_IN:
            te = T - T_PRE; n = int(te * FPS + 1e-6)
            pan = N.copy()
            # --- pod BonusClip: pęknięcia, oczy czaszek, czaszka w łuku
            if te >= T_CRACK and te < 1.70:
                i = n - m['pekniecia']['start_frame']; a, b = m['pekniecia']['loop_tail']
                if i >= a: i = a + (i - a) % (b - a + 1)
                over(pan, K_.c('pekniecia', i), 0, 0)
            a, b = m['czaszka_oczy']['loop_tail']; fw = m['czaszka_oczy']['frame'][0]
            for k, c in enumerate(SKULL_CELLS):
                i = int((te - 0.08 * k) * FPS + 1e-6)
                if i < 0: continue
                if i >= a: i = a + (i - a) % (b - a + 1)
                cx, cy = cell_center(c); over(pan, K_.st['czaszka_oczy'][i], cx - fw // 2, cy - fw // 2)
            i = n - m['luk_czaszka']['start_frame']
            if i >= 0:
                a, b = m['luk_czaszka']['loop_tail']
                if i >= a: i = a + (i - a) % (b - a + 1)
                over(pan, K_.st['luk_czaszka'][i], *m['luk_czaszka']['pos'])
            # --- BonusClip: rama bonusowa + łatki elementów, przycięte do reveal_y
            i = n - m['kurtyna_we']['start_frame']
            ry = 0 if i < 0 else (GH if i >= len(rev_in) else rev_in[i])
            if ry > 0:
                bp = B.copy()
                idx = {}
                for name in ('korona', 'krata', 'tabliczka', 'lancuch_p', 'lancuch_l'):
                    e = m[name]; step = FPS // e['fps']
                    j = (n - e['start_frame']) // step
                    idx[name] = None if j >= e['frames'] else max(j, 0)        # przed startem trzymaj klatkę 0, po końcu ukryj
                element_layers(K_, bp, idx)
                if te >= T_FLASH + 0.1: idle_layers(K_, bp, te - T_FLASH - 0.1, clamp((te - T_FLASH - 0.1) / 0.25))
                pan[:ry] = bp[:ry]
            # --- żary lecące do czaszki w łuku
            fw = m['zar_lot']['frame'][0]
            for k, c in enumerate(SKULL_CELLS):
                q0 = (te - T_FLY - 0.04 * k) / 0.20
                for g_ in range(4, -1, -1):
                    q = q0 - g_ * 0.07
                    if not (0 <= q <= 1) or q0 > 1.0 + g_ * 0.07: continue
                    e_ = q * q
                    x0, y0 = cell_center(c); x1, y1 = ARCH_EYES[k % 2]; xc, yc = x0 + (-90 if k == 0 else (90 if k == 2 else -40)), y0 - 140
                    x = (1 - e_) ** 2 * x0 + 2 * (1 - e_) * e_ * xc + e_ * e_ * x1; y = (1 - e_) ** 2 * y0 + 2 * (1 - e_) * e_ * yc + e_ * e_ * y1
                    f = K_.st['zar_lot'][(n + g_) % 4]
                    if g_:
                        s_ = max(7, int(fw * (1 - 0.17 * g_))); f = cv2.resize(f, (s_, s_), interpolation=cv2.INTER_NEAREST).copy(); f[..., 3] = (f[..., 3] * (1 - 0.2 * g_)).astype(np.uint8)
                    over(pan, f, int(x) - f.shape[1] // 2, int(y) - f.shape[0] // 2)
            # --- kurtyna i finał na wierzchu
            if 0 <= i < m['kurtyna_we']['frames']: over(pan, K_.c('kurtyna_we', i), 0, 0)
            j = n - m['final']['start_frame']
            if 0 <= j < m['final']['frames']: over(pan, K_.c('final', j), 0, 0)
            dx, dy = shake_in(te)
            ga = 0.55 * clamp((te - 1.25) / 0.8)
            if te >= T_FLASH: flash = max(0.0, 1 - (te - T_FLASH) / 0.20); ga = 0.55 + 0.45 * max(0.0, 1 - (te - T_FLASH) / 0.35)
        elif T < T_PRE + T_IN + T_IDLE:
            ti = T - T_PRE - T_IN
            pan = B.copy(); idle_layers(K_, pan, ti + (T_IN - T_FLASH - 0.1))
            ga = 0.60 + 0.30 * math.sin(2 * math.pi * ti / 1.4)
        elif T < T_PRE + T_IN + T_IDLE + T_OUT:
            tx = T - T_PRE - T_IN - T_IDLE; n = int(tx * FPS + 1e-6)
            bp = B.copy()
            idx = dict(korona=max(0, 38 - 3 * n), krata=max(0, 16 - 2 * max(0, n - 3)), tabliczka=max(0, 13 - 2 * max(0, n - 8)),
                       lancuch_p=max(0, 20 - 2 * max(0, n - 2)), lancuch_l=max(0, 21 - 2 * max(0, n - 6)))
            element_layers(K_, bp, idx)
            if tx < 0.2:
                f = K_.st['idle_galka'][int((T_IDLE + tx) * 15) % 20].copy(); f[..., 3] = (f[..., 3] * (1 - tx / 0.2)).astype(np.uint8)
                fw = f.shape[1]; over(bp, f, KNOB_C[0] - fw // 2, KNOB_C[1] - fw // 2)
            i = n - m['kurtyna_wy']['start_frame']
            ry = 0 if i < 0 else (GH if i >= len(rev_out) else rev_out[i])
            pan = bp
            if ry > 0: pan[:ry] = N2[:ry]
            if 0 <= i < m['kurtyna_wy']['frames']: over(pan, K_.c('kurtyna_wy', i), 0, 0)
            ga = 0.6 * max(0.0, 1 - tx / 0.45)
            if tx < 0.25: dy = int(round(2 * math.sin(2 * math.pi * 25 * tx)))
            if 1.02 <= tx < 1.2: dy = int(round(3 * (1 - (tx - 1.02) / 0.18) * math.sin(2 * math.pi * 20 * tx)))
        else:
            pan = N2.copy()
        # --- złożenie w kadrze gry
        if ga > 0.01:
            g_ = glow.copy(); g_[..., 3] = (g_[..., 3] * min(ga, 1.0)).astype(np.uint8)
            over(frame, g_, PANEL_X - gw + dx, dy)
        if flash > 0:
            pan = np.clip(pan.astype(np.float32) + np.array([255, 236, 170], np.float32) * 0.30 * flash, 0, 255).astype(np.uint8)
            sc = frame[:, PANEL_X - 380:PANEL_X].astype(np.float32)
            ramp_ = (np.linspace(0, 1, 380) ** 2)[None, :, None]
            frame[:, PANEL_X - 380:PANEL_X] = np.clip(sc + np.array([120, 60, 24], np.float32) * ramp_ * flash, 0, 255).astype(np.uint8)
        if dx or dy:
            pd = np.pad(pan, ((8, 8), (8, 8), (0, 0)), mode='edge'); pan = pd[8 - dy:8 - dy + GH, 8 - dx:8 - dx + GW]
        frame[:, PANEL_X:PANEL_X + GW] = pan
        ff.stdin.write(frame.tobytes())
        for kt in key_t:
            if kt not in keys and T >= kt: keys[kt] = frame[:, 1180:1920].copy()
        if fi % 60 == 0: print('podgląd', fi, '/', nfr, end='\r')
    ff.stdin.close(); ff.wait()
    # arkusz kontaktowy
    from PIL import ImageDraw, ImageFont
    font = ImageFont.truetype(REPO + '/assets/fonts/BTSilkscreenPL.ttf', 16)
    ks = sorted(keys); cols = 10; cw, ch = 370, 540
    sh = Image.new('RGB', (cols * cw, 2 * (ch + 26)), VOID)
    d = ImageDraw.Draw(sh)
    for i, kt in enumerate(ks):
        im = Image.fromarray(keys[kt]).resize((cw, ch), Image.LANCZOS)
        x, y = (i % cols) * cw, (i // cols) * (ch + 26)
        sh.paste(im, (x, y + 26))
        te = kt - T_PRE
        lab = ('wejście %.2f s' % te) if 0 <= te < T_IN else (('spoczynek' if te < T_IN + T_IDLE else 'powrót %.2f s' % (te - T_IN - T_IDLE)) if te >= 0 else 'zwykła')
        d.text((x + 6, y + 4), lab.upper(), font=font, fill=(0xf3, 0xd8, 0xd8))
    sh.save(HERE + '/sheet.png')
    print('\npreview.mp4 %d klatek, sheet.png %s' % (nfr, sh.size))


if __name__ == '__main__':
    render()
