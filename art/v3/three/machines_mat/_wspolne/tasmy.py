#!/usr/bin/env python3
"""Matowe taśmy pułapki – ta sama farba co u bossów (boss_figures/_mat/), inne wgrywanie. Instrukcja: ../README.md.
THREE_DIR=<pakiet three> [PX=128] [N=1] [DALEJ=1] python3 -B _wspolne/tasmy.py <id maszyny> <wynik> [idle:0 work:0,4 …] → <wynik>/kl/*.png
python3 -B _wspolne/tasmy.py <id> <wynik> --gra     → taśmy idle i work, sprite (= idle 0) i obrys celu, do plików z manifestu
python3 -B _wspolne/tasmy.py <id> --archiwum        → stare pliki i wpisy do art/v3/archiwum_maszyny_przed_matem/<id>/ (tylko raz)
python3 -B _wspolne/tasmy.py <id> --manifest        → filtr liniowy i źródło w data/assets.json (tylko wpisy tej maszyny)
python3 -B _wspolne/tasmy.py <id> <wynik> --plansza=<plik.png>   → przed/po, wszystkie klatki ×1 i wybrane ×3"""
import json
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TID = sys.argv[1]
ARGS = sys.argv[2:]
KAT = os.path.join(os.path.dirname(HERE), TID)
OUT = os.path.abspath(next((a for a in ARGS if not a.startswith('--')), '.'))
sys.path.insert(0, os.path.join(HERE, '../../boss_figures/_mat'))
sys.argv = [sys.argv[0], KAT, OUT, '--mat=mat_b2', *[a for a in ARGS if not a.startswith('--')][1:]]
import cv2                      # noqa: E402
import numpy as np              # noqa: E402
import tasmy as T               # noqa: E402  – boss_figures/_mat/tasmy.py
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

ROOT, ID, MAN = T.ROOT, f'machine_{TID}', T.MAN
ARCH = f'{ROOT}/art/v3/archiwum_maszyny_przed_matem/{TID}'
MOJE = [i for i in (ID, f'{ID}_idle', f'{ID}_work', f'{ID}_outline', f'machine_hd_{TID}') if i in MAN]
MAN[ID]['look'] = {'gain': 1, 'gamma': 1}      # Maszyny rysują się bez shaders/creature.gdshader: barwa pliku = barwa na ekranie
SKALA = 0.5                                    # px ekranu na px taśmy na posadzce (display_scale × floor_scale)


def klatki(t):
    return [Image.open(f'{OUT}/kl/{t}_{i:02d}.png') for i in range(T.TAPES[t])]


def obrys(im, px=4):
    """Obrys celu: kość, 4 px szerzej niż bryła, gładki brzeg; płótno 248."""
    bone = next(t['value'] for t in json.load(open(ROOT + '/assets/palette/tokens.json'))['color']['tokens'] if t['name'] == 'bone')
    a = cv2.resize(np.pad(np.asarray(im)[..., 3], px), None, fx=4, fy=4, interpolation=cv2.INTER_LINEAR)
    a = cv2.dilate((a > 127).astype(np.uint8) * 255, T.mat_look.disk(px * 4 - 1))
    a = cv2.resize(a, None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA)
    return Image.fromarray(np.dstack([np.full((*a.shape, 3), [int(bone[i:i + 2], 16) for i in (1, 3, 5)], np.uint8), a]))


def zapisz(im, f):
    """Zapis w tym samym rozmiarze co dotąd – inaczej błąd, bo rozsypałyby się klatki w grze."""
    assert Image.open(f).size == im.size, (f, im.size)
    im.save(f, optimize=True)


def gra():
    assert os.path.exists(ARCH + '/wpisy_manifestu.json'), 'najpierw --archiwum'
    for t, n in T.TAPES.items():
        e, P = MAN[f'{ID}_{t}'], np.zeros((240, 240 * n, 4), np.uint8)
        assert e['frames'] == n
        for i, im in enumerate(klatki(t)):
            P[:, i * 240:i * 240 + 240] = T.straight(np.asarray(im))
        zapisz(Image.fromarray(P), f"{ROOT}/{e['file']}")
        if t == 'idle':
            zapisz(Image.fromarray(P[:, :240]), f"{ROOT}/{MAN[ID]['file']}")
            zapisz(obrys(Image.fromarray(P[:, :240])), f"{ROOT}/{MAN[ID + '_outline']['file']}")
    print('wgrane:', ID)


