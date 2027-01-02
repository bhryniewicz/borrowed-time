#!/usr/bin/env python3
"""Ciemna tonacja figur bossów (decyzja autora 2.01.2027) z GOTOWYCH taśm: bez renderu, sam przelicznik barw.
  python3 -B ciemniej.py <wynik> [id …]     → podgląd <wynik>/<id>.png (spoczynek i marsz: jasna | ciemna)
  python3 -B ciemniej.py --gra [id …]       → te same pliki gry, wszystkie taśmy i dodatki bossa; wpisy i .tres bez zmian (poza `source`)
Jasne oryginały: art/v3/archiwum_bossy_jasne/<id>/ (`SHA256SUMS`, `wpisy_manifestu.json`, `przeliczone.json` = sumy plików po przeliczeniu).
Można uruchamiać wiele razy: liczy zawsze z archiwum, a gdy plik gry zmienił się od ostatniego razu (nowa taśma z `tasmy.py --gra`), najpierw
odkłada go jako nowy jasny oryginał. Żelazny palacz ma ciemne barwy od razu w `iron_stoker_v4/mat.json` – tu go nie ma.
Zasada: barwa bossa zostaje, ale ciemnieje – cienie mocniej niż światła; czerwień ceglana idzie w wino; świecące akcenty (`jasne`) zostają."""
import fcntl
import hashlib
import json
import os
import shutil
import sys

import cv2
import numpy as np
from PIL import Image

import mat_look as L

ROOT, NASYC = L.ROOT, 1.2
ARCH = ROOT + '/art/v3/archiwum_bossy_jasne'
SOURCE = ' · ciemna tonacja: art/v3/three/boss_figures/_mat/ciemniej.py (2.01.2027)'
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

# grafiki umiejętności, które leżą na figurze albo są z tej samej materii co ona (gra rysuje je bez shadera figury)
DODATKI = {
    'boss_fig_bell_bailiff': ['boss_fx_bell_bailiff_bell'],
    'boss_fig_boiler_warden': ['boss_fx_boiler_warden_lantern', 'boss_fx_boiler_warden_lantern_out', 'boss_fx_boiler_warden_lantern_dark'],
    'boss_fig_distiller': ['boss_fx_distiller_glass', 'boss_fx_distiller_hose', 'boss_fx_distiller_mount'],
    'boss_fig_the_clog': ['boss_fx_the_clog_face', 'boss_fx_the_clog_goo'],
    'boss_fig_turned_back': ['boss_fx_turned_back_spike'],
}
BEZ_SHADERA = ['boss_fig_bell_bailiff_bell']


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


def suma(f):
    return hashlib.sha256(open(f, 'rb').read()).hexdigest()


def wgraj(b, man, g):
    """Wszystkie pliki bossa: jasny oryginał do archiwum (raz albo gdy przyszedł nowy), ciemny do gry."""
    d = f'{ARCH}/{b}'
    os.makedirs(d, exist_ok=True)
    swoje = [e for k, e in man.items() if k == b or k.startswith(b + '_')] + [man[k] for k in DODATKI.get(b, [])]
    po = json.load(open(d + '/przeliczone.json')) if os.path.exists(d + '/przeliczone.json') else {}
    if not po:
        json.dump(swoje, open(d + '/wpisy_manifestu.json', 'w'), ensure_ascii=False, indent=1)
        for t in {e['spriteframes'] for e in swoje if e.get('spriteframes')}:
            shutil.copy2(f'{ROOT}/{t}', d)
    for e in swoje:
        n, f = os.path.basename(e['file']), f"{ROOT}/{e['file']}"
        if po.get(n) != suma(f):
            shutil.copy2(f, f'{d}/{n}')
        raw = e['id'].startswith('boss_fx_') or e['id'] in BEZ_SHADERA
        a = np.asarray(Image.open(f'{d}/{n}').convert('RGBA'))
        Image.fromarray(ciemniej(a, BOSS[b], *((1., 1.) if raw else g))).save(f)
        po[n] = suma(f)
        json.dump(po, open(d + '/przeliczone.json', 'w'), indent=1)
    open(d + '/SHA256SUMS', 'w').write(''.join(f'{suma(f"{d}/{n}")}  {n}\n' for n in sorted(po)))
    print(b, len(swoje), flush=True)
    return [e['id'] for e in swoje]


def main():
    arg = [x for x in sys.argv[1:] if x != '--gra']
    gra = '--gra' in sys.argv
    wynik = None if gra else os.path.abspath(arg.pop(0))
    path = ROOT + '/data/assets.json'
    man = {e['id']: e for e in json.load(open(path))['assets']}
    C = json.load(open(ROOT + '/data/balance.json'))['ui']['creature_look']
    zmienione = []
    for b in arg or BOSS:
        g = (man[b].get('look', {}).get('gain', C['boss_gain']), man[b].get('look', {}).get('gamma', C['boss_gamma']))
        if gra:
            zmienione += wgraj(b, man, g)
            continue
        r = []
        for t, n in (('idle', 0), ('walk', 6)):
            q = man[f'{b}_{t}']
            (w, h), f = q['size'], f"{ARCH}/{b}/{os.path.basename(q['file'])}"
            im = Image.open(f if os.path.exists(f) else f"{ROOT}/{q['file']}").convert('RGBA')
            x, y = n % (im.width // w) * w, n // (im.width // w) * h
            a = np.asarray(im.crop((x, y, x + w, y + h)))
            r += [a, ciemniej(a, BOSS[b], *g)]
        K, x = Image.new('RGBA', (sum(a.shape[1] for a in r), max(a.shape[0] for a in r)), (42, 38, 47, 255)), 0
        for a in r:
            c = a.copy()
            c[..., :3] = np.clip((a[..., :3] / 255) ** g[1] * g[0] * 255, 0, 255)
            K.alpha_composite(Image.fromarray(c), (x, 0))
            x += a.shape[1]
        K.save(f'{wynik}/{b}.png')
    if gra:                                                                # `source` punktowo, na świeżo wczytanym manifeście
        blok = open(os.environ.get('BLOKADA', os.devnull), 'a')             # BLOKADA=<plik> – wspólna blokada zapisu manifestu
        if 'BLOKADA' in os.environ:
            fcntl.flock(blok, fcntl.LOCK_EX)
        txt = open(path).read()
        for k in zmienione:
            at = txt.index(f'"id": "{k}",')
            i = txt.index('"source": ', at) + 10
            v, n = json.JSONDecoder().raw_decode(txt[i:])
            if i < txt.index('\n    }', at) and SOURCE not in v:
                txt = txt[:i] + json.dumps(v + SOURCE, ensure_ascii=False) + txt[i + n:]
        json.loads(txt)
        open(path, 'w').write(txt)


if __name__ == '__main__':
    main()
