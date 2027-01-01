#!/usr/bin/env python3
"""Matowe taśmy stwora z fali. Instrukcja: ../README.md.
THREE_DIR=<pakiet three> [PX=128] [N=1] [DALEJ=1] python3 -B _wspolne/tasmy.py <rodzaj> <wynik> [idle:0 walk:0,4 …] → <wynik>/kl/*.png
… <rodzaj> <wynik> --podglad[=<plik>]   arkusz gotowych klatek: ×1 (wielkość w grze) i ×3, na posadzce
… <rodzaj> --archiwum                   stare pliki i wpisy → art/v3/archiwum_potwory_przed_matem/<rodzaj>/ (raz)
… <rodzaj> <wynik> --gra                sprite i taśmy do plików gry (rozmiar, klatki, `anchor` z manifestu)
… <rodzaj> --manifest                   filtr liniowy i źródło własnych wpisów (wołaj przez flock!)
… <rodzaj> <wynik> --plansza=<plik>     przed / po: wszystkie klatki ×1, wybrane ×3"""
import json
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
KIND = sys.argv[1]
ARGS = sys.argv[2:]
KAT = os.path.join(os.path.dirname(HERE), KIND)
OUT = os.path.abspath(next((a for a in ARGS if not a.startswith('--')), '.'))
sys.path.insert(0, os.path.join(HERE, '../../boss_figures/_mat'))
sys.argv = [sys.argv[0], KAT, OUT, '--mat=mat_b2', *[a for a in ARGS if not a.startswith('--')][1:]]
import numpy as np              # noqa: E402
import tasmy as T               # noqa: E402  – boss_figures/_mat/tasmy.py
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

ROOT, ID, MAN = T.ROOT, f'victim_{KIND}', T.MAN
ARCH = f'{ROOT}/art/v3/archiwum_potwory_przed_matem/{KIND}'
STANY = [s for s in ('idle', 'walk', 'attack', 'hit', 'die') if f'{ID}_{s}' in MAN]      # timebomb: `death` to ten sam plik co `die`
MOJE = [i for i in MAN if i == ID or i.startswith(ID + '_')]
T.TAPES.clear()
T.TAPES.update({s: MAN[f'{ID}_{s}']['frames'] for s in STANY})
LOOK = json.load(open(ROOT + '/data/balance.json'))['ui']['creature_look']
MAN[ID]['look'] = {'gain': LOOK['gain'], 'gamma': LOOK['gamma']}   # jasność, którą dokłada shaders/creature.gdshader
ZOOM = MAN[ID]['display_scale'] * 1.39                             # px ekranu na px taśmy (Damned.FIG_ZOOM)
# grubości w px ekranu takie same u wszystkich sześciu: taśmy mają różną skalę (chochlik 0.80, reszta ok. 0.47)
GRUB = {'obrys_px': 1.0, 'linia_px': 1.05, 'styk_px': .75, 'krawedz_px': .9, 'gladko_px': 1.0, 'malarsko_px': .6, 'pedzel_px': 13}
T.PRE.update({k: v / ZOOM for k, v in GRUB.items()}, **T.CFG.get('preset', {}))
PZ = json.load(open(KAT + '/pozy.json'))
POSADZKA = (48, 45, 60)


def klatki(t):
    return [Image.open(f'{OUT}/kl/{t}_{i:02d}.png') for i in range(T.TAPES[t])]


def zaczep(t):
    """Punkt (środek obrysu, podłoga) w kadrze klatki gry; `idle` i sprite nie mają `anchor` – liczy go dawny obrys."""
    x0, _, x1, y1 = PZ['obrys']
    return MAN[f'{ID}_{t}'].get('anchor') or [(x0 + x1) / 2, y1]


def wytnij(im, t):
    (w, h), (ax, ay), (_, _, AX, AY) = MAN[f'{ID}_{t}']['size'], zaczep(t), T.CFG['kadr']
    dx, dy = int(round(AX - ax)), int(round(AY - ay))
    return im.crop((dx, dy, dx + w, dy + h))


