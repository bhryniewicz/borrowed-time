#!/usr/bin/env python3
"""Przyciemnione warianty figur bossów (próba 2.01.2027) z GOTOWYCH taśm: bez renderu, sam przelicznik barw.
  python3 -B ciemniej.py <wynik> [id …]         → podgląd <wynik>/<id>.png (spoczynek, klatka 0 i marsz, klatka 6: przed | po)
  python3 -B ciemniej.py --gra [id …]           → assets/anim/boss/ciemne/*_ciemny_{idle,walk}.png, .tres, sprite, wpisy manifestu
Zasada (jak „bordo” Palacza, iron_stoker_v4/mat_dark.json): barwa bossa zostaje, ale ciemnieje – cienie mocniej niż światła; czerwień
ceglana idzie w wino; świecące akcenty (`jasne`: zakres barwy w stopniach, próg nasycenia i jasności, 0…1) zostają jak były.
Po zmianie taśmy źródłowej wystarczy uruchomić jeszcze raz. Figury domyślne zostają bez zmian."""
import json
import os
import sys

import cv2
import numpy as np
from PIL import Image

import mat_look as L

ROOT, PO, TASMY, NASYC = L.ROOT, '_ciemny', ('idle', 'walk'), 1.2
# cien, swiatlo: mnożnik najciemniejszych i najjaśniejszych tonów ciała; jasne: [barwa od, do, nasycenie od, jasność od, mnożnik]
BOSS = {
    'boss_main': {'cien': .56, 'swiatlo': .72, 'jasne': [[28, 55, .6, .75, 1]]},
    'boss_mini': {'cien': .55, 'swiatlo': .70, 'jasne': [[22, 50, .7, .8, 1]]},
    'boss_fig_angel_nimbus': {'cien': .58, 'swiatlo': .70, 'jasne': [[195, 230, .45, .82, 1], [180, 240, .02, .97, 1]]},
    'boss_fig_angel_sulphur': {'cien': .64, 'swiatlo': .78, 'jasne': [[8, 50, .68, .7, 1]]},
    'boss_fig_boiler_warden': {'cien': .52, 'swiatlo': .68, 'jasne': [[85, 165, .24, .5, .96], [70, 165, .06, .88, 1]]},
    'boss_fig_overtime': {'cien': .50, 'swiatlo': .68, 'jasne': [[200, 230, .2, .84, 1]]},
    'boss_fig_bell_bailiff': {'cien': .56, 'swiatlo': .72, 'jasne': [[55, 125, .45, .55, 1]]},
    'boss_fig_distiller': {'cien': .58, 'swiatlo': .74, 'jasne': [[85, 165, .24, .35, .95]]},
    'boss_fig_the_clog': {'cien': .58, 'swiatlo': .74, 'jasne': [[195, 235, .3, .7, 1]]},
    'boss_fig_triple_seven': {'cien': .58, 'swiatlo': .74, 'jasne': [[18, 55, .55, .75, 1], [80, 165, .3, .4, 1], [350, 372, .7, .72, .86]]},
    'boss_fig_turned_back': {'cien': .74, 'swiatlo': .86, 'jasne': [[350, 375, .6, .6, 1]]},
}


def ciemniej(a, P, gain, gamma):
    """a: RGBA z pliku gry → RGBA; liczone na barwach z ekranu (shaders/creature.gdshader)."""
    s = (np.clip(a[..., :3] / 255, 0, 1) ** gamma * gain).astype(np.float32)
    h, S, V = cv2.split(cv2.cvtColor(np.clip(s, 0, 1), cv2.COLOR_RGB2HSV))
    lum = s @ np.float32([.3, .59, .11])
    k = P['cien'] + (P['swiatlo'] - P['cien']) * L.ss(.10, .62, lum)
    o = s * k[..., None]
    o = lum[..., None] * k[..., None] + (o - lum[..., None] * k[..., None]) * NASYC   # ciemniejsza barwa szarzeje w oczach
    # cienie lekko w fiolet
    o += np.float32([.016, .006, .030]) * ((1 - L.ss(.08, .32, lum)) * L.ss(.05, .09, lum))[..., None]
    # czerwień ceglana → wino: mniej zieleni, odrobina błękitu
    hr = (h + 180) % 360 - 180
    red = L.ss(-32, -12, hr) * (1 - L.ss(14, 30, hr)) * L.ss(.38, .62, S)
    o = o * (1 + red[..., None] * np.float32([-.06, -.22, .10]))
    # świecące akcenty zostają
    for od, do, sn, vn, m in P['jasne']:
        d = (h - od) % 360
        w = (d <= do - od) * L.ss(sn - .08, sn + .08, S) * L.ss(vn - .07, vn + .07, V)
        w = np.where(a[..., 3] > 0, w, 0).astype(np.float32)[..., None]
        o = o * (1 - w) + s * m * w
    out = a.copy()
    out[..., :3] = np.round(np.clip(o / gain, 0, 1) ** (1 / gamma) * 255)
    return out


