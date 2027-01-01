#!/usr/bin/env python3
"""Wspólne efekty walki (pułapki, zaklęcia na sali, wyrwy, zniszczona Maszyna): pikselowa taśma → matowa.
Kształt, klatki, rozmiar arkusza i kotwice zostają co do piksela te same; zmienia się tylko farba: gładki brzeg, 3–6 płaskich
barw z palety figur, ciemny kontur, bez ditheru, ziarna i poświaty.
  python3 fx_mat.py <katalog wyników> [id …]      próba (czyta pliki z ARCH, a gdy ich tam nie ma – z gry)
  python3 fx_mat.py --gra [id …]                  zapis do gry; stary plik najpierw do ARCH
Lista taśm i odstępstwa: fx_mat.json (sig – wygładzenie barw w px sztuki, k – ile barw, kontur – px, aureola – barwa jednej
płaskiej obwódki światła, jasne – próg światła: ciemniejsza poświata odpada, obierz – false = nie zdejmuj dawnego obrysu, prad – jądra zimne zamiast kremowych, rodzina – tylko te barwy, zanik – kształt z 1. klatki, dalej tylko krycie, stopnie – barwy od najciemniejszej wprost, zawin – kafel poziomy, prog – próg sylwetki, brzeg – wygładzenie sylwetki, ciecie – jej próg, ciemniej – mnożnik jasności)."""
import json
import os
import shutil
import sys

import cv2
import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + '/../../../../..')
ARCH = ROOT + '/art/v3/archiwum_bossy_przed_matem/wspolne/fx'
CFG = json.load(open(os.path.dirname(os.path.abspath(__file__)) + '/fx_mat.json'))
S = 3
INK = '#0d0b12'
BARWY = ('#17141c #241f2b #33303d #4a4756 #6b6878 #8f8c9b #b3aeb8 '          # żelazo, kamień, para
         '#4d2531 #8f4c50 #c68475 #6b3b3a '                                   # miedź, skóra
         '#2c0b13 #4c101b #6a1622 #8c1f2a #b02a33 #cf3430 #d9544a '                 # czerwień
         '#e2602f #f4913f #ffc070 '                                            # żar
         '#a08a84 #c9b2a6 #e8d4c6 #fff0dc '                                   # kość, sól, jądro światła
         '#5b3a28 #94602f #c99247 #ecc27a '                                   # mosiądz
         '#1d3328 #24453a #2f5a43 #4b8a62 #79bd86 #b9e3b4 '                           # ektoplazma
         '#14233f #234a7c #3b78b8 #78b3e0 #dcf0fb').split()                    # prąd
rgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255
PAL = np.array([rgb(h) for h in BARWY], np.float32)
lab = lambda c: cv2.cvtColor(c.reshape(-1, 1, 3).astype(np.float32), cv2.COLOR_RGB2LAB).reshape(-1, 3)
PLAB = lab(PAL)