def gra():
    assert os.path.exists(ARCH + '/wpisy_manifestu.json'), 'najpierw --archiwum'
    for t, n in T.TAPES.items():
        e = MAN[f'{ID}_{t}']
        w, h = e['size']
        P = np.zeros((h, w * n, 4), np.uint8)
        for i, im in enumerate(klatki(t)):
            c, a = wytnij(im, t), np.asarray(im)[:T.CFG['kadr'][3], :, 3].astype(int).sum()
            b = np.asarray(c)[..., 3].astype(int)
            if b.sum() < a * .999 or (b[:, 0] > 40).any() or (b[:, -1] > 40).any() or (b[0] > 40).any():
                print(f'{t}:{i} dotyka brzegu kadru gry albo się w nim nie mieści')
            P[:, i * w:i * w + w] = T.straight(np.asarray(c))
        f = f"{ROOT}/{e['file']}"
        assert Image.open(f).size == (w * n, h), f
        Image.fromarray(P).save(f, optimize=True)
        if t == 'idle':
            s = Image.fromarray(P[:, :w])
            f = f"{ROOT}/{MAN[ID]['file']}"
            assert Image.open(f).size == s.size, f
            s.save(f, optimize=True)
            print('obrys sprite\'a:', obrys(s), 'był', PZ['obrys'], '– wysokość i dół mają się zgadzać do 1 px (od nich zależy skala w grze)')
    print('wgrane:', ID, *T.TAPES)


def obrys(im):
    return list(Image.fromarray((np.asarray(im)[..., 3] > 25).astype(np.uint8) * 255).getbbox())


def archiwum():
    if os.path.exists(ARCH + '/wpisy_manifestu.json'):
        sys.exit('archiwum już jest – nie nadpisuję')
    os.makedirs(ARCH, exist_ok=True)
    open(os.path.dirname(ARCH) + '/.gdignore', 'a').close()
    wpisy = [{k: v for k, v in MAN[i].items() if k != 'look'} for i in MOJE]
    for f in sorted({e['file'] for e in wpisy} | {e['spriteframes'] for e in wpisy if e.get('spriteframes')}):
        shutil.copy2(f'{ROOT}/{f}', ARCH)
        if os.path.exists(f'{ROOT}/{f}.import'):
            shutil.copy2(f'{ROOT}/{f}.import', ARCH)
    json.dump(wpisy, open(ARCH + '/wpisy_manifestu.json', 'w'), ensure_ascii=False, indent=2)
    print(*sorted(os.listdir(ARCH)), sep='\n')


def manifest():
    """Świeży odczyt tuż przed zapisem; zmienia tylko pola własnych wpisów."""
    p = ROOT + '/data/assets.json'
    d = json.load(open(p))
    for e in d['assets']:
        if e['id'] in MOJE:
            e['filter'] = 'linear'
            e['source'] = f'three.js: art/v3/three/creatures_mat/{KIND}/ (mat_b2, wygląd matowy; poprzedni: art/v3/archiwum_potwory_przed_matem/{KIND}/)'
    open(p + f'.{KIND}', 'w').write(json.dumps(d, ensure_ascii=False, indent=2) + '\n')
    os.replace(p + f'.{KIND}', p)
    print('manifest:', *MOJE)


def na_ekranie(im, z, kontur=True):
    """Klatka tak, jak wygląda w grze: jasność shadera, ciemny kontur i cienka jasna krawędź, ×z."""
    import cv2
    a = np.asarray(im.convert('RGBA')).astype(np.float32) / 255
    a = np.pad(a, ((0, 0), (8, 8), (0, 0)))
    al = a[..., 3:]
    p = np.dstack([np.clip(a[..., :3] ** LOOK['gamma'] * LOOK['gain'], 0, 1) * al, al])
    w, h = int(round(p.shape[1] * ZOOM * z)), int(round(p.shape[0] * ZOOM * z))
    p = cv2.resize(p, (w, h), interpolation=cv2.INTER_AREA if z == 1 else cv2.INTER_LINEAR)
    d1, d2 = [cv2.dilate(p[..., 3], T.mat_look.disk(int(round(r * z)))) for r in (2, 3)]
    o = np.dstack([np.full((h, w, 3), .85), d2 * .35])
    o[..., :3] *= o[..., 3:]
    if not kontur:                                                  # w `die` gra gasi kontur (LOOK.no_outline)
        o, d1 = o * 0, d1 * 0
    for lay in (np.dstack([np.full((h, w, 3), np.float32([.1, .1, .11])) * d1[..., None], d1]), p):
        o = lay + o * (1 - lay[..., 3:])
    return Image.fromarray((np.dstack([o[..., :3] / np.maximum(o[..., 3:], 1e-3), o[..., 3]]) * 255).clip(0, 255).astype(np.uint8))


