#!/usr/bin/env python3
"""Wygrane v2 w grze – statyczne tekstury do ruchu kodem/shaderami (Animator, 18.12.2026).

Kontrakt (części, warstwy, osie czasu, „Ogranicz ruch”): README.md obok. Styl i liczby z podglądu
../wygrane_v2_podglad/ (font.py, fx.py, wielki_strzal.py). Barwy: tylko 21 tokenów i przejścia między nimi;
efekty jako białe maski (PNG LA) barwione w kodzie tokenem z pola `tint`.

Użycie:
  python3 gen.py                 # wszystkie tekstury → assets/anim/reels_winfx/ + czesci.json
  python3 gen.py sheet <png>     # arkusz części (na ciemnym tle) z plików na dysku
Wniesienie do manifestu: python3 art/anim_v3/reels_bonus_wnies.py --only-winfx --assets
"""
import json, math, os, sys
import numpy as np, cv2
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import font  # noqa: E402
import sym  # noqa: E402
from font import P, ramp  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, '../../../..'))
OUT = os.path.join(ROOT, 'assets', 'anim', 'reels_winfx')
META = os.path.join(HERE, 'czesci.json')

LANGS = ('pl', 'en')
# (poziom, zasób) → (PL, EN) – jak taśmy reels_shouts (okrzyki/gen.py WORDS + gen4.py WORDS4, STREAK)
WORDS = {
    (1, 'blood'): ('CIACH!', 'SLICE!'), (1, 'souls'): ('JĘK', 'GROAN'), (1, 'sand'): ('ZIARNKO', 'A GRAIN'),
    (2, 'blood'): ('CHLUST!', 'GUSH!'), (2, 'souls'): ('LAMENT', 'LAMENT'), (2, 'sand'): ('ODDECH', 'BREATHER'),
    (3, 'blood'): ('RZEŹ!', 'CARNAGE!'), (3, 'souls'): ('SKOWYT!', 'HOWL!'), (3, 'sand'): ('ZWŁOKA!', 'REPRIEVE!'),
    (3, 'seal'): ('SĄD!', 'JUDGEMENT!'), (3, 'survivor'): ('OCALONY!', 'SAVED!'),
    (4, 'blood'): ('MASAKRA!', 'MASSACRE!'), (4, 'souls'): ('MĘKA!', 'AGONY!'), (4, 'sand'): ('WIEKI!', 'AGES!'),
    (4, 'seal'): ('WYROK!', 'VERDICT!'), (4, 'survivor'): ('CUD!', 'MIRACLE!'),
    ('streak', 'blood'): ('SERIA!', 'STREAK!'),
}
CAP = {1: 40, 2: 46, 3: 58, 4: 66, 'streak': 46}
KIND = {'blood': 'blood', 'seal': 'blood', 'souls': 'souls', 'survivor': 'souls', 'sand': 'sand'}
UNITS = {'blood': ('KRWI', 'BLOOD'), 'souls': ('DUSZ', 'SOULS'), 'seal': ('PIECZĘĆ', 'SEAL'), 'survivor': ('OCALONY', 'SURVIVOR')}
GLYPHS = '0123456789+×.k:'
GLYPH_CAP = {'s': 28, 'l': 66}
TITLE = {'pl': ('WIELKI', 'STRZAŁ!'), 'en': ('BIG', 'SHOT!')}
SUB = {'ws_sub_pl': 'LINIE NARAZ', 'ws_sub_many_pl': 'LINII NARAZ', 'ws_sub_en': 'LINES AT ONCE'}

meta = {}


# ------------------------------------------------------------------ zapis
def _u8(a): return (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)


def save_rgba(rel, rgba):
    p = os.path.join(OUT, rel); os.makedirs(os.path.dirname(p), exist_ok=True)
    a = rgba.copy(); a[..., :3] = np.where(a[..., 3:4] > 0.002, a[..., :3], 0)
    Image.fromarray(_u8(a), 'RGBA').save(p, optimize=True)
    return a.shape[1], a.shape[0]


def save_mask(rel, m):
    """Biała maska: PNG LA (L = 255, A = maska)."""
    p = os.path.join(OUT, rel); os.makedirs(os.path.dirname(p), exist_ok=True)
    m = np.clip(m, 0, 1); la = np.stack([np.full(m.shape, 255, np.uint8), _u8(m)], -1)
    la[..., 0] = np.where(la[..., 1] > 0, 255, 0)
    Image.fromarray(la, 'LA').save(p, optimize=True)
    return m.shape[1], m.shape[0]


def reg(key, rel, size, anchor=None, blend='mix', tint=None, note='', **extra):
    w, h = size
    e = {'file': rel, 'size': [int(w), int(h)],
         'anchor': [round(float(anchor[0]), 1), round(float(anchor[1]), 1)] if anchor else [w / 2.0, h / 2.0],
         'blend': blend, 'tint': tint, 'display_scale': 1, 'note': note}
    e.update(extra)
    meta[key] = e


