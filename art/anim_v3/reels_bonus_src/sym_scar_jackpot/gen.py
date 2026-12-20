"""Generator taśm wygranej symboli bonusowych `scar` i `jackpot` (szkic do oceny; poza repo).
Format jak art/anim_v3/reels_win.py: płótno 420x480 px gry, środek pola (210,210), 30 fps, 60 klatek, warstwy
win_<id>[_big] (płytka + symbol) i win_<id>[_big]_over (efekty poza polem), pętla idle_<id>; klatki przycięte
i spakowane w atlas (region + margin na klatkę w strips/meta.json).

  python3 gen.py            # wszystko: taśmy, symbole, preview.mp4, sheet.png
  python3 gen.py strips     # tylko taśmy + meta.json + symbole
  python3 gen.py preview    # tylko podgląd z gotowych taśm
"""
import os, sys, json, subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFont
import cv2

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import px as P  # noqa: E402
import scar, jackpot  # noqa: E402
REPO_ = os.path.abspath(os.path.join(HERE, '..', '..', '..', '..'))
sys.path.insert(0, os.path.join(REPO_, 'art', 'anim_v3', 'reels_src'))
sys.path.insert(0, os.path.join(REPO_, 'art', 'anim_v3'))
import restyle as _RS  # noqa: E402  18.12.2026: farba w stylu ikon zakładek
import reels_win as _RW  # noqa: E402  18.12.2026: modern_post (wygrana nowocześnie, mrocznie)
scar.draw = _RS.wrap(scar.draw, 'scar')
jackpot.draw = _RS.wrap(jackpot.draw, 'jackpot')
MODERN_C = {'scar': ('scab', 'ash-light', 'blood'), 'jackpot': ('blood', 'scab', 'blood')}

KITS = {'scar': scar, 'jackpot': jackpot}
OUT = os.path.join(HERE, 'strips')
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', '..'))
ART = os.path.normpath(os.path.join(HERE, '..', '_wejscie', 'bonus_art'))
GAME_FRAME = os.path.join(HERE, '_game.png')            # klatka z gra_v3/probny_spin_z_wygrana.mp4 (1 s)
GAME_CLIP = os.path.join(os.environ.get('BT_BONUS_SCR', '/brak'), 'gra_v3', 'probny_spin_z_wygrana.mp4')   # potrzebne tylko, gdy brak _game.png
FONT = os.path.join(REPO, 'assets', 'fonts', 'BTSilkscreenPL.ttf')
WIN_X = [(201, 332), (367, 499), (534, 667)]
WIN_Y = [(421, 573), (605, 755), (784, 939)]
PX0 = 1920 - 519
DESC = {
    'scar': 'rana pulsuje, szwy pękają jeden po drugim, rana rozrywa się żarem (cięcie światła poza pole), w płytce wypala się znak-drzewo, żar, krwawa mgła, zacieki; na koniec rana stygnie i zszywa się',
    'jackpot': 'złoty pył zbiega się, czaszka rośnie, oczy płoną, korona wzlatuje i wiruje (bryła 3D), promienie, szczęka kłapie i wypluwa fontannę monet i klejnotów; big: słup światła, deszcz monet, orbita klejnotów',
}


def _job(args):
    sym, big, f = args
    return [(sfx, P.to_game(L)) for sfx, L in KITS[sym].frame(f, big)]