def archiwum():
    if os.path.exists(ARCH + '/wpisy_manifestu.json'):
        sys.exit('archiwum już jest – nie nadpisuję')
    os.makedirs(ARCH, exist_ok=True)
    open(os.path.dirname(ARCH) + '/.gdignore', 'a').close()
    wpisy = [{k: v for k, v in MAN[i].items() if k != 'look'} for i in MOJE]
    for f in sorted({e['file'] for e in wpisy} | {MAN[ID]['spriteframes']}):
        shutil.copy2(f'{ROOT}/{f}', ARCH)
        if os.path.exists(f'{ROOT}/{f}.import'):
            shutil.copy2(f'{ROOT}/{f}.import', ARCH)
    json.dump(wpisy, open(ARCH + '/wpisy_manifestu.json', 'w'), ensure_ascii=False, indent=2)
    print(*sorted(os.listdir(ARCH)), sep='\n')


def manifest():
    """Świeży odczyt tuż przed zapisem; zmienia tylko filtry i źródło własnych wpisów."""
    p = ROOT + '/data/assets.json'
    d = json.load(open(p))
    for e in d['assets']:
        if e['id'] in MOJE:
            e['filter'] = 'linear'
            if 'floor_filter' in e:
                e['floor_filter'] = 'linear'
            e['source'] = f'three.js: art/v3/three/machines_mat/{TID}/ (mat_b2, wygląd matowy; poprzedni: art/v3/archiwum_maszyny_przed_matem/{TID}/)'
    s = json.dumps(d, ensure_ascii=False, indent=2) + '\n'
    open(p + f'.{TID}', 'w').write(s)
    os.replace(p + f'.{TID}', p)


def plansza(f):
    hit, F = MAN[ID]['hit_frame'], ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 15)
    stare = {t: Image.open(f"{ARCH}/{os.path.basename(MAN[f'{ID}_{t}']['file'])}").convert('RGBA') for t in T.TAPES}
    nowe = {t: Image.open(f"{ROOT}/{MAN[f'{ID}_{t}']['file']}").convert('RGBA') for t in T.TAPES}
    kl = [(t, i) for t, n in T.TAPES.items() for i in range(n)]
    duze = [('idle', 0), ('idle', 3), ('work', 0), ('work', hit - 1), ('work', hit), ('work', min(hit + 2, 7))]
    P = Image.new('RGB', (max(len(kl) * 130, len(duze) * 360), 2 * 150 + 2 * 390), (38, 35, 48))
    d, y = ImageDraw.Draw(P), 0
    for z, lista in ((1, kl), (3, duze)):
        for nazwa, src in (('PRZED', stare), ('PO', nowe)):
            for k, (t, i) in enumerate(lista):
                s = int(240 * SKALA * z)
                im = src[t].crop((i * 240, 0, i * 240 + 240, 240)).convert('RGBa')
                stary = nazwa == 'PRZED'
                im = (im.resize((120, 120), Image.NEAREST).resize((s, s), Image.NEAREST) if stary else im.resize((s, s), Image.BOX if z == 1 else Image.BILINEAR)).convert('RGBA')
                x = k * (s + (10 if z == 1 else 0))
                P.paste(im, (x, y + 24), im)
                d.text((x + 4, y + 3), f"{nazwa} ×{z} {t} {i}{'*' if t == 'work' and i == hit else ''}", font=F, fill=(230, 215, 205))
            y += 24 + int(240 * SKALA * z) + 6
    P.crop((0, 0, P.width, y)).save(f)


if __name__ == '__main__':
    if '--archiwum' in ARGS:
        archiwum()
    elif '--manifest' in ARGS:
        manifest()
    elif '--gra' in ARGS:
        gra()
    elif any(a.startswith('--plansza=') for a in ARGS):
        plansza(next(a[10:] for a in ARGS if a.startswith('--plansza=')))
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