def krata(a):
    """Bok piksela sztuki w pikselach pliku."""
    for p in (4, 3, 2):
        h, w = a.shape[0] // p * p, a.shape[1] // p * p
        b = a[:h, :w].reshape(h // p, p, w // p, p, 4)
        if h == a.shape[0] and w == a.shape[1] and (np.ptp(b, axis=(1, 3)).max(-1) > 8).mean() < .002:
            return p
    return 1


KREM, ZIMNE = ('#fff0dc', '#e8d4c6', '#c9b2a6', '#a08a84'), ('#dcf0fb',)       # jądro światła: prąd zimne, reszta ciepłe
RODZINY = {'ekto': [h for h in BARWY if h in ('#1d3328', '#2f5a43', '#4b8a62', '#79bd86', '#b9e3b4')]}


def przypisz(c, k, ciemniej, o):
    """k barw taśmy → najbliższe barwy palety (odcień ważniejszy niż jasność)."""
    L = lab(c * ciemniej)
    L = L[np.random.default_rng(1).choice(len(L), min(len(L), 40000), False)]
    cv2.setRNGSeed(1)
    k = len(o['stopnie']) if 'stopnie' in o else k
    k = min(k, len(np.unique(L.round(), axis=0)))
    _, _, cen = cv2.kmeans(L.astype(np.float32), k, None, (3, 40, .5), 3, cv2.KMEANS_PP_CENTERS)
    out = []
    wolno = np.array([(h in RODZINY[o['rodzina']]) if 'rodzina' in o else h not in (KREM if o.get('prad') else ZIMNE) for h in BARWY])
    for q in cen:
        d = PLAB - q
        out.append(int(np.argmin(np.where(wolno, d[:, 0] ** 2 * .6 + (d[:, 1:] ** 2).sum(1), 1e9))))
    if 'stopnie' in o:
        for t, i in zip(o['stopnie'], np.argsort(cen[:, 0])):
            out[i] = BARWY.index(t)
    return cen, np.array(out)


def klatka(f, p, cen, na, o, W, H):
    z = f[p // 2::p, p // 2::p].astype(np.float32) / 255
    a = z[..., 3]
    if a.max() < .06:
        return np.zeros((H, W, 4), np.float32)
    moc = float(np.percentile(a[a > .05], o.get('pct', 92)))
    m = a >= moc * o.get('prog', .55)
    L = lab(z[..., :3] * o.get('ciemniej', 1.))[:, 0].reshape(a.shape)
    if o.get('jasne'):                                                       # światło: poświata nie wchodzi do sylwetki
        m &= z[..., :3].max(-1) > o['jasne']
    if o.get('obierz', True):                                                # dawny czarny obrys = miejsce nowego konturu
        poza = cv2.dilate((~np.pad(m, 1)).astype(np.uint8), np.ones((3, 3), np.uint8))[1:-1, 1:-1] > 0
        m2 = m & ~(poza & (L < 13))
        if m2.sum() > .12 * m.sum():
            m = m2
    zam = cv2.morphologyEx(np.pad(m, 2).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8))[2:-2, 2:-2] > 0
    gest = m.sum() / max(1, zam.sum())                                       # < 1 = zanika kratką ditheru
    if gest < .86 and not o.get('jasne'):
        moc *= max(.25, round(gest * 5) / 5)
        pelna = zam
    else:
        pelna = m
    # kawałki mniejsze niż 2 px sztuki znikają, małe zostają okrągłą kropką
    n, lb, st, cent = cv2.connectedComponentsWithStats(pelna.astype(np.uint8), connectivity=8)
    drob, duze = [], np.zeros_like(pelna)
    for i in range(1, n):
        if st[i, 4] < o.get('kropka', 5) * (4 if p == 1 else 1):
            if st[i, 4] >= o.get('pyl', 2) * (4 if p == 1 else 1):
                drob.append((cent[i], st[i, 4], lb == i))
        else:
            duze |= lb == i
    c = z[..., :3] * o.get('ciemniej', 1.)
    d = ((lab(c)[:, None] - cen[None]) ** 2)
    et = na[np.argmin(d[..., 0] * .8 + d[..., 1] + d[..., 2], 1)].reshape(a.shape)
    w, h = a.shape[1] * p * S, a.shape[0] * p * S
    br = cv2.BORDER_WRAP if o.get('zawin') else cv2.BORDER_CONSTANT
    P = 8

    def gladko(x, s):
        x = cv2.copyMakeBorder(x.astype(np.float32), P, P, P, P, br if br == cv2.BORDER_CONSTANT else cv2.BORDER_WRAP)
        x = cv2.GaussianBlur(x, (0, 0), s)
        x = cv2.resize(x, None, fx=p * S, fy=p * S, interpolation=cv2.INTER_CUBIC)
        q = P * p * S
        return x[q:-q, q:-q]

    u = 1. if p > 1 else 2.
    M = gladko(duze, o.get('brzeg', .75) * u) > o.get('ciecie', .38)
    wagi = gladko(duze, o.get('sig', 1.) * u) + 1e-4
    best, kol = np.full((h, w), -1., np.float32), np.zeros((h, w), np.int32)
    for t in np.unique(et[duze]) if duze.any() else []:
        q = gladko(duze & (et == t), o.get('sig', 1.) * u) / wagi
        if t in LIGHT:
            q *= o.get('jadro', 1.12)                                       # jasne jądra nie giną w wygładzaniu
        kol = np.where(q > best, t, kol)
        best = np.maximum(best, q)
    for (x, y), pole, gdzie in drob:
        r = max(1.5, (pole / np.pi) ** .5 * p * 1.05) * S
        kr = np.zeros((h, w), np.uint8)
        cv2.circle(kr, (int((x + .5) * p * S), int((y + .5) * p * S)), int(r), 1, -1)
        M |= kr > 0
        t = et[gdzie]
        kol[kr > 0] = t[np.argmax(PLAB[t, 0])]
    im = np.zeros((h, w, 4), np.float32)
    if not M.any():
        return np.zeros((H, W, 4), np.float32)
    r = o.get('kontur', 2.) * S
    wd = np.pad(M, ((0, 0), (40, 40)), 'wrap') if o.get('zawin') else M
    dist = cv2.distanceTransform((~wd).astype(np.uint8), cv2.DIST_L2, 5)
    dist = dist[:, 40:-40] if o.get('zawin') else dist
    # drobiny mają cieńszy kontur niż bryły, inaczej zostaje sam tusz
    n, lb, st, _ = cv2.connectedComponentsWithStats(wd.astype(np.uint8), connectivity=8)
    mal = np.isin(lb, np.flatnonzero(st[:, 4] < 110 * S * S))
    dm = cv2.distanceTransform((~(wd & ~mal)).astype(np.uint8), cv2.DIST_L2, 5)
    dm = dm[:, 40:-40] if o.get('zawin') else dm
    if o.get('aureola'):
        im[dist < r + 3.5 * S] = (*rgb(o['aureola']), o.get('aureola_a', .3))
    if r:
        im[(dm < r) | (dist < r * .6)] = (*rgb(o.get('tusz', INK)), 1)
    im[M, :3], im[M, 3] = PAL[kol[M]], 1
    im[..., :3] *= im[..., 3:]
    im = cv2.resize(im, (W, H), interpolation=cv2.INTER_AREA)
    return im * min(1., moc)


LIGHT = [i for i, h in enumerate(BARWY) if h in ('#fff0dc', '#dcf0fb', '#ffc070', '#b9e3b4')]


def sol(W, H, n):
    """Bryzg soli od nowa: kilkanaście grudek po łuku zamiast setki pikseli; ten sam zasięg i czas co stara taśma."""
    out, g = np.zeros((H * S, W * n * S, 4), np.float32), np.random.default_rng(7)
    x0, y0, N = W / 2, H - 28, 17
    a = np.linspace(-1, 1, N) + g.uniform(-.06, .06, N)
    v, r0, ob = g.uniform(.3, 1.2, N), np.where(np.arange(N) % 3 == 0, 8.5, g.uniform(4, 6.5, N)), g.uniform(0, 3, N)
    for f in range(n):
        u, lay = (f + .6) / n, []
        for i in np.argsort(r0):
            x = x0 + a[i] * 86 * v[i] * u ** .62
            y = min(y0 + 18 - 3 * abs(a[i]), y0 - (150 * (1.15 - .5 * abs(a[i])) * u - 190 * u * u) * v[i])
            r = r0[i] * (1 if u < .7 else max(.35, 1 - (u - .7) * 2))
            k = np.linspace(0, 2 * np.pi, 7)[:-1] + ob[i] + u * 4 * a[i]
            lay.append((np.stack([x + r * np.cos(k), y + r * .88 * np.sin(k)], 1), x, y, r))
        kaf = np.zeros((H * S, W * S, 4), np.float32)
        for q, x, y, r in lay:
            P = np.int32(np.round(q * S))
            cv2.polylines(kaf, [P], True, (*map(float, rgb(INK)), 1.), int(4 * S), cv2.LINE_8)
            m = np.zeros(kaf.shape[:2], np.uint8)
            cv2.fillPoly(m, [P], 1)
            kaf[m > 0] = (*rgb('#c9b2a6'), 1)
            M = np.float32([[1, 0, -.35 * r * S], [0, 1, -.45 * r * S]])
            kaf[(m > 0) & (cv2.warpAffine(m, M, m.shape[::-1]) == 0)] = (*rgb('#a08a84'), 1)
            kaf[(m > 0) & (cv2.warpAffine(m, -M + np.float32([[2, 0, 0], [0, 2, 0]]), m.shape[::-1]) == 0)] = (*rgb('#e8d4c6'), 1)
        out[:, f * W * S:(f + 1) * W * S] = kaf
    return cv2.resize(out, (W * n, H), interpolation=cv2.INTER_AREA)


def tasma(src, W, H, o):
    im = np.asarray(Image.open(src).convert('RGBA'))
    if o.get('rysuj') == 'sol':
        out = sol(W, H, im.shape[1] // W)
        out[..., :3] /= np.maximum(out[..., 3:], 1e-4)
        return Image.fromarray(np.uint8(np.clip(out, 0, 1) * 255 + .5)), 1
    p = o.get('p') or krata(im)
    z = im[p // 2::p, p // 2::p].reshape(-1, 4)
    cen, na = przypisz(z[z[:, 3] > 140][:, :3].astype(np.float32) / 255, o.get('k', 6), o.get('ciemniej', 1.), o) if (z[:, 3] > 140).any() \
        else przypisz(z[z[:, 3] > 20][:, :3].astype(np.float32) / 255, o.get('k', 6), 1., o)
    for a, b in o.get('zamien', {}).items():
        na[na == BARWY.index(a)] = BARWY.index(b)
    out = np.zeros(im.shape, np.float32)
    for y in range(0, im.shape[0], H):
        for x in range(0, im.shape[1], W):
            if o.get('zanik') and (x or y):                                  # rzecz leży i znika: kształt z 1. klatki, krycie z gęstości kratki
                ile = (im[y:y + H, x:x + W, 3] > 99).sum() / max(1, (im[:H, :W, 3] > 99).sum())
                out[y:y + H, x:x + W] = out[:H, :W] * min(1., round(ile * 8) / 8)
                continue
            out[y:y + H, x:x + W] = klatka(im[y:y + H, x:x + W], p, cen, na, o, W, H)
    a = out[..., 3:]
    c = np.where(a > 0, out[..., :3] / np.maximum(a, 1e-4), 0)
    return Image.fromarray(np.uint8(np.clip(np.dstack([c, a]), 0, 1) * 255 + .5)), p


if __name__ == '__main__':
    gra = '--gra' in sys.argv
    arg = [x for x in sys.argv[1:] if x != '--gra']
    cel = None if gra else arg.pop(0)
    man = {a['id']: a for a in json.load(open(ROOT + '/data/assets.json'))['assets']}
    zrob = {}
    for g in CFG['grupy']:
        for i in g['id']:
            zrob[i] = {**g.get('pola', {}), **CFG['osobno'].get(i, {})}
    for i, o in zrob.items():
        if arg and i not in arg:
            continue
        rel = man[i]['file']
        st = f'{ARCH}/{rel}'
        if gra:
            os.makedirs(os.path.dirname(st), exist_ok=True)
            if not os.path.exists(st):
                shutil.copy2(f'{ROOT}/{rel}', st)
                shutil.copy2(f'{ROOT}/{rel}.import', st + '.import')
        W, H = o.get('kadr') or man[i]['size']
        im, p = tasma(st if os.path.exists(st) else f'{ROOT}/{rel}', W, H, o)
        f = f'{ROOT}/{rel}' if gra else f'{cel}/{rel}'
        os.makedirs(os.path.dirname(f), exist_ok=True)
        im.save(f, optimize=True)
        print(i, im.size, 'p', p, flush=True)