def _idle_frames(sym):
    k = KITS[sym]
    out = []
    for i in range(k.IDLE_N):
        spr = k.idle(i)
        L = P.Layer()
        if sym == 'scar':
            L.blit(spr, P.CX - scar.SW // 2, P.CY - scar.SH // 2)
        else:
            x, y = jackpot.sprite_xy(1.0, 0, 0); L.blit(spr, x, y)
        out.append(P.to_game(L))
    return out


def _sym_png(sym):
    """Nowy symbol statyczny w px źródła (jak bonus_art/sym_*.png): x3 NEAREST + zmiękczenie 0,6."""
    spr = KITS[sym].base()
    ys, xs = np.where(spr[..., 3] > 0)
    spr = spr[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    hi = np.repeat(np.repeat(spr, 3, 0), 3, 1).astype(np.float32)
    hi = np.pad(hi, ((1, 1), (1, 1), (0, 0)))
    pm = hi.copy(); pm[..., :3] *= pm[..., 3:4] / 255.0
    pm = cv2.GaussianBlur(pm, (0, 0), 0.6)
    al = np.clip(pm[..., 3:4], 1e-3, 255)
    pm[..., :3] = pm[..., :3] / (al / 255.0)
    return np.clip(pm + 0.5, 0, 255).astype(np.uint8)


def strips():
    from multiprocessing import Pool
    os.makedirs(OUT, exist_ok=True)
    meta = {}
    jobs = [(s, b, f) for s in KITS for b in (False, True) for f in range(P.NFR)]
    with Pool(4) as pool:
        res = pool.map(_job, jobs, chunksize=4)
    anims = {}
    for (s, b, f), layers in zip(jobs, res):
        for sfx, fr in layers:
            anims.setdefault('win_%s%s%s' % (s, '_big' if b else '', sfx), []).append(fr)
    for s in KITS:                                   # 18.12.2026: wygrana nowocześnie, mrocznie (pełna rozdzielczość)
        for b in (False, True):
            bn, on = 'win_%s%s' % (s, '_big' if b else ''), 'win_%s%s_over' % (s, '_big' if b else '')
            if anims[on][0].shape[0] == P.GH:
                # jackpot: płytka big == zwykła (jedna tekstura reel_win_jackpot.png) – poświata bez wariantu big
                nb, no = _RW.modern_post(anims[bn], anims[on], MODERN_C[s], KITS[s].HIT_FRAME, big=b and s != 'jackpot',
                                         seed=31 + 2 * list(KITS).index(s) + b)
                anims[bn] = nb
                anims[on] = _RW.modern_post(anims[bn], anims[on], MODERN_C[s], KITS[s].HIT_FRAME, big=b,
                                            seed=31 + 2 * list(KITS).index(s) + b)[1] if s == 'jackpot' and b else no
            else:                                    # nakładka w połowie rozdzielczości: tylko poświata pod płytką
                anims[bn], _ = _RW.modern_post(anims[bn], [np.zeros_like(f) for f in anims[bn]], MODERN_C[s],
                                               KITS[s].HIT_FRAME, big=b, seed=31 + 2 * list(KITS).index(s) + b)
    for s in KITS:
        anims['idle_%s' % s] = _idle_frames(s)
    for name, frames in anims.items():
        runs = P.merge_runs(frames)
        atlas, regs = P.pack([f for f, _ in runs], max_w=2048)
        fn = 'reel_%s.png' % name
        Image.fromarray(atlas, 'RGBA').save(os.path.join(OUT, fn), optimize=True)
        sym = name.split('_')[1]
        idle = name.startswith('idle')
        hit = None if idle else KITS[sym].HIT_FRAME
        if hit is not None:                              # indeks w scalonej taśmie
            acc = 0
            for i, (_, d) in enumerate(runs):
                if acc + d > hit:
                    hit = i; break
                acc += d
        half = frames[0].shape[0] != P.GH
        layer = 'idle' if idle else ([x for x in ('rays', 'over', 'coins') if name.endswith('_' + x)] or ['body'])[0]
        meta[name] = dict(file=fn, size=list(frames[0].shape[1::-1]), anchor=[P.AX / (2 if half else 1), P.AY / (2 if half else 1)],
                          scale=2 if half else 1, filter='nearest' if half else 'linear', fps=(KITS[sym].IDLE_FPS if idle else P.FPS), loop=idle,
                          frames=len(runs), ticks=sum(d for _, d in runs), durations=[d for _, d in runs], hit_frame=hit,
                          atlas=list(atlas.shape[1::-1]), mb=round(atlas.shape[0] * atlas.shape[1] * 4 / 1e6, 2),
                          big='_big' in name, layer=layer, regions=regs)
        print('%-24s %s atlas %4dx%-4d %5.2f MB  klatek %d' % (name, 'x2' if half else 'x1', atlas.shape[1], atlas.shape[0], meta[name]['mb'], len(runs)), flush=True)
    json.dump(meta, open(os.path.join(OUT, 'meta.json'), 'w'))
    for s in KITS:
        Image.fromarray(_sym_png(s), 'RGBA').save(os.path.join(HERE, 'sym_%s.png' % s))
    return meta


# ------------------------------------------------------------------ podgląd w klatce gry
def _load(name, meta):
    a = meta[name]
    atlas = np.asarray(Image.open(os.path.join(OUT, a['file'])).convert('RGBA'))
    return [P.full(f) for f in P.unpack(atlas, a['regions'], a['durations'])]


LAYERS = {'scar': ['_over'], 'jackpot': ['_rays', '_over', '_coins']}       # nad wszystkimi polami, w tej kolejności


def _cell_xy(i):
    c, r = i % 3, i // 3
    cx = (WIN_X[c][0] + WIN_X[c][1] + 1) / 2.0 * P.S; cy = (WIN_Y[r][0] + WIN_Y[r][1] + 1) / 2.0 * P.S
    return PX0 + cx, cy


def _stage():
    """Klatka gry z panelem B (bez symboli)."""
    if not os.path.exists(GAME_FRAME):
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-ss', '1', '-i', GAME_CLIP, '-frames:v', '1', GAME_FRAME], check=True)
    f = Image.open(GAME_FRAME).convert('RGBA')
    hud = np.asarray(f.crop((PX0, 0, 1920, 1080))).astype(int)
    f.alpha_composite(Image.open(ART + '/best/side-panel-frame.png').convert('RGBA'), (PX0, 0))
    pa = np.asarray(f.crop((PX0, 0, 1920, 1080))).copy()
    for (x, y, w, h) in ([150, 610, 225, 70], [113, 763, 300, 60]):          # liczniki HUD z klatki gry
        reg = hud[y:y + h, x:x + w]; m = reg[..., :3].sum(-1) > 330
        pa[y:y + h, x:x + w][m] = reg[m]
    f.paste(Image.fromarray(pa.astype(np.uint8), 'RGBA'), (PX0, 0))
    sl = json.load(open(os.path.join(REPO, 'assets', 'ui', 'side_panel', 'v6', 'side-panel-slots.json')))
    for n, k in (('side-panel-lever.png', 'lever_rod'), ('side-panel-lever-knob.png', 'lever_knob')):
        if k in sl:
            f.alpha_composite(Image.open(ART + '/best/' + n).convert('RGBA'), (PX0 + sl[k][0], sl[k][1]))
    return np.asarray(f.convert('RGB')).copy()


def _static(sym):
    p = os.path.join(HERE, 'sym_%s.png' % sym)
    if not os.path.exists(p):
        p = ART + '/sym_%s.png' % sym
    s = Image.open(p).convert('RGBA')
    return np.asarray(s.resize((round(s.width * P.S), round(s.height * P.S)), Image.LANCZOS))


ZOOM = 2
ZBOX = (1401, 172, 1920, 612)                 # wycinek panelu powiększany po lewej


def _compose(stage, grid, anim, t, meta, cache, label):
    """grid: 9 symboli; anim: dict cell -> (nazwa taśmy body, nazwa over) albo None; t = klatka (albo None = spoczynek)."""
    im = stage.copy()
    overs = []
    for i, sym in enumerate(grid):
        cx, cy = _cell_xy(i)
        x0, y0 = int(round(cx - P.AX)), int(round(cy - P.AY))
        if anim and i in anim and t is not None:
            b = anim[i]
            P.over_rgb(im, cache[b][min(t, len(cache[b]) - 1)], x0, y0)
            for li, sfx in enumerate(LAYERS[sym]):
                overs.append((li, i, cache[b + sfx][min(t, len(cache[b + sfx]) - 1)], x0, y0))
        elif sym in KITS:
            fr = cache['idle_' + sym]
            n = meta['idle_' + sym]
            ti = int((label[1] * n['fps'] / 30.0) + i * 7) % len(fr)
            P.over_rgb(im, fr[ti], x0, y0)
        else:
            s = cache['static_' + sym]
            P.over_rgb(im, s, int(round(cx - s.shape[1] / 2.0)), int(round(cy - s.shape[0] / 2.0)))
    for li, i, o, x0, y0 in sorted(overs, key=lambda v: (v[0], v[1])):
        P.over_rgb(im, o, x0, y0)
    # powiększenie po lewej
    z = Image.fromarray(im[ZBOX[1]:ZBOX[3], ZBOX[0]:ZBOX[2]])
    z = z.resize((z.width * ZOOM, z.height * ZOOM), Image.NEAREST)
    canvas = Image.fromarray(im)
    d = ImageDraw.Draw(canvas)
    zx, zy = 180, 40
    d.rectangle([zx - 4, zy - 4, zx + z.width + 3, zy + z.height + 3], fill=(0x1b, 0x1a, 0x1d))
    canvas.paste(z, (zx, zy))
    f1 = ImageFont.truetype(FONT, 24); f2 = ImageFont.truetype(FONT, 16)
    d.text((zx, zy + z.height + 10), label[0], font=f1, fill=(0xf3, 0xd8, 0xd8))
    d.text((zx + z.width, zy + z.height + 14), 'POWIĘKSZENIE ×2  ·  PANEL PO PRAWEJ = SKALA GRY', font=f2, fill=(0xb1, 0x8b, 0x8b), anchor='ra')
    return np.asarray(canvas)


SEGMENTS = [
    ('BLIZNA · win_scar (3 pola w rzędzie)', 'scar', False),
    ('BLIZNA · win_scar_big', 'scar', True),
    ('ZŁOTA CZASZKA · win_jackpot', 'jackpot', False),
    ('ZŁOTA CZASZKA · win_jackpot_big (3× w linii)', 'jackpot', True),
]
OTHERS = ['big_blood', 'schematic', 'big_souls', None, None, None, 'big_sand', 'big_blood', 'schematic']


def preview():
    meta = json.load(open(os.path.join(OUT, 'meta.json')))
    cache = {n: _load(n, meta) for n in meta}
    for s in ('big_blood', 'schematic', 'big_souls', 'big_sand'):
        cache['static_' + s] = _static(s)
    stage = _stage()
    ff = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', '1920x1080', '-r', '30', '-i', '-',
                           '-c:v', 'libx264', '-crf', '14', '-preset', 'medium', '-pix_fmt', 'yuv420p', os.path.join(HERE, 'preview.mp4')], stdin=subprocess.PIPE)
    n = 0; sheet_rows = []; g = 0
    for label, sym, big in SEGMENTS:
        grid = [o if o else sym for o in OTHERS]
        sfx = '_big' if big else ''
        anim = {i: 'win_%s%s' % (sym, sfx) for i in (3, 4, 5)}
        seq = [None] * 18 + list(range(P.NFR)) + [None] * 18
        keys = []
        for t in seq:
            im = _compose(stage, grid, anim, t, meta, cache, (label, g)); g += 1
            ff.stdin.write(np.ascontiguousarray(im).tobytes()); n += 1
            if t is not None and t in SHEET_F[sym]:
                keys.append(im[40:40 + 880, 180:180 + 1038])
        sheet_rows.append(keys)
    ff.stdin.close(); ff.wait()
    # arkusz kontaktowy: 4 wiersze (taśmy) x 8 klatek kluczowych, z powiększenia
    th = [[np.asarray(Image.fromarray(k).resize((519, 440), Image.LANCZOS)) for k in row] for row in sheet_rows]
    f1 = ImageFont.truetype(FONT, 20)
    H = sum(440 + 34 for _ in th); Wd = 519 * len(th[0])
    sh = Image.new('RGB', (Wd, H), (0x1b, 0x1a, 0x1d)); d = ImageDraw.Draw(sh)
    y = 0
    for (label, sym, big), row in zip(SEGMENTS, th):
        d.text((8, y + 6), label + '   klatki: ' + ', '.join(str(v) for v in SHEET_F[sym]), font=f1, fill=(0xf3, 0xd8, 0xd8))
        for i, k in enumerate(row):
            sh.paste(Image.fromarray(k), (i * 519, y + 34))
        y += 474
    sh.save(os.path.join(HERE, 'sheet.png'))
    print('preview.mp4 (%d klatek), sheet.png' % n)


SHEET_F = {'scar': [0, 8, 19, 25, 27, 29, 34, 42, 52], 'jackpot': [0, 7, 9, 12, 17, 24, 33, 40, 51]}

if __name__ == '__main__':
    cmd = sys.argv[1] if len(sys.argv) > 1 else 'all'
    if cmd in ('all', 'strips'):
        strips()
    if cmd in ('all', 'preview'):
        preview()