# ------------------------------------------------------------------ okrzyki, glify, podpisy
def shouts():
    for (lvl, res), words in WORDS.items():
        for lang, word in zip(LANGS, words):
            rgba, face, _ = font.style(word, CAP[lvl], KIND[res], meta=True)
            base = 'shout/%s/%s_%s' % (lang, lvl, res)
            sz = save_rgba(base + '.png', rgba)
            save_mask(base + '_face.png', face)
            kname = 'shout_%s_%s_%s' % (lvl, res, lang)
            reg(kname, base + '.png', sz, note='okrzyk „%s” (poz. %s, %s): kość, obrys void + obwódka %s' % (
                word, lvl, res, 'zieleni łaski' if KIND[res] == 'souls' else 'krwi'), lang=lang, word=word)
            reg(kname + '_face', base + '_face.png', sz, tint='bone',
                note='lico liter „%s” (bez obrysu) – połysk i rozżarzenie; obrys = tex.a · (1 − face.a)' % word, lang=lang)


def glyph_atlas(tag):
    cap = GLYPH_CAP[tag]
    cells = []
    for c in GLYPHS:
        rgba, face, pen = font.style(c, cap, 'bone', meta=True)
        adv = (font.GL[c][0] + font.GAP) * cap / 8.0
        cells.append((c, rgba, face, pen, adv))
    pad = 2
    W_ = sum(r.shape[1] + pad for _, r, _, _, _ in cells) + pad
    H_ = max(r.shape[0] for _, r, _, _, _ in cells) + 2 * pad
    atl = np.zeros((H_, W_, 4), np.float32); fac = np.zeros((H_, W_), np.float32)
    x = pad; table = {}
    for c, r, f, pen, adv in cells:
        h, w = r.shape[:2]
        atl[pad:pad + h, x:x + w] = r; fac[pad:pad + h, x:x + w] = f
        table[c] = [x, pad, w, h, round(float(pen[0]), 2), round(float(pen[1]), 2), round(float(adv), 2)]
        x += w + pad
    sz = save_rgba('glyphs_%s.png' % tag, atl)
    save_mask('glyphs_%s_face.png' % tag, fac)
    desc = 'glify %s (wersalik %d px): cyfry, + × . k :' % ('małe' if tag == 's' else 'duże', cap)
    reg('glyphs_' + tag, 'glyphs_%s.png' % tag, sz, anchor=(0, 0), note=desc + ' – kość; pole glyphs: [x, y, w, h, ox, oy, adv]', glyphs=table)
    reg('glyphs_%s_face' % tag, 'glyphs_%s_face.png' % tag, sz, anchor=(0, 0), tint='bone',
        note=desc + ' – lico (rozżarzenie przy nabijaniu); prostokąty jak glyphs_' + tag, glyphs=table)
    return table


def units():
    for res, words in UNITS.items():
        for lang, word in zip(LANGS, words):
            for suf, cap in (('', 15), ('_l', 34)):
                rgba = font.style(word, cap, KIND[res])
                rel = 'unit_%s_%s%s.png' % (res, lang, suf)
                sz = save_rgba(rel, rgba)
                reg('unit_%s_%s%s' % (res, lang, suf), rel, sz, note='podpis waluty „%s” (wersalik %d px)' % (word, cap), lang=lang)


def _canvas(n=40, ss=8):
    return Image.new('L', (n * ss, n * ss)), ss


