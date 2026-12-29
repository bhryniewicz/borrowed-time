#!/usr/bin/env python3
"""Wgranie do gry: taśmy + SpriteFrames, sprite spoczynkowy, plansza autora z mapą głębi, punkty efektów, wpisy manifestu (tylko id z „angel_sulphur”).
python3 wgraj.py <wynik tasmy.py>   (z katalogu repo)"""
import json, os, re, shutil, sys
import cv2, numpy as np
from PIL import Image
A = sys.argv[1] + '/'; HERE = os.path.dirname(os.path.abspath(__file__)); ID = 'boss_fig_angel_sulphur'; D = f'assets/anim/boss/{ID}/'; DS = .80
W, H, AX, AY = json.loads('[' + re.search(r'FRAME = \[([\d, ]+)\]', open(HERE + '/figure.js').read())[1] + ']'); T = json.load(open(A + 'tasmy.json')); os.makedirs(D, exist_ok=True)
for s, t in T.items():
    c = t['cols'] = Image.open(A + f'{ID}_{s}.png').width // W; assert c * W <= 16384 and Image.open(A + f'{ID}_{s}.png').size == (W * c, H * -(-t['frames'] // c)); shutil.copyfile(A + f'{ID}_{s}.png', D + f'{ID}_{s}.png')
# SpriteFrames
L = [f'[gd_resource type="SpriteFrames" load_steps={1 + len(T) + sum(t["frames"] for t in T.values())} format=3]\n'] + [f'[ext_resource type="Texture2D" path="res://{D}{ID}_{s}.png" id="{k + 1}"]' for k, s in enumerate(T)] + ['']; n = 0; an = []
for k, (s, t) in enumerate(T.items()):
    f = []
    for i in range(t['frames']): n += 1; L += [f'[sub_resource type="AtlasTexture" id="AtlasTexture_{n}"]', f'atlas = ExtResource("{k + 1}")', f'region = Rect2({i % t["cols"] * W}, {i // t["cols"] * H}, {W}, {H})', 'filter_clip = true', '']; f.append('{\n"duration": 1.0,\n"texture": SubResource("AtlasTexture_%d")\n}' % n)
    an.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s_%s",\n"speed": %s\n}' % (', '.join(f), str(t['loop']).lower(), ID, s, float(t['fps'])))
