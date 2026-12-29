#!/usr/bin/env python3
"""Taśmy z klatek do gry: python3 gra.py <wynik z kl/ i tasmy.json> <katalog>   (JOBS=3)
Każda taśma ma własny kadr (wspólny prostokąt jej klatek) i stopy w `anchor`; siatka KOL kolumn. Aura: osobna taśma w połowie rozdzielczości, ta sama liczba klatek i tempo.
Wyjście: boss_fig_angel_nimbus_<taśma>.png, boss_fig_angel_nimbus_aura_<taśma>.png, sprite boss_fig_angel_nimbus.png, boss_fig_angel_nimbus.tres (+ _aura.tres) i wpisy.json"""
import json, os, subprocess, sys
from concurrent.futures import ProcessPoolExecutor
import cv2, numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); O, OUT = sys.argv[1:3]; ID = 'boss_fig_angel_nimbus'; KOL, SKALA, ZOOM, FX, FY = 6, .72, 2.5, 448, 624
RES = f'res://assets/anim/boss/{ID}/'; T = json.load(open(O + '/tasmy.json'))


def moce():   # moc i faza aury z tych samych poz co figura
    js = "import('./ruch.js').then((m) => { const o = {}; for (const t of m.TAPES) o[t.name] = Array.from({ length: t.frames }, (_, i) => m.pose(t.name, i).aura); console.log(JSON.stringify(o)); })"
    return json.loads(subprocess.run(['node', '--input-type=module', '-e', js], cwd=HERE, check=True, capture_output=True, text=True).stdout)


def aura(a):
    sys.argv = ['x']; import aura as A; from PIL import Image as I
    n, i, ph, moc = a; f = np.asarray(I.open(f'{O}/kl/{n}_{i:02d}.png'))[..., 3]; pad = 32; o = np.zeros((A.FH + pad, A.FW), np.uint8); im = A.aura_a(f, ph, moc)
    return n, i, cv2.resize(im, None, fx=.5, fy=.5, interpolation=cv2.INTER_NEAREST)