def arkusz(wiersze, f):
    """wiersze: [(nazwa, powiększenie, [(podpis, klatka)])]"""
    F = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 13)
    gotowe = [(n, [(p, na_ekranie(i, z, not p.startswith('die'))) for p, i in l]) for n, z, l in wiersze]
    P = Image.new('RGB', (max(sum(i.width for _, i in l) for _, l in gotowe), sum(max(i.height for _, i in l) + 22 for _, l in gotowe)), POSADZKA)
    d, y = ImageDraw.Draw(P), 0
    for n, l in gotowe:
        h, x = max(i.height for _, i in l), 0
        for k, (p, i) in enumerate(l):
            P.paste(i, (x, y + 20 + h - i.height), i)
            d.text((x + 3, y + 3), (n + ' ' if not k else '') + p, font=F, fill=(230, 215, 205))
            x += i.width
        y += h + 22
    P.save(f)


def podglad(f):
    k = sorted(x[:-4] for x in os.listdir(OUT + '/kl'))
    k.sort(key=lambda n: (STANY.index(n[:-3]), n))
    l = [(n, wytnij(Image.open(f'{OUT}/kl/{n}.png'), n[:-3])) for n in k]
    arkusz([('', 1, l[i:i + 14]) for i in range(0, len(l), 14)] + ([('', 3, l[i:i + 5]) for i in range(0, len(l), 5)] if len(l) <= 15 else []), f)


def plansza(f):
    def zbior(kat):
        o = {}
        for t in STANY:
            e = MAN[f'{ID}_{t}']
            im, w = Image.open(f"{kat}/{os.path.basename(e['file'])}" if kat == ARCH else f"{ROOT}/{e['file']}").convert('RGBA'), e['size'][0]
            o.update({(t, i): im.crop((i * w, 0, i * w + w, e['size'][1])) for i in range(e['frames'])})
        return o
    A, B, hit = zbior(ARCH), zbior(ROOT), MAN[f'{ID}_die'].get('hit_frame', 4)
    w = []
    for grupa in (['idle'], ['walk', 'attack'], ['hit', 'die']):
        for n, S in (('PRZED', A), ('PO', B)):
            w.append((n, 1, [(f'{t} {i}', v) for (t, i), v in S.items() if t in grupa]))
    for ks in ([('idle', 0), ('walk', 2), ('walk', 5), ('attack', 1), ('attack', 3)], [('hit', 0), ('die', 2), ('die', hit), ('die', hit + 2)]):
        for n, S in (('PRZED ×3', A), ('PO ×3', B)):
            w.append((n, 3, [(f'{t} {i}', S[t, i]) for t, i in ks]))
    arkusz(w, f)


if __name__ == '__main__':
    o = {a.split('=')[0]: a.partition('=')[2] for a in ARGS if a.startswith('--')}
    if '--archiwum' in o:
        archiwum()
    elif '--manifest' in o:
        manifest()
    elif '--gra' in o:
        gra()
    elif '--podglad' in o:
        podglad(o['--podglad'] or OUT + '/podglad.png')
    elif '--plansza' in o:
        plansza(o['--plansza'])
    else:
        os.path.isdir(os.environ.get('THREE_DIR', '')) or sys.exit('ustaw THREE_DIR=<pakiet three>')
        os.makedirs(OUT + '/kl', exist_ok=True)
        J = [(p[0], i) for a in (T.ARG[2:] or T.TAPES) for p in [a.split(':')] for i in (map(int, p[1].split(',')) if len(p) > 1 else range(T.TAPES[p[0]]))]
        J = [j for j in J if not (os.environ.get('DALEJ') and os.path.exists(f'{OUT}/kl/{j[0]}_{j[1]:02d}.png'))]
        with T.ProcessPoolExecutor(int(os.environ.get('N', 1))) as ex:
            for r in ex.map(T.job, [J[k:k + 7] for k in range(0, len(J), 7)]):
                if r:
                    print(r, flush=True)
                if 'BŁĄD' in r:
                    sys.exit(1)