def _down(im, ss):
    return np.asarray(im.resize((im.width // ss, im.height // ss), Image.BOX), np.float32) / 255.0


def _layers(n, shapes):
    """shapes: [(token|kolor, [wielokąty/elipsy w px n×n], ...)] → RGBA n×n (nadpróbkowanie 8)."""
    out = np.zeros((n, n, 4), np.float32)
    for col, draw in shapes:
        im, ss = _canvas(n); d = ImageDraw.Draw(im)
        draw(d, ss)
        m = _down(im, ss)
        c = P[col] if isinstance(col, str) else col
        a = m[..., None]
        out[..., :3] = out[..., :3] * (1 - a) + c * a; out[..., 3:4] = out[..., 3:4] * (1 - a) + a
    return out


def icons():
    n = 40
    def drop(sc=1.0, dx=0, dy=0):
        def f(d, ss):
            cx, cy, r = (20 + dx) * ss, (25 + dy) * ss, 10 * sc * ss
            d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
            d.polygon([(cx - r * 0.86, cy - r * 0.5), (cx, cy - r * 2.3), (cx + r * 0.86, cy - r * 0.5)], fill=255)
        return f
    def blob(x, y, rx, ry):
        return lambda d, ss: d.ellipse([(x - rx) * ss, (y - ry) * ss, (x + rx) * ss, (y + ry) * ss], fill=255)
    def poly(pts):
        return lambda d, ss: d.polygon([(x * ss, y * ss) for x, y in pts], fill=255)
    icos = {
        'blood': [('void-deep', drop(1.18)), ('scab', drop(1.0)), ('blood', drop(0.82, -1, -1.5)), ('bone-shade', blob(15.5, 22, 1.8, 3.2))],
        'souls': [('void-deep', poly([(20, 2), (29, 15), (31, 26), (26, 35), (20, 38), (13, 35), (9, 26), (12, 17), (16, 21)])),
                  ('grace-dark', poly([(20, 5), (27, 16), (29, 26), (25, 33), (20, 35), (14, 33), (11, 26), (13, 19), (17, 23)])),
                  ('grace', poly([(20, 12), (25, 21), (26, 27), (23, 31), (20, 32), (16, 30), (14, 26), (17, 21)])),
                  ('bone', blob(20, 27, 2.6, 3.4))],
        'sand': [('void-deep', poly([(8, 3), (32, 3), (32, 8), (23, 20), (32, 32), (32, 37), (8, 37), (8, 32), (17, 20), (8, 8)])),
                 ('ash-light', poly([(10, 5), (30, 5), (30, 8), (10, 8)])), ('ash-light', poly([(10, 32), (30, 32), (30, 35), (10, 35)])),
                 ('bone-shade', poly([(12, 9), (28, 9), (21, 19), (21, 21), (28, 31), (12, 31), (19, 21), (19, 19)])),
                 ('flesh', poly([(15, 13), (25, 13), (21, 18), (19, 18)])), ('flesh', poly([(20, 22), (27, 31), (13, 31)])),
                 ('flesh-dark', poly([(19.4, 18), (20.6, 18), (20.6, 30), (19.4, 30)]))],
        'seal': [('void-deep', blob(20, 20, 17, 17)), ('scab', blob(20, 20, 15, 15)), ('blood', blob(19, 19, 12, 12)),
                 ('scab-dark', poly([(19, 11), (21, 11), (21, 18), (27, 18), (27, 21), (21, 21), (21, 29), (19, 29), (19, 21), (13, 21), (13, 18), (19, 18)])),
                 ('bone-shade', blob(13.5, 13.5, 2.0, 1.4))],
        'survivor': [('void-deep', lambda d, ss: d.ellipse([5 * ss, 7 * ss, 35 * ss, 33 * ss], outline=255, width=9 * ss)),
                     ('ash-light', lambda d, ss: d.ellipse([7 * ss, 9 * ss, 33 * ss, 31 * ss], outline=255, width=5 * ss)),
                     ('void-deep', poly([(26, 0), (34, 0), (28, 40), (20, 40)])),
                     ('grace', lambda d, ss: d.arc([7 * ss, 9 * ss, 33 * ss, 31 * ss], 200, 260, fill=255, width=2 * ss))],
    }
    for k, shapes in icos.items():
        rgba = _layers(n, shapes)
        sz = save_rgba('icon_%s.png' % k, rgba)
        reg('icon_' + k, 'icon_%s.png' % k, sz, note='ikonka waluty %s (gładka, przy kwocie)' % k)


# ------------------------------------------------------------------ Wielki Strzał
def _put(dst, spr, x, y):
    h, w = spr.shape[:2]
    if spr.ndim == 2:
        dst[y:y + h, x:x + w] = np.maximum(dst[y:y + h, x:x + w], spr); return
    reg_ = dst[y:y + h, x:x + w]; al = spr[..., 3:4]
    reg_[..., :3] = reg_[..., :3] * (1 - al) + spr[..., :3] * al; reg_[..., 3:4] = reg_[..., 3:4] * (1 - al) + al


def title(lang):
    small, big = TITLE[lang]
    a, af, _ = font.style(small, 70, 'sand', meta=True)
    b, bf, _ = font.style(big, 150, 'blood', meta=True)
    pad = 24
    wv = max(a.shape[1] + 60, b.shape[1]) + 2 * pad; hv = a.shape[0] + b.shape[0] - 22 + 2 * pad
    out = np.zeros((hv, wv, 4), np.float32); face = np.zeros((hv, wv), np.float32)
    bx, by = pad + (wv - 2 * pad - b.shape[1]) // 2, hv - pad - b.shape[0]
    ax, ay = bx + 20, pad
    _put(out, b, bx, by); _put(face, bf, bx, by)
    _put(out, a, ax, ay); _put(face, af, ax, ay)
    # wierzchni wiersz zasłania dolny – lico dolnego pod nim wycinamy
    face = np.minimum(face, np.where(out[..., 3] > 0, 1, 0))
    al = out[..., 3]
    echo = cv2.dilate(al, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (11, 11)))
    echo = np.clip(cv2.GaussianBlur(echo, (0, 0), 1.6) * 1.15, 0, 1)
    sz = save_rgba('ws_title_%s.png' % lang, out)
    save_mask('ws_title_%s_echo.png' % lang, echo)
    save_mask('ws_title_%s_face.png' % lang, face)
    w = ' / '.join(TITLE[lang])
    reg('ws_title_' + lang, 'ws_title_%s.png' % lang, sz, note='napis Wielkiego Strzału „%s” (mały wiersz kość→ciało, duży kość z krwią)' % w, lang=lang)
    reg('ws_title_%s_echo' % lang, 'ws_title_%s_echo.png' % lang, sz, tint='scab / bone / void-deep',
        note='echo obrysu „%s” – smuga wjazdu (scab), klatki uderzeniowe (bone / void-deep)' % w, lang=lang)
    reg('ws_title_%s_face' % lang, 'ws_title_%s_face.png' % lang, sz, tint='bone',
        note='lico liter „%s” – połysk, rozżarzenie, brzeg rozpadu (alarm)' % w, lang=lang)


def subs():
    for key, txt in SUB.items():
        rgba, _, pen = font.style(txt, 28, 'sand', meta=True)
        sz = save_rgba(key + '.png', rgba)
        reg(key, key + '.png', sz, anchor=(0, sz[1] / 2.0), lang=key.split('_')[-1],
            note='podpis „%s” po liczbie linii (N z glyphs_s, odstęp 10 px); zaczep lewy-środek' % txt, word=txt)


def plaque(w, h, slant):
    """Tabliczka (fx.plaque_body) + marginesy 9-slice."""
    ss = 4; Wd, Hd = (w + 2 * slant + 16) * ss, (h + 16) * ss
    def P_(pts): return [(x * ss, y * ss) for x, y in pts]
    ox, oy = 8, 8
    outer = [(ox + slant, oy), (ox + slant + w, oy), (ox + w, oy + h), (ox, oy + h)]
    sl = [(ox + slant * 0.5 - 2, oy + h * 0.5 - 5), (ox - 8, oy + h * 0.5), (ox + slant * 0.5 - 2, oy + h * 0.5 + 5)]
    sr = [(ox + w + slant * 0.5 + 2, oy + h * 0.5 - 5), (ox + w + slant + 8, oy + h * 0.5), (ox + w + slant * 0.5 + 2, oy + h * 0.5 + 5)]
    lay = {}
    for name, polys, grow in (('edge', [outer, sl, sr], 3), ('body', [outer], 0)):
        im = Image.new('L', (Wd, Hd)); d = ImageDraw.Draw(im)
        for pl in polys: d.polygon(P_(pl), fill=255)
        if grow: im = Image.fromarray(cv2.dilate(np.asarray(im), np.ones((grow * ss, grow * ss), np.uint8)))
        lay[name] = np.asarray(im.resize((Wd // ss, Hd // ss), Image.BOX), np.float32) / 255
    hgt, wid = lay['body'].shape
    rgba = np.zeros((hgt, wid, 4), np.float32)
    def l(col, a):
        a = a[..., None]; rgba[..., :3] = rgba[..., :3] * (1 - a) + col * a; rgba[..., 3:4] = rgba[..., 3:4] * (1 - a) + a
    l(P['void-deep'], lay['edge'])
    Y = np.repeat(np.linspace(0, 1, hgt, dtype=np.float32)[:, None], wid, 1)
    l(ramp(Y, [(0, 'blood'), (0.5, 'scab'), (1, 'scab-dark')]), np.clip(cv2.dilate(lay['body'], np.ones((5, 5), np.uint8)), 0, 1))
    body = cv2.erode(lay['body'], np.ones((3, 3), np.uint8))
    l(ramp(Y, [(0, 'scab-deep'), (0.55, 'void-deep'), (1, 'ink')]), body)
    # ślady zużycia: drobne rysy w ciele (bez szumu w poziomie, żeby 9-slice się nie powtarzał widocznie)
    rgba[..., 3] *= 0.97
    ml = ox + slant + 6; mr = wid - (ox + w - 6)
    return rgba, [int(ml), 0, int(mr), 0]


def plaques():
    for key, (w, h, sl), desc in (('plaque_sum', (470, 96, 24), 'tabliczka sumy Wielkiego Strzału'),
                                  ('plaque_line', (180, 38, 10), 'plakietka kwoty linii')):
        rgba, pm = plaque(w, h, sl)
        sz = save_rgba(key + '.png', rgba)
        reg(key, key + '.png', sz, note=desc + ' (równoległobok, ostrza po bokach, obwódka krew→strup); 9-slice: patch_margin [l, t, r, b]',
            patch_margin=pm)


def _chain_links(H_, W_, ys, kinds, ox):
    """Ogniwa (fx/lib.draw_chain, sway 0): parzyste – owal (17×10), nieparzyste – bokiem (17×4)."""
    ss = 16
    lo = np.zeros((H_, W_), np.uint8); lf = np.zeros_like(lo); lh = np.zeros_like(lo)
    for y, k in zip(ys, kinds):
        c = (int(ox * ss), int(y * ss))
        if k == 0:
            cv2.ellipse(lo, c, (10 * ss, 17 * ss), 0, 0, 360, 255, 9, cv2.LINE_AA, 4)
            cv2.ellipse(lf, c, (10 * ss, 17 * ss), 0, 0, 360, 255, 5, cv2.LINE_AA, 4)
            cv2.ellipse(lh, (c[0] - 2 * ss, c[1] - 2 * ss), (8 * ss, 15 * ss), 0, 200, 300, 255, 2, cv2.LINE_AA, 4)
        else:
            cv2.ellipse(lo, c, (4 * ss, 17 * ss), 0, 0, 360, 255, 8, cv2.LINE_AA, 4)
            cv2.ellipse(lf, c, (3 * ss, 16 * ss), 0, 0, 360, 255, 4, cv2.LINE_AA, 4)
    out = np.zeros((H_, W_, 4), np.float32)
    for col, m in (('void-deep', lo), ('panel', lf), ('flesh-dark', lh)):
        a = (m / 255.0 * (0.9 if col == 'flesh-dark' else 1.0))[..., None]
        out[..., :3] = out[..., :3] * (1 - a) + P[col] * a; out[..., 3:4] = out[..., 3:4] * (1 - a) + a
    return out


def chains():
    pitch = 26
    ys = [k * pitch for k in range(-2, 8)]; kinds = [k % 2 for k in range(-2, 8)]
    big = _chain_links(8 * pitch, 48, ys, kinds, 24)
    tile = big[2 * pitch:4 * pitch]       # okres = 2 ogniwa
    sz = save_rgba('chain_tile.png', tile)
    reg('chain_tile', 'chain_tile.png', sz, anchor=(24, 0), note='kafel pionowy łańcucha (2 ogniwa, okres 52 px) – powtarzaj w pionie')
    link = _chain_links(48, 48, [24], [0], 24)
    sz = save_rgba('chain_link.png', link)
    reg('chain_link', 'chain_link.png', sz, note='pojedyncze ogniwo owalne (lot po zerwaniu)')


# ------------------------------------------------------------------ pęknięcia
def make_cracks(seed, origin, n, length, spread, base_ang, branch):
    """Jak lib.make_cracks, ale z odległością od źródła (kolejność odsłaniania)."""
    r = np.random.default_rng(seed); out = []
    def walk(p, ang, L, depth, off):
        pts = [p]; dist = [off]; step = 7.0; tot = 0.0; tgt = ang
        while tot < L:
            ang += r.normal(0, 0.35) - 0.12 * (ang - tgt); q = (pts[-1][0] + math.cos(ang) * step, pts[-1][1] + math.sin(ang) * step)
            pts.append(q); tot += step; dist.append(off + tot)
            if depth < 2 and r.random() < branch * step / 40:
                walk(q, ang + r.choice([-1, 1]) * r.uniform(0.4, 0.9), (L - tot) * r.uniform(0.3, 0.6), depth + 1, off + tot)
        out.append((np.array(pts, np.float32), np.array(dist, np.float32), depth))
    for i in range(n):
        walk(origin, base_ang + (i / n - 0.5) * 2 * spread + r.normal(0, 0.2), length * r.uniform(0.6, 1.0), 0, 0.0)
    return out


def crack_tex(idx, size, origin, cracks, thick, desc, anchor):
    W_, H_ = size; ss = 16
    dmax = max(float(d[-1]) for _, d, _ in cracks)
    cov = np.zeros((H_, W_), np.uint8); main = np.zeros_like(cov); emb = np.zeros_like(cov)
    order = np.full((H_, W_), 255, np.uint8)
    segs = []
    for pts, dist, depth in cracks:
        for j in range(len(pts) - 1):
            segs.append((float(dist[j]) / dmax, pts[j], pts[j + 1], depth))
    segs.sort(key=lambda s: -s[0])          # najpierw dalekie – bliższe nadpisują
    for o, a, b, depth in segs:
        pa = (int(a[0] * ss), int(a[1] * ss)); pb = (int(b[0] * ss), int(b[1] * ss))
        th = (2 if depth == 0 else 1) * thick
        cv2.line(cov, pa, pb, 255, th, cv2.LINE_AA, 4)
        if depth == 0:
            cv2.line(main, pa, pb, 255, th, cv2.LINE_AA, 4)
        if depth < 2:
            cv2.line(emb, pa, pb, 255, max(1, thick - 1) if depth == 0 else 1, cv2.LINE_AA, 4)
        cv2.line(order, (int(a[0]), int(a[1])), (int(b[0]), int(b[1])), int(round(o * 254)), th + 2, cv2.LINE_8)
    # kolejność rozlana na otoczenie (min z sąsiedztwa) – dla brzegów antyaliasingu i poświaty żaru
    ord_wide = order.copy()
    for _ in range(8):
        ord_wide = cv2.erode(ord_wide, np.ones((5, 5), np.uint8))
    order_c = np.where(order < 255, order, ord_wide)
    R = np.where(ord_wide < 255, order_c, 255).astype(np.float32) / 255.0
    G = np.where(main > 0, 1.0, 0.5).astype(np.float32)
    A = cov / 255.0
    rgba = np.stack([R, G * (A > 0), np.zeros_like(R), A], -1)
    p = os.path.join(OUT, 'fx_crack_%d.png' % idx)
    Image.fromarray(_u8(rgba), 'RGBA').save(p, optimize=True)
    reg('fx_crack_%d' % idx, 'fx_crack_%d.png' % idx, size, anchor=anchor, tint='ink',
        note=desc + '; R = kolejność odsłaniania 0..1 (odległość wzdłuż szczeliny od źródła), G = gałąź (1 główna / 0,5 boczna), A = pokrycie; RGB nie jest kolorem – barwi tint',
        channels='R=order G=branch A=coverage')
    e = cv2.GaussianBlur(emb.astype(np.float32) / 255, (0, 0), 4.0)
    e = np.clip(e / max(e.max(), 1e-6) * 1.4, 0, 1)
    e = np.maximum(e, emb / 255.0)
    Re = ord_wide.astype(np.float32) / 255.0
    rgba = np.stack([Re, np.zeros_like(Re), np.zeros_like(Re), e], -1)
    Image.fromarray(_u8(rgba), 'RGBA').save(os.path.join(OUT, 'fx_crack_%d_ember.png' % idx), optimize=True)
    reg('fx_crack_%d_ember' % idx, 'fx_crack_%d_ember.png' % idx, size, anchor=anchor, tint='blood → alarm', blend='add',
        note='żar w szczelinach pęknięcia %d: R = kolejność (jak fx_crack_%d), A = rozmyta poświata (σ 4); RGB nie jest kolorem' % (idx, idx),
        channels='R=order A=glow')


def cracks():
    crack_tex(0, (1000, 540), (500, 30), make_cracks(5, (500, 30), 9, 460, 1.35, math.pi / 2, 0.5), 2,
              'pęknięcia posadzki pod napisem Wielkiego Strzału – wachlarz w dół od zaczepu', (500, 30))
    crack_tex(1, (760, 420), (380, 30), make_cracks(6, (380, 30), 6, 300, 1.2, math.pi / 2, 0.4), 2,
              'pęknięcia pod tabliczką sumy – wachlarz w dół od zaczepu', (380, 30))
    crack_tex(2, (240, 240), (120, 120), make_cracks(7, (120, 120), 5, 100, math.pi, 0.0, 0.4), 1,
              'gwiazda pęknięć (końce i środki linii poz. 3–4), obracaj o kąt linii', (120, 120))


# ------------------------------------------------------------------ miękkie maski
def periodic_noise(n, seed, beta=2.2):
    """Bezszwowy szum fraktalny (FFT, widmo 1/f^beta) → 0..1."""
    r = np.random.default_rng(seed)
    f = np.fft.fftfreq(n)
    k = np.sqrt(f[None, :] ** 2 + f[:, None] ** 2); k[0, 0] = 1
    spec = (r.normal(size=(n, n)) + 1j * r.normal(size=(n, n))) / k ** (beta / 2)
    spec[0, 0] = 0
    x = np.real(np.fft.ifft2(spec))
    x = (x - x.min()) / (x.max() - x.min())
    return x.astype(np.float32)


def soft():
    Y, X = np.mgrid[0:256, 0:256].astype(np.float32) + 0.5
    r = np.hypot(X - 128, Y - 128)
    save_mask('fx_glow.png', np.exp(-0.5 * (r / 40) ** 2) * (r < 127))
    reg('fx_glow', 'fx_glow.png', (256, 256), tint='blood / bone / scab', blend='add', note='miękka poświata radialna (σ 40); skala = promień / 128')
    # poświata pola bębna (90×102) – σ 14
    m = np.zeros((162, 150), np.float32); m[30:132, 30:120] = 1
    save_mask('fx_cellglow.png', np.clip(cv2.GaussianBlur(m, (0, 0), 14) * 1.25, 0, 1))
    reg('fx_cellglow', 'fx_cellglow.png', (150, 162), tint='blood', blend='add', note='poświata pola bębna (pole 90×102 w środku, rozmycie σ 14)')
    # pierścień fali
    Y, X = np.mgrid[0:512, 0:512].astype(np.float32) + 0.5
    r = np.hypot(X - 256, Y - 256)
    save_mask('fx_ring.png', np.exp(-0.5 * ((r - 240) / 6.0) ** 2))
    reg('fx_ring', 'fx_ring.png', (512, 512), tint='blood / bone-shade', blend='add',
        note='pierścień fali (promień 240, grubość ~14, miękki); fala po posadzce: skala X r/240, Y 0,22·r/240')
    # kafel szumu (dane) i kłąb dymu
    nz = periodic_noise(256, 11)
    Image.fromarray(np.stack([_u8(nz), np.full(nz.shape, 255, np.uint8)], -1), 'LA').save(os.path.join(OUT, 'fx_noise.png'), optimize=True)
    reg('fx_noise', 'fx_noise.png', (256, 256), anchor=(0, 0), tint=None, blend='none',
        note='kafel szumu bezszwowy (L = szum 0..1, A = 255) – dane dla shaderów: rozpad w popiół, ruch dymu; nie rysować wprost',
        repeat=True)
    Y, X = np.mgrid[0:256, 0:256].astype(np.float32)
    g = np.clip(1 - np.hypot(X - 128, Y - 128) / 128, 0, 1) ** 1.5
    n2 = periodic_noise(256, 12, 1.8)
    save_mask('fx_smoke.png', np.clip(g * (0.35 + 0.9 * n2) * 0.8, 0, 1))
    reg('fx_smoke', 'fx_smoke.png', (256, 256), tint='ash-light / scab-dark', blend='mix',
        note='kłąb dymu (szum w kole, alfa ≤ 0,8); kod mnoży alfę ×0,45 i rozciąga r·(1 + 0,5 t)')
    # ostrze i rana (zwężone paski wzdłuż X, zaczep na lewym końcu osi)
    def lens(wd, hgt, taper, half):
        xs = (np.arange(wd, dtype=np.float32) + 0.5) / wd
        hw = half * np.sin(np.pi * xs) ** taper
        yy = np.abs(np.arange(hgt, dtype=np.float32) + 0.5 - hgt / 2)[:, None]
        return np.clip(hw[None, :] - yy + 0.5, 0, 1)
    save_mask('fx_blade.png', lens(512, 32, 0.45, 14.0))
    reg('fx_blade', 'fx_blade.png', (512, 32), anchor=(0, 16), tint='bone',
        note='ostrze cięcia – zwężony pasek (sin^0,45, szer. 28 px w środku); rozciągaj X na odcinek ogon→głowica, Y na szerokość/28')
    w = lens(512, 32, 0.5, 14.0)
    w = np.clip(w * 1.0, 0, 1) ** 1.6
    save_mask('fx_wound.png', w)
    reg('fx_wound', 'fx_wound.png', (512, 32), anchor=(0, 16), tint='ink (szczelina) / alarm → blood → scab (rdzeń)',
        note='rana po cięciu (sin^0,5, ostrzejsze brzegi); rdzeń = ta sama tekstura, Y × 0,29; poświata = ta sama w blood add, skala Y × 3')
    # błysk głowicy: soczewka + krzyż
    ss = 8; im = Image.new('L', (256 * ss, 128 * ss)); d = ImageDraw.Draw(im)
    hx, hy, ln = 171, 64, 170
    d.polygon([((hx - ln) * ss, hy * ss), (hx * ss, (hy - 4) * ss), ((hx + ln * 0.5) * ss, hy * ss), (hx * ss, (hy + 4) * ss)], fill=255)
    d.polygon([(hx * ss, (hy - 56) * ss), ((hx + 3) * ss, hy * ss), (hx * ss, (hy + 56) * ss), ((hx - 3) * ss, hy * ss)], fill=255)
    fm = _down(im, ss)
    fm = np.maximum(fm, np.clip(cv2.GaussianBlur(fm, (0, 0), 2.5) * 1.2, 0, 1) * 0.6)
    save_mask('fx_flash.png', fm)
    reg('fx_flash', 'fx_flash.png', (256, 128), anchor=(hx, hy), tint='bone (+ blood add pod spodem)',
        note='błysk głowicy cięcia: soczewka wzdłuż cięcia (170 px w tył, 85 w przód) + krzyż ±56; obracaj o kąt cięcia; skala X = długość/170')
    # linie pędu (klatki uderzeniowe): 90 klinów od r 118–173 do brzegu; na ekranie skala (3,3, 2,2) wokół S
    ss = 4; n = 1024; im = Image.new('L', (n * ss, n * ss)); d = ImageDraw.Draw(im)
    rng = np.random.default_rng(3); c = n / 2
    for _ in range(90):
        ang = rng.uniform(0, 2 * math.pi); r0 = 118 + rng.uniform(0, 55)
        ca, sa = math.cos(ang), math.sin(ang); nx, ny = -sa, ca; wd = rng.uniform(1.8, 5.5)
        p0 = (c + ca * r0, c + sa * r0); p1 = (c + ca * 740, c + sa * 740)
        d.polygon([((p0[0]) * ss, (p0[1]) * ss), ((p1[0] + nx * wd) * ss, (p1[1] + ny * wd) * ss),
                   ((p1[0] - nx * wd) * ss, (p1[1] - ny * wd) * ss)], fill=255)
    save_mask('fx_speed.png', _down(im, ss))
    reg('fx_speed', 'fx_speed.png', (1024, 1024), tint='bone / void-deep / blood',
        note='linie pędu promieniste (90 klinów od r 118–173 px); klatki uderzeniowe: skala (3,3, 2,2) wokół S; linie uderzenia okrzyku: skala ≈ (0,9, 0,35), alfa przez promień')


# ------------------------------------------------------------------ cząsteczki
def particles():
    def m_from(n_w, n_h, draw, ss=8):
        im = Image.new('L', (n_w * ss, n_h * ss)); d = ImageDraw.Draw(im); draw(d, ss)
        return _down(im, ss)
    Y, X = np.mgrid[0:16, 0:16].astype(np.float32) + 0.5
    r = np.hypot(X - 8, Y - 8)
    ember = np.clip(np.exp(-0.5 * (r / 2.6) ** 2) * 1.3, 0, 1)
    save_mask('p_ember.png', ember)
    reg('p_ember', 'p_ember.png', (16, 16), tint='alarm → blood → scab', blend='add', note='żar: miękki punkt (σ 2,6)')
    ash = m_from(12, 8, lambda d, s: d.polygon([(1 * s, 3 * s), (5 * s, 0.8 * s), (11 * s, 2.5 * s), (10 * s, 6 * s), (6 * s, 7.4 * s), (2 * s, 6 * s)], fill=255))
    ash = cv2.GaussianBlur(ash, (0, 0), 0.6) * 0.95
    save_mask('p_ash.png', ash)
    reg('p_ash', 'p_ash.png', (12, 8), tint='ash-light / flesh-dark', note='płatek popiołu (nieregularny)')
    def drop(d, s):
        d.ellipse([1.5 * s, 12.5 * s, 10.5 * s, 21.5 * s], fill=255)
        d.polygon([(2.2 * s, 15 * s), (6 * s, 1 * s), (9.8 * s, 15 * s)], fill=255)
    dm = m_from(12, 24, drop)
    save_mask('p_drop.png', dm)
    reg('p_drop', 'p_drop.png', (12, 24), anchor=(6, 17), tint='blood → scab',
        note='kropla krwi z ogonkiem (ogon w górę = przeciwnie do ruchu); obróć do kierunku ruchu, Y × (1 + |v|/800); zaczep = środek kropli')
    xs = (np.arange(32, dtype=np.float32) + 0.5) / 32
    hw = 2.6 * xs ** 1.4
    yy = np.abs(np.arange(6, dtype=np.float32) + 0.5 - 3)[:, None]
    sp = np.clip(hw[None, :] - yy + 0.5, 0, 1) * np.clip(xs * 1.2, 0, 1)[None, :]
    save_mask('p_spark.png', sp)
    reg('p_spark', 'p_spark.png', (32, 6), anchor=(30, 3), tint='bone → alarm → blood', blend='add',
        note='smuga iskry (głowica po prawej, zaczep); obróć do kierunku ruchu, skala X = |v|·0,03/30')
    sh = m_from(14, 14, lambda d, s: d.polygon([(2 * s, 4 * s), (8 * s, 1 * s), (13 * s, 6 * s), (9 * s, 13 * s), (4 * s, 11 * s)], fill=255))
    save_mask('p_shard.png', sh)
    reg('p_shard', 'p_shard.png', (14, 14), tint='flesh-dark / ink', note='odłamek posadzki (ostry wielokąt)')


# ------------------------------------------------------------------ arkusz
def sheet(path):
    m = json.load(open(META, encoding='utf-8'))
    items = [(k, v) for k, v in m.items() if not k.startswith('_')]
    pad, maxw = 14, 2400
    tiles = []
    for k, v in items:
        if k.startswith('sym_') or k.startswith('board'):
            pass
        im = Image.open(os.path.join(OUT, v['file'])).convert('RGBA')
        a = np.asarray(im, np.float32) / 255
        if v.get('channels'):           # pęknięcia: R = kolejność → podgląd rampą krew→kość
            o = ramp(a[..., 0], [(0, 'alarm'), (0.5, 'blood'), (1, 'bone-shade')])
            a = np.concatenate([o, a[..., 3:4]], -1)
        elif v.get('tint'):
            col = P[str(v['tint']).split(' ')[0].split('(')[0].strip()] if str(v['tint']).split(' ')[0] in P else P['bone']
            a = np.concatenate([np.broadcast_to(col, a.shape[:2] + (3,)), a[..., 3:4]], -1)
        elif v.get('blend') == 'none':
            a = np.concatenate([a[..., :3], np.ones_like(a[..., 3:4])], -1)
        s = min(1.0, 420 / max(a.shape[1], 1), 260 / max(a.shape[0], 1))
        if s < 1:
            a = cv2.resize(a, (max(1, int(a.shape[1] * s)), max(1, int(a.shape[0] * s))), interpolation=cv2.INTER_AREA)
        elif a.shape[0] < 30:
            a = cv2.resize(a, (a.shape[1] * 3, a.shape[0] * 3), interpolation=cv2.INTER_LINEAR)
        tiles.append((k, a))
    # układ w wierszach
    from PIL import ImageFont
    try:
        fnt = ImageFont.truetype('/usr/share/fonts/opentype/inter/Inter-SemiBold.otf', 13)
    except OSError:
        fnt = ImageFont.load_default()
    rows, row, x, rh = [], [], pad, 0
    for k, a in tiles:
        w = max(a.shape[1], 130)
        if x + w + pad > maxw and row:
            rows.append((row, rh)); row, x, rh = [], pad, 0
        row.append((k, a, x)); x += w + pad; rh = max(rh, a.shape[0] + 20)
    rows.append((row, rh))
    Ht = sum(r[1] + pad for r in rows) + pad
    cv = np.zeros((Ht, maxw, 3), np.float32); cv[:] = P['void-2']
    y = pad; labels = []
    for row, rh in rows:
        for k, a, x in row:
            h, w = a.shape[:2]
            reg_ = cv[y:y + h, x:x + w]; al = a[..., 3:4]
            reg_[:] = reg_ * (1 - al) + a[..., :3] * al
            labels.append((x, y + h + 3, k))
        y += rh + pad
    # rząd pomysłów per symbol: 3 szkice klatek kluczowych (wejście – szczyt – wybrzmienie)
    sym.SK.update({k[4:]: v['anchor'] for k, v in m.items() if k.startswith('sym_')})
    kf = sym.keyframes(OUT, 130)
    per_row = maxw // (3 * 130 + 3 * 4 + 24)
    nrows = (len(kf) + per_row - 1) // per_row
    add = np.zeros((nrows * (130 + 26) + 40, maxw, 3), np.float32); add[:] = P['void-deep']
    for i, (k, frs) in enumerate(kf):
        x0 = 14 + (i % per_row) * (3 * 134 + 24); y0 = 30 + (i // per_row) * 156
        for j, f in enumerate(frs):
            add[y0:y0 + 130, x0 + j * 134:x0 + j * 134 + 130] = f
        labels.append((x0, Ht + y0 + 132, 'sym_%s: wejście · szczyt · wybrzmienie' % k))
    labels.append((14, Ht + 8, 'POMYSŁY PER SYMBOL (szkice klatek kluczowych; ruch w grze – kod)'))
    cv = np.concatenate([cv, add], 0)
    im = Image.fromarray(_u8(cv)); d = ImageDraw.Draw(im)
    for x, yy, k in labels:
        d.text((x, yy), k, fill=tuple(int(c * 255) for c in P['bone-shade']), font=fnt)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path)
    print(path, im.size)


def main():
    if len(sys.argv) > 1 and sys.argv[1] == 'sheet':
        return sheet(sys.argv[2])
    os.makedirs(OUT, exist_ok=True)
    shouts(); glyph_atlas('s'); glyph_atlas('l'); units(); icons()
    for lang in LANGS: title(lang)
    subs(); plaques(); chains(); cracks(); soft(); particles()
    sym.build(save_mask, save_rgba, reg); sym.build_board(save_rgba, reg)
    meta['_contract'] = {'readme': 'art/anim_v3/reels_bonus_src/wygrane_v2/README.md',
                         'shout_c': [1660, 166], 'plaque_c': [1660, 222], 'ws_S': [699, 350], 'ws_sub_y': 540, 'ws_plq': [699, 640]}
    with open(META, 'w', encoding='utf-8') as fh:
        json.dump(meta, fh, ensure_ascii=False, indent=1); fh.write('\n')
    with open(os.path.join(OUT, 'glyphs.json'), 'w', encoding='utf-8') as fh:
        json.dump({'_format': '[x, y, w, h, ox, oy, adv] – README wygrane_v2', 's': meta['glyphs_s']['glyphs'],
                   'l': meta['glyphs_l']['glyphs']}, fh, ensure_ascii=False, indent=1); fh.write('\n')
    tot = 0
    for dp, _, fs in os.walk(OUT):
        tot += sum(os.path.getsize(os.path.join(dp, f)) for f in fs if f.endswith('.png'))
    print('%d części, PNG razem %.2f MB -> %s' % (len(meta) - 1, tot / 1048576, os.path.relpath(OUT, ROOT)))


if __name__ == '__main__':
    main()