def box(fs, pad, step=2):
    m = np.any([f[..., 3] > 0 for f in fs], 0); ys, xs = np.where(m.any(1))[0], np.where(m.any(0))[0]; h, w = m.shape
    b = [max(0, xs[0] - pad), max(0, ys[0] - pad), min(w, xs[-1] + 1 + pad), min(h, ys[-1] + 1 + pad)]; return [int(b[0] // step * step), int(b[1] // step * step), int(-(-b[2] // step) * step), int(-(-b[3] // step) * step)]


def siatka(fs, b, plik):
    w, h = b[2] - b[0], b[3] - b[1]; r = -(-len(fs) // KOL); t = np.zeros((h * r, w * KOL, 4), np.uint8)
    for i, f in enumerate(fs): x, y = i % KOL * w, i // KOL * h; t[y:y + h, x:x + w] = f[b[1]:b[3], b[0]:b[2]]
    Image.fromarray(t).save(plik, optimize=True); return w, h


def tres(plik, L):
    o = [f'[gd_resource type="SpriteFrames" load_steps={sum(m["frames"] for _, _, _, m in L) + len(L) + 1} format=3]', '']; o += [f'[ext_resource type="Texture2D" path="{RES}{n}.png" id="{k + 1}"]' for k, (n, *_r) in enumerate(L)] + ['']; c = 0; an = []
    for k, (n, w, h, m) in enumerate(L):
        fr = []
        for i in range(m['frames']): c += 1; o += [f'[sub_resource type="AtlasTexture" id="AtlasTexture_{c}"]', f'atlas = ExtResource("{k + 1}")', f'region = Rect2({i % KOL * w}, {i // KOL * h}, {w}, {h})', 'filter_clip = true', '']; fr.append('{\n"duration": 1.0,\n"texture": SubResource("AtlasTexture_%d")\n}' % c)
        an.append('{\n"frames": [' + ', '.join(fr) + f'],\n"loop": {"true" if m["loop"] else "false"},\n"name": &"{n}",\n"speed": {float(m["fps"])}\n}}')
    open(plik, 'w').write('\n'.join(o) + '\n[resource]\nanimations = [' + ', '.join(an) + ']\n')


NOTA = {'idle': 'zawis: ciężkie machnięcie skrzydeł z falą od barku do końcówek, ciało unosi się po uderzeniu, szata i łańcuchy spóźnione, zębatki i aureola się kręcą, kryształ pulsuje', 'walk': 'lot: pochylony w kierunku ruchu, mocniejsze uderzenia skrzydeł, szata ciągnie się z tyłu; tempo walk_px_s = 35',
        'attack': 'cios: laska w górę razem ze skrzydłami, piorun się ładuje, uderzenie w dół – piorun z zębatki laski bije w posadzkę (hit_frame)', 'hit': 'trafienie: odrzut, skrzydła rozrzucone i zaraz łapią powietrze, kryształ przygasa', 'die': 'śmierć: lewe skrzydło pęka, potem prawe, lotki i zębatki odpadają, spada na posadzkę (hit_frame) i zapada się w szatę, aureola toczy się i staje, światło gaśnie'}
if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); K = {n: [np.asarray(Image.open(f'{O}/kl/{n}_{i:02d}.png')) for i in range(m['frames'])] for n, m in T.items()}; M = moce(); A = {n: [None] * m['frames'] for n, m in T.items()}
    with ProcessPoolExecutor(int(os.environ.get('JOBS', 3))) as ex:
        for n, i, im in ex.map(aura, [(n, i, i / m['frames'], M[n][i]) for n, m in T.items() for i in range(m['frames'])]): A[n][i] = im
    # sprite spoczynkowy: klatka 0 zawisu, stopy (punkt na posadzce) w środku dołu, 2.5 px ekranu na px
    f = K['idle'][0]; m = f[..., 3] > 0; xs = np.where(m.any(0))[0]; pol = max(FX - xs[0], xs[-1] + 1 - FX) + 4; top = np.where(m.any(1))[0][0] - 4; c = f[top:FY, FX - pol:FX + pol].astype(np.float32) / 255; s = SKALA / ZOOM; c[..., :3] *= c[..., 3:]
    w, h = round(c.shape[1] * s), round(c.shape[0] * s); c = cv2.resize(c, (w, h), interpolation=cv2.INTER_AREA); c[..., :3] /= np.maximum(c[..., 3:], 1e-4); sp = np.uint8(np.clip(c, 0, 1) * 255 + .5); sp[sp[..., 3] < 8] = 0; Image.fromarray(sp).save(f'{OUT}/{ID}.png')
    bb = Image.fromarray(sp).getchannel('A').getbbox(); fig_h = round((bb[3] - bb[1]) * ZOOM / SKALA)
    SRC = 'three.js: art/v3/three/boss_figures/angel_nimbus_v4/ (koncept autora nr 1, 29.12.2026)'; W = [dict(id=ID, file=f'assets/sprites/v3/cellar/{ID}.png', size=[w, h], scale=1, display_scale=1, frames=1, category='Postacie', status='placeholder', filter='linear', source=SRC,
             note='Główny boss NIMB-u na polu (BossFigure), jeszcze poza data/bosses.json: skrzydlaty anioł z aureolą-zębatką, unosi się nad posadzką; taśmy _idle, _walk, _attack, _hit, _die i biała aura pod figurą: _aura_<taśma>.')]
    figs, aury = [], []
    for n, m in T.items():
        for kind, fs, pad, d in (('', K[n], 12, 1), ('_aura', A[n], 2, 2)):
            i_ = f'{ID}{kind}_{n}'; b = box(fs, pad); fw, fh = siatka(fs, b, f'{OUT}/{i_}.png'); (aury if kind else figs).append((i_, fw, fh, m)); e = dict(id=i_, file=f'assets/anim/boss/{ID}/{i_}.png', category='Animacje', size=[fw, fh], scale=1, display_scale=SKALA * d, filter='linear', frames=m['frames'], fps=m['fps'], loop=m['loop'], durations=[1] * m['frames'],
                hit_frame=m['hit_frame'], gore='none', spriteframes=f'assets/anim/boss/{ID}/{ID}{kind}.tres', animations=[i_], anchor=[FX // d - b[0], FY // d - b[1]], figure_h=round(fig_h / d, 1) if d > 1 else fig_h)
            if n == 'walk': e['walk_px_s'] = 35
            W.append({**e, 'status': 'placeholder', 'source': SRC, 'note': NOTA[n] if not kind else f'biała aura POD figurą do taśmy {ID}_{n}: ta sama klatka i to samo tempo, pół rozdzielczości (figure_h już to liczy); gra jeszcze jej nie rysuje'}); print(i_, fw, fh, 'plik', fw * KOL, fh * -(-m['frames'] // KOL), 'anchor', e['anchor'])
    tres(f'{OUT}/{ID}.tres', figs); tres(f'{OUT}/{ID}_aura.tres', aury); json.dump(W, open(f'{OUT}/wpisy.json', 'w'), ensure_ascii=False, indent=1); print('sprite', w, h, 'figure_h', fig_h)