open(D + ID + '.tres', 'w').write('\n'.join(L + ['[resource]', 'animations = [' + ', '.join(an) + ']']) + '\n')
# sprite spoczynkowy = idle 0; stopy w osi kadru, wysokość × 2.5 (ZOOM) = wysokość na ekranie
im = Image.open(A + f'{ID}_idle.png').crop((0, 0, W, H)); bb = im.getbbox(); h = round((bb[3] - bb[1]) * DS / 2.5); FIG = round(h * 2.5 / DS, 1); k = h / (bb[3] - bb[1]); half = int(np.ceil(max(AX - bb[0], bb[2] - AX) * k)); im = im.crop(bb).convert('RGBa'); im = im.resize((round(im.width * k), h), Image.LANCZOS).convert('RGBA')
a = np.asarray(im).copy(); [a.__setitem__((y, a.shape[1] // 2, 3), max(a[y, a.shape[1] // 2, 3], 2)) for y in (0, -1)]; o = Image.new('RGBA', (half * 2, h)); o.paste(Image.fromarray(a), (max(0, round(half - (AX - bb[0]) * k)), 0)); assert o.getbbox()[1::2] == (0, h); o.save(f'assets/sprites/v3/cellar/{ID}.png', optimize=True)
# plansza autora bez zmian (1672×941 jak pozostałe) i mapa głębi do paralaksy jak w art/v3/boss_splash/gen_splash.py
P = 'assets/sprites/v3/boss_splash/boss_splash_angel_sulphur'; assert Image.open(HERE + '/ilustracja_autora.png').size == (1672, 941); shutil.copyfile(HERE + '/ilustracja_autora.png', P + '.png')
m = np.zeros((941, 1672), np.float32); cv2.fillPoly(m, [np.array([(210, 20), (400, 30), (660, 160), (800, 170), (870, 80), (950, 170), (1000, 260), (1090, 230), (1260, 300), (1220, 410), (1110, 440), (1230, 500), (1220, 600), (1080, 640), (1180, 930), (560, 930), (640, 720), (450, 700), (470, 560), (340, 520), (360, 380), (590, 260), (230, 160)], np.int32)], .6)
m = cv2.GaussianBlur(cv2.dilate(m, np.ones((25, 25))), (0, 0), 30); low = np.clip((np.arange(941) - 700) / 240., 0, 1)[:, None] ** 1.5; cv2.imwrite(P + '_depth.png', np.uint8(cv2.resize(np.maximum(m, low), (418, 236), interpolation=cv2.INTER_AREA) * 255))
# punkty efektów z modelu
pt = {s: [json.load(open(A + f'kl/{s}_{i:02d}.json')) for i in range(t['frames'])] for s, t in T.items()}; grp = lambda key: '  "%s": {\n' % key + ',\n'.join(f'    "{s}": {json.dumps([p[key] for p in pt[s]])}' for s in ('idle', 'walk', 'attack', 'hit')) + '\n  }'
open('data/boss_fx/angel_sulphur.json', 'w').write('{\n  "note": "Anioł Siarki (nazwa robocza) · ROBOCZE, jeszcze nic tego nie czyta. Punkty na każdej klatce taśm figury, px taśmy od stóp, figura zwrócona w prawo: chest – palenisko, head – twarz, strike – prawa dłoń (cios: attack, klatka %d). Liczy je model: art/v3/three/boss_figures/angel_sulphur_v4/",\n' % T['attack']['hit_frame'] + ',\n'.join(map(grp, ('chest', 'head', 'strike'))) + '\n}\n')
# manifest punktowo: stare wpisy angel_sulphur wypadają, nowe wchodzą przed boss_fig_overtime / boss_splash_boiler_warden_depth
SRC = 'three.js: art/v3/three/boss_figures/angel_sulphur_v4/ (z ilustracji autora, wariant A, 29.12.2026 – ROBOCZE)'
N = dict(idle='stanie: oddech pieca, klapy-miechy nabierają powietrza i zatrzaskują się jedna po drugiej, potem bucha para', walk='marsz: ciężkie kroki pod szatą (widać czubki żelaznych butów), osiad i zatrzask klap przy stąpnięciu, para i żar w rytmie kroku; stopa w podporze cofa się równo z marszem',
         attack='cios: klapy szeroko na sztorc, palenisko się otwiera, potem klapy zatrzaskują się jak miech, prawa ręka uderza, z brzucha bucha żar; hit_frame = uderzenie', hit='trafienie: odrzut, klapy zatrzaskują się i dzwonią, iskry z klatki', die='śmierć: kraty pękają, klapy odpadają po kolei, osiada w szacie i wali się na bok (hit_frame), aureola odtacza się i kładzie, żar gaśnie, stos się kruszy')
E = [dict(id=ID, file=f'assets/sprites/v3/cellar/{ID}.png', size=list(o.size), scale=1, display_scale=1, frames=1, category='Postacie', status='placeholder', filter='linear', source=SRC, note='Główny boss Braci Siarki, nazwa robocza (BossFigure): chodzący piec ze skrzydłami-klapami; taśmy _idle, _walk, _attack, _hit, _die. Jeszcze nie w data/bosses.json.')]
for s, t in T.items():
    e = dict(id=f'{ID}_{s}', file=f'{D}{ID}_{s}.png', category='Animacje', size=[W, H], scale=1, display_scale=DS, filter='linear', frames=t['frames'], fps=t['fps'], loop=t['loop'], durations=[1] * t['frames'], hit_frame=t['hit_frame'], gore='none', spriteframes=f'{D}{ID}.tres', animations=[f'{ID}_{s}'], anchor=[AX, AY], figure_h=FIG)
    if t['cols'] < t['frames']: e['cols'] = t['cols']   # dwa rzędy (limit 16384 px)
    if s == 'walk': e.update(loop_px=70.0, walk_px_s=35)
    e.update(status='placeholder', source=SRC, note=N[s]); E.append(e)
b = dict(scale=1, frames=1, category='Ekrany', status='placeholder'); z = dict(filter='linear', display_scale=1.0); S = [dict(id='boss_splash_angel_sulphur', file=P + '.png', size=[1672, 941], **b, source='autor 29.12.2026 (koncept Anioła Siarki)', **z, note='scenka przed salą bossa (BossSplash)'), dict(id='boss_splash_angel_sulphur_depth', file=P + '_depth.png', size=[418, 236], **b, source=SRC.split(' (')[0] + 'wgraj.py', **z, note='głębia ilustracji do paralaksy (jasne = bliżej)')]
tx = [l for l in open('data/assets.json').read().split('\n') if not re.match(r'\s*\{"id": "boss_(fig|splash)_angel_sulphur', l)]
for before, new in (('boss_fig_overtime', E), ('boss_splash_boiler_warden_depth', S)): i = next(i for i, l in enumerate(tx) if l.lstrip().startswith('{"id": "%s"' % before)); tx[i:i] = ['    ' + json.dumps(e, ensure_ascii=False) + ',' for e in new]
s = '\n'.join(tx); json.loads(s); open('data/assets.json', 'w').write(s); print('sprite', o.size, 'figure_h', FIG, 'idle0', bb)