def main():
    arg = [x for x in sys.argv[1:] if x != '--gra']
    gra = '--gra' in sys.argv
    wynik = None if gra else os.path.abspath(arg.pop(0))
    path = ROOT + '/data/assets.json'
    txt = open(path).read()
    man = {e['id']: e for e in json.loads(txt)['assets']}
    C = json.load(open(ROOT + '/data/balance.json'))['ui']['creature_look']
    nowe = {}
    for b in arg or BOSS:
        P, e = BOSS[b], man[b]
        g = (e.get('look', {}).get('gain', C['boss_gain']), e.get('look', {}).get('gamma', C['boss_gamma']))
        rob = lambda f: ciemniej(np.asarray(Image.open(f'{ROOT}/{f}').convert('RGBA')), P, *g)
        if not gra:
            r = []
            for t, n in (('idle', 0), ('walk', 6)):
                q = man[f'{b}_{t}']
                w, hh = q['size']
                im = Image.open(f"{ROOT}/{q['file']}").convert('RGBA')
                x, y = n % (im.width // w) * w, n // (im.width // w) * hh
                a = np.asarray(im.crop((x, y, x + w, y + hh)))
                r += [a, ciemniej(a, P, *g)]
            K = Image.new('RGBA', (sum(a.shape[1] for a in r), max(a.shape[0] for a in r)), (42, 38, 47, 255))
            x = 0
            for a in r:
                c = a.copy()
                c[..., :3] = np.clip((a[..., :3] / 255) ** g[1] * g[0] * 255, 0, 255)
                K.alpha_composite(Image.fromarray(c), (x, 0))
                x += a.shape[1]
            K.save(f'{wynik}/{b}.png')
            continue
        nowe[b] = wgraj(b, e, man, rob)
    if gra:
        txt = open(path).read()                                            # świeżo: w trakcie liczenia manifest mógł się zmienić
        ids = {e['id'] for e in json.loads(txt)['assets']}
        for b, r in nowe.items():
            txt = wpisz(txt, b, [x for x in r if x['id'] not in ids])
        json.loads(txt)
        open(path, 'w').write(txt)


def wgraj(b, e, man, rob):
    n, d = b + PO, 'assets/anim/boss/ciemne'
    os.makedirs(f'{ROOT}/{d}', exist_ok=True)
    wspolne = {'status': 'placeholder', 'source': 'art/v3/three/boss_figures/_mat/ciemniej.py z taśm figury domyślnej (2.01.2027 – PRÓBA do oceny)',
               'note': f'Przyciemniony wariant {b}; włącza go pole figure bossa w data/bosses.json. Na razie tylko idle i walk.'}
    nowe = [{**e, 'id': n, 'file': os.path.dirname(e['file']) + f'/{n}.png', **wspolne}]
    Image.fromarray(rob(e['file'])).save(f"{ROOT}/{nowe[0]['file']}")
    ext, sub, anim, i = [], [], [], 0
    for j, t in enumerate(TASMY):
        q = man[f'{b}_{t}']
        r = {**q, 'id': f'{n}_{t}', 'file': f'{d}/{n}_{t}.png', 'spriteframes': f'{d}/{n}.tres', 'animations': [f'{n}_{t}'], **wspolne}
        nowe.append(r)
        o = Image.fromarray(rob(q['file']))
        o.save(f"{ROOT}/{r['file']}")
        ext.append(f'[ext_resource type="Texture2D" path="res://{r["file"]}" id="{j + 1}"]')
        (w, h), kol, kl = q['size'], o.width // q['size'][0], []
        for k in range(q['frames']):
            i += 1
            sub.append(f'[sub_resource type="AtlasTexture" id="A{i}"]\natlas = ExtResource("{j + 1}")\nregion = Rect2({k % kol * w}, {k // kol * h}, {w}, {h})\nfilter_clip = true\n')
            kl.append('{\n"duration": %s,\n"texture": SubResource("A%d")\n}' % (float((q.get('durations') or [1] * q['frames'])[k]), i))
        anim.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s_%s",\n"speed": %s\n}' % (', '.join(kl), str(q['loop']).lower(), n, t, float(q['fps'])))
    open(f'{ROOT}/{d}/{n}.tres', 'w').write(f'[gd_resource type="SpriteFrames" load_steps={i + len(ext) + 1} format=3]\n\n' + '\n'.join(ext) + '\n\n'
                                            + '\n'.join(sub) + '\n[resource]\nanimations = [' + ', '.join(anim) + ']\n')
    print(n)
    return nowe


def wpisz(txt, b, nowe):
    """Punktowo za wpisem figury, reszta pliku bez zmian."""
    if nowe:
        at = txt.index(f'"id": "{b}",')
        end = txt.index('\n    }', at) + 6
        txt = txt[:end] + ''.join(',\n' + '\n'.join('    ' + y for y in json.dumps(x, ensure_ascii=False, indent=2).split('\n')) for x in nowe) + txt[end:]
    return txt


if __name__ == '__main__':
    main()
