#!/usr/bin/env python3
"""Matowy wygląd figur bossów (preset `mat_b2` jak pokazy bębna): 3 płaskie tony na grupę, gruby kontur, bez faktury, nitów i połysku.
  P = preset('mat_b2', cfg) ; rgba = paint(bufory, cfg, P)      # cfg = mat.json bossa, wynik: barwa NA EKRANIE, uint8, rozmiar taśmy
  Image.fromarray(unshade(rgba, look)).save(...)                # barwa pliku gry (odwrotność shaders/creature.gdshader)
`bufory` – słownik tablic w rozdzielczości renderu (K× taśma, wiersze od góry): n (h,w,3) normalna, m materiał, r (h,w,2) położenie spoczynkowe x,y
[j.], z głębia bieżąca [j.], part numer części (0 = pusto), K; opcjonalnie heat (h,w) rozgrzanie 0…1, HEAT siła żaru, FL faza płomieni 0…1.
`z_plikow` składa je z trzech buforów f32 (układ: normalna+materiał | spoczynek x,y, z, część | reszta)."""
import json
import os

import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(HERE + '/../../../../..')
G = np.random.default_rng(7).random((512, 512)).astype(np.float32)
hx = lambda c: np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255
disk = lambda r: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))
blur = lambda a, s: cv2.GaussianBlur(a, (0, 0), max(s, .3))


def preset(name, cfg):
    return {**json.load(open(HERE + '/presets.json'))[name], **cfg.get('preset', {})}


def z_plikow(pre, w, h, K, **extra):
    a, b, c = [np.fromfile(f'{pre}_{k}.f32', np.float32).reshape(h * K, w * K, 4)[::-1] for k in range(3)]
    return dict(n=a[..., :3].copy(), m=np.round(a[..., 3]).astype(int), r=b[..., :2].copy(), z=b[..., 2].copy(), part=np.round(b[..., 3]).astype(int), c=c, K=K, **extra)


def vn(x, y, seed=0):
    x, y = x + seed * 37.7 + 900, y + seed * 17.3 + 900
    i, j = np.floor(x).astype(int), np.floor(y).astype(int)
    f, g = x - i, y - j
    f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
    at = lambda a, b: G[(j + b) % 512, (i + a) % 512]
    return ((at(0, 0) * (1 - f) + at(1, 0) * f) * (1 - g) + (at(0, 1) * (1 - f) + at(1, 1) * f) * g).astype(np.float32)


def shift(a, dy, dx, fill):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)] = a[max(0, -dy):h + min(0, -dy), max(0, -dx):w + min(0, -dx)]
    return o


def ss(a, b, x):
    x = np.clip((x - a) / (b - a), 0, 1)
    return x * x * (3 - 2 * x)


def kuwahara(a, ok, r):
    """Wygładzenie malarskie jak w demon_capsule/mat_post.py, ale tylko wewnątrz sylwetki."""
    k, w3, out, best = (r + 1, r + 1), ok.astype(np.float32), 0, 0
    lum = a @ np.float32([.3, .59, .11])
    for ax, ay in ((0, 0), (r, 0), (0, r), (r, r)):
        box = lambda q: cv2.blur(q, k, anchor=(ax, ay), borderType=cv2.BORDER_REPLICATE)
        n = np.maximum(box(w3), 1e-3)
        var = box(lum * lum * w3) / n - (box(lum * w3) / n) ** 2
        w = ((1 / (1e-5 + np.maximum(var, 0)) ** 2) * n)[..., None]
        out, best = out + w * box(a * w3[..., None]) / n[..., None], best + w
    return np.where(ok[..., None], out / best, a).astype(np.float32)


def paint(b, cfg, P, hook=None):
    full = b['part'].shape
    ys, xs = np.nonzero(b['part'] > 0)
    if not len(ys):
        return np.zeros((full[0] // b['K'], full[1] // b['K'], 4), np.uint8)
    pad = 12 * b['K']                                                      # liczymy tylko wycinek z figurą, wyrównany do px taśmy
    y0, x0 = max(0, (ys.min() - pad) // b['K'] * b['K']), max(0, (xs.min() - pad) // b['K'] * b['K'])
    y1, x1 = [min(f, a + -(-(m + pad - a) // b['K']) * b['K']) for f, a, m in ((full[0], y0, ys.max()), (full[1], x0, xs.max()))]
    cut = _paint({k: v[y0:y1, x0:x1] if isinstance(v, np.ndarray) else v for k, v in b.items()}, cfg, P, hook)
    out = np.zeros((full[0] // b['K'], full[1] // b['K'], 4), np.uint8)
    out[y0 // b['K']:y1 // b['K'], x0 // b['K']:x1 // b['K']] = cut
    return out


def _paint(b, cfg, P, hook):
    K, m, part, z = b['K'], b['m'], b['part'], b['z'].astype(np.float32)
    ok = part > 0
    H, W = ok.shape
    out = np.zeros((H // K, W // K, 4), np.uint8)
    if not ok.any():
        return out
    z = np.where(ok, z, -12.).astype(np.float32)
    rx, ry = b['r'][..., 0] * 32, b['r'][..., 1] * 32                      # położenie na ciele w px taśmy – farba nie pływa po bryle
    HEAT, FL = b.get('HEAT', 1.), b.get('FL', 0.)
    # --- grupy: numer grupy na piksel (czesci ma pierwszeństwo przed mat); ciało = obiekt dla konturu
    grp, names = np.full(ok.shape, -1), list(cfg['grupy'])
    for g, n in enumerate(names):
        grp[ok & np.isin(m, cfg['grupy'][n].get('mat', []))] = g
    for g, n in enumerate(names):
        grp[ok & np.isin(part, cfg['grupy'][n].get('czesci', []))] = g
    if (grp[ok] < 0).any():
        raise ValueError(f'materiały bez grupy: {sorted(set(m[ok & (grp < 0)].tolist()))}')
    obj = part.copy()
    for g, n in enumerate(names):
        if cfg['grupy'][n].get('razem'):                                   # cała grupa = jeden obiekt, bez linii w środku
            obj[grp == g] = 100000 + g
    for i, s in enumerate(cfg.get('sklej', [])):                           # wskazane części = jeden obiekt
        obj[np.isin(part, s)] = 200000 + i
    # skrawki części wystające zza innej (kilka px) dałyby czarne kropki – przejmuje je sąsiad
    bit, zar = np.zeros(ok.shape, bool), [g for g, n in enumerate(names) if cfg['grupy'][n].get('zar') or cfg['grupy'][n].get('drobne')]
    for o in np.unique(obj[ok]):
        k = obj == o
        ys, xs = np.nonzero(k)
        box = np.s_[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        _, lab, st, _ = cv2.connectedComponentsWithStats(k[box].astype(np.uint8), connectivity=8)
        bit[box] |= k[box] & (st[:, cv2.CC_STAT_AREA] < cfg.get('skrawek_px', 14) * K * K)[lab]
    bit &= ~np.isin(grp, zar)
    if bit.any():
        _, lab = cv2.distanceTransformWithLabels((bit | ~ok).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
        src = np.zeros(lab.max() + 1, np.int64)
        src[lab[~(bit | ~ok)]] = np.flatnonzero(~(bit | ~ok))
        at = src[lab[bit]]
        obj[bit], grp[bit], z[bit] = obj.ravel()[at], grp.ravel()[at], z.ravel()[at]
    of = lambda key: [g for g, n in enumerate(names) if cfg['grupy'][n].get(key)]
    glow = np.isin(grp, of('zar'))
    # --- światło w połowie rozdzielczości: miękkie wejście, twardy próg na końcu
    q = 2
    sm = lambda a: cv2.resize(a.astype(np.float32), (W // q, H // q), interpolation=cv2.INTER_AREA)
    zs, u = cv2.resize(z, (W // q, H // q), interpolation=cv2.INTER_NEAREST), K / q
    sh, ao = np.zeros_like(zs), np.zeros_like(zs)
    for k in range(3, 34, 3):
        d = int(round(k * u))
        sh = np.maximum(sh, np.clip((shift(zs, d, int(d * .75), -12.) - zs - k * .024) * 2.2, 0, 1) * (1 - k / 46))
    f = np.maximum(zs, -1.5)
    for R in (3, 9, 18):
        ao += np.clip((blur(f, R * u) - zs) * .8, 0, 1) / 3
    up = lambda a: cv2.resize(a, (W, H), interpolation=cv2.INTER_LINEAR)
    lam = np.clip(b['n'] @ (np.float32(P['swiatlo']) / np.linalg.norm(P['swiatlo'])), 0, 1) * ok
    t = P['podstawa'] + P['lampa'] * lam * (1 - P['cien'] * up(blur(sh, 1.2 * u))) - P['ao'] * up(ao)
    # wygładzenie światła wewnątrz jednego obiektu, żeby granica tonu była jedną spokojną linią
    s, acc, wt = P['gladko_px'] * K, np.zeros_like(t), np.zeros_like(t)
    for g in np.unique(grp[ok]):
        w = (grp == g).astype(np.float32)
        a, n = blur(t * w, s), blur(w, s)
        acc += np.where(w > 0, a / np.maximum(n, 1e-3), 0)
    t = np.where(ok, acc, 0) + (vn(rx / P['pedzel_px'], ry / (P['pedzel_px'] * 1.6), 3) - .5) * P['pedzel']
    # --- żar: jedyne światło własne; jasny środek, płomień idzie w górę i zapętla się bez skoku
    lick = 0
    if glow.any():
        U = FL % 1
        fl = lambda sx, sy, a, sd: vn(rx / sx, ry / sy - a * U, sd) * (1 - U) + vn(rx / sx, ry / sy - a * (U - 1), sd) * U
        lick = np.clip(.5 + (fl(17, 24, 3, 8) - .5) * (1 + 1.1 * U * (1 - U)), 0, 1)
    img = np.zeros((H, W, 3), np.float32)
    e, sf = P['progi'], P['miekko']
    for g, n in enumerate(names):
        k = grp == g
        if not k.any():
            continue
        C, v = cfg['grupy'][n], t[k] + cfg['grupy'][n].get('jasniej', 0)
        tony = np.stack([hx(c) for c in C['tony']])
        if C.get('zar'):
            core = blur(k.astype(np.float32), C.get('srodek_px', 14) * K)
            v = (core / max(core[k].max(), 1e-3))[k] * .62 + (lick[k] - .5) * C.get('plomien', .55) + .22 + (HEAT - 1) * .55
            pr = np.linspace(.42, .86, len(tony) - 1)
        else:
            pr = e if len(tony) == 3 else np.linspace(e[0], e[-1], len(tony) - 1) if len(tony) > 1 else []
        c = np.repeat(tony[:1], len(v), 0)
        for i, p in enumerate(pr):
            c += (tony[i + 1] - tony[i]) * ss(p - sf, p + sf, v)[:, None]
        img[k] = c
    if hook:                                                               # własny malunek bossa (symbole, twarz, cyfry): mat_hook.py, patrz MAT.md
        img = hook(img, b, {n: grp == g for g, n in enumerate(names)}, hx)
    # łuna żaru na pobliskiej bryle: jeden płaski ton (dwa przy samym palenisku), nie gradient
    hot = cfg.get('luna_barwa')
    if hot and (glow.any() or 'heat' in b):
        src = np.isin(grp, [g for g in of('zar') if cfg['grupy'][names[g]].get('luna')])
        L = blur(src.astype(np.float32), P['luna_px'] * K) * 1.5 * HEAT + (b['heat'] * .8 * HEAT if 'heat' in b else 0)
        L = blur(np.where(ok, L, 0).astype(np.float32), 1.5 * K) + (vn(rx / 15, ry / 15, 41) - .5) * .10
        cold = ok & ~glow & ~np.isin(grp, of('bez_luny'))
        for i, p in enumerate(P['luna']):
            w = (ss(p - .03, p + .03, L) * P['luna_sila'] * cold)[..., None]
            img = img * (1 - w) + hx(hot[i]) * w
    if P['malarsko_px']:
        img = kuwahara(img, ok, int(round(P['malarsko_px'] * K)))
    # --- jasna krawędź od góry-lewej tuż pod konturem: sylwetka odcina się od ciemnej posadzki
    r0, r1 = P['obrys_px'] * K, P['krawedz_px'] * K
    front = lambda d: ok & (z - shift(z, int(d * .8), int(d * .6), -12.) > .5)   # w stronę światła jest pusto albo dużo dalej
    rim = front(r0 + r1) & ~glow & ~np.isin(grp, of('bez_krawedzi'))
    lite = np.zeros_like(img)
    for g, n in enumerate(names):
        lite[grp == g] = hx(cfg['grupy'][n].get('krawedz', cfg['grupy'][n]['tony'][-1]))
    w = blur(rim.astype(np.float32), .3 * K)[..., None] * P['krawedz'] * ok[..., None]
    img = img * (1 - w) + lite * w
    # --- kontur: gruby na sylwetce i tam, gdzie część wyraźnie leży przed drugą; cienki na styku różnych obiektów
    big, thin = np.zeros((H, W), np.uint8), np.zeros((H, W), np.uint8)
    for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
        zn, on = shift(z, dy, dx, -12.), shift(obj, dy, dx, 0)
        d = ok & (on != obj) & (on > 0)
        big |= (d & (zn - z > P['skok'])).astype(np.uint8)                  # linia kładzie się na części dalszej
        thin |= (d & (zn >= z)).astype(np.uint8)
    noline = np.isin(grp, of('bez_konturu'))
    line = lambda a, px: blur(cv2.dilate(a, disk(max(1, int(round(px * K))))).astype(np.float32), .22 * K)
    ink = np.maximum(line(big, P['linia_px']) , line(thin, P['styk_px'] / 2))
    # linia nie wchodzi na część bliższą: maska „jestem dalej niż sąsiad w zasięgu linii”
    near = cv2.dilate(z, disk(int(round(P['linia_px'] * K))))
    ink *= np.where(near - z > P['skok'] * .6, 1, line(thin, P['styk_px'] / 2)) * ~noline
    pad = cv2.copyMakeBorder((~ok).astype(np.uint8), 1, 1, 1, 1, cv2.BORDER_CONSTANT, value=1)
    dist = cv2.distanceTransform(1 - pad, cv2.DIST_L2, 5)[1:-1, 1:-1]
    thick = cv2.dilate(dist, disk(int(round(r0 * 1.5))))                    # połowa grubości w tym miejscu: cienka obręcz nie znika pod konturem
    edge = np.clip((np.minimum(r0, thick * .5) * np.where(noline, .5, 1) - dist) / (.35 * K) + .5, 0, 1)   # obrys do środka: rozmiar sylwetki bez zmian
    ink = np.clip(np.maximum(ink, edge), 0, 1)[..., None]
    img = img * (1 - ink) + hx(P['kontur']) * ink
    # --- do rozmiaru taśmy, barwa przemnożona przez krycie
    a = ok.astype(np.float32)
    num, lab, st, _ = cv2.connectedComponentsWithStats(ok.astype(np.uint8), connectivity=8)
    small = np.nonzero(st[1:, cv2.CC_STAT_AREA] < cfg.get('okruch_px', 10) * K * K)[0] + 1
    a[np.isin(lab, small) & ~glow] = 0
    c = cv2.resize(img * a[..., None], (W // K, H // K), interpolation=cv2.INTER_AREA)
    a = cv2.resize(a, (W // K, H // K), interpolation=cv2.INTER_AREA)
    c = c / np.maximum(a, 1e-3)[..., None]
    out[..., :3], out[..., 3] = np.clip(c * 255 + .5, 0, 255) * (a > .004)[..., None], np.clip(a * 255 + .5, 0, 255)
    return out


def unshade(o, look=None):
    """Barwa na ekranie → barwa w pliku gry; look = pole `look` wpisu figury w data/assets.json, gdy je ma (gain, gamma)."""
    C = json.load(open(ROOT + '/data/balance.json'))['ui']['creature_look']
    gain, gamma = (look or {}).get('gain', C['boss_gain']), (look or {}).get('gamma', C['boss_gamma'])
    o = o.copy()
    o[..., :3] = np.round(np.clip(o[..., :3] / 255 / gain, 0, 1) ** (1 / gamma) * 255)
    return o
