"""Wgranie Inkasenta prądu do gry (woła mat_tasmy.py <wynik> --gra): taśmy, sprite, .tres, ikona, punkt przewodnika na klatkach i wpisy manifestu.
Manifest pod blokadą z LOCK (albo data/assets.json.lock). Powtórne uruchomienie podmienia tylko własne wpisy. Potem import Godota."""
import fcntl
import json
import os
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(HERE + '/../../../../..')
ID, DIR, FX = 'boss_fig_storm_wraith', 'assets/anim/boss/boss_fig_storm_wraith', 'boss_fx_storm_wraith_icon'
SPRITE, ICON = f'assets/sprites/v3/cellar/{ID}.png', f'assets/sprites/v3/boss_fx/{FX}.png'
W, H, AX, AY = json.load(open(HERE + '/mat.json'))['kadr']
SRC = 'three.js: art/v3/three/boss_figures/storm_wraith_v4/ (matowe bryły z konturem, mat_b2, ciemna tonacja; 2.01.2027, z ilustracji autora boss_splash_storm_wraith)'
NOTE = {
    'idle': 'stanie: wisi nad posadzką, płomienie i strzępy falują, obręcze spóźniają się za ciałem',
    'walk': 'lot: pochylony w przód, dół odpływa w tył, iskry na przewodniku',
    'attack': 'cios: ręka w tył i w górę, potem bat z ektoplazmy w przód, łuki po ciele',
    'hit': 'trafienie: odrzut i rozbryzg ektoplazmy',
    'die': 'śmierć: przeciążenie rozrywa go od środka, ektoplazma gaśnie, żelazo spada na posadzkę (hit_frame) na pustą szatę',
    'charge': 'ładowanie: przysiada, ręce przy przewodniku, łuki po ciele; prowadzi scripts/ui/boss_fx/storm_wraith.gd',
    'vent': 'rozładowanie: klatka 0 = uderzenie, ręce na boki, pioruny z przewodnika; potem opada do lotu; prowadzi scripts/ui/boss_fx/storm_wraith.gd'}


def ikona():
    """Przewodnik z piorunem: płaskie tony z konturem, rysowane ×8."""
    k = 8
    im = Image.new('RGBA', (96 * k, 96 * k))
    d = ImageDraw.Draw(im)
    cyl = [((26, 82, 70, 92), '#353242'), ((32, 62, 64, 82), '#474456'), ((22, 56, 74, 66), '#747286'), ((38, 46, 58, 56), '#3a558a')]
    bolt = [(58, 4), (34, 30), (46, 32), (36, 52), (66, 24), (53, 22), (66, 6)]
    for (x0, y0, x1, y1), _ in cyl:
        d.rectangle([(x0 - 4) * k, (y0 - 4) * k, (x1 + 4) * k, (y1 + 4) * k], fill='#0f0d14')
    for (x0, y0, x1, y1), c in cyl:
        d.rectangle([x0 * k, y0 * k, x1 * k, y1 * k], fill=c)
        d.rectangle([(x0 + (x1 - x0) * .62) * k, y0 * k, x1 * k, y1 * k], fill=tuple(int(int(c[i:i + 2], 16) * .62) for i in (1, 3, 5)))
    p = [(x * k, y * k) for x, y in bolt]
    d.line(p + p[:2], fill='#0f0d14', width=9 * k, joint='curve')
    d.polygon(p, fill='#dfe9ff')
    d.line([p[3], p[4], p[5], p[6]], fill='#86a8f2', width=3 * k)
    return im.resize((96, 96), Image.LANCZOS)


def sprite(wynik, straight):
    """Sprite: idle 0 w wysokości 136 px (jak Komornik), stopy w środku szerokości. Zwraca też figure_h."""
    im = np.asarray(Image.open(f'{wynik}/kl/idle_00.png')).astype(np.float32)
    al = im[..., 3] > 40
    y, x = np.where(al.any(1))[0], np.where(al.any(0))[0]
    fh, half = int(y[-1] - y[0] + 1), int(max(AX - x[0], x[-1] - AX)) + 2
    s = fh / 136
    w = int(np.ceil(half / s)) * 2
    im[..., :3] *= im[..., 3:] / 255
    m = np.float32([[1 / s, 0, w / 2 - AX / s], [0, 1 / s, -y[0] / s]])
    o = cv2.warpAffine(cv2.GaussianBlur(im, (0, 0), s * .42), m, (w, 136), flags=cv2.INTER_LINEAR)
    o[..., :3] /= np.maximum(o[..., 3:] / 255, 1e-3)
    return Image.fromarray(straight(np.clip(o, 0, 255))), fh


def punkty(tapes):
    """Czubek przewodnika na każdej klatce: [x, y] px taśmy od stóp, zwrot w prawo."""
    js = ("import{registerHooks}from'node:module';import{pathToFileURL as u}from'node:url';"
          "registerHooks({resolve:(s,c,n)=>s==='three'?{url:u(process.env.THREE_DIR+'/build/three.module.js').href,shortCircuit:true}:n(s,c)});"
          "const F=await import(u(process.argv[1]).href),T=JSON.parse(process.argv[2]),o={};"
          "for(const[n,k]of Object.entries(T))o[n]=Array.from({length:k},(_,i)=>{const t=F.build(n,i).tip;return[Math.round(t[0]*32),-Math.round(t[1]*32)]});console.log(JSON.stringify(o))")
    return json.loads(subprocess.run(['node', '--input-type=module', '-e', js, HERE + '/figure.js', json.dumps(tapes)], capture_output=True, text=True, check=True).stdout)


def tres(tapes, meta):
    L, A, S, k = [f'[gd_resource type="SpriteFrames" load_steps={len(tapes) + sum(tapes.values()) + 1} format=3]\n'], [], [], 0
    for i, (n, c) in enumerate(tapes.items(), 1):
        L.append(f'[ext_resource type="Texture2D" path="res://{DIR}/{ID}_{n}.png" id="{i}"]')
        fr = []
        for j in range(c):
            k += 1
            A.append(f'\n[sub_resource type="AtlasTexture" id="A{k}"]\natlas = ExtResource("{i}")\nregion = Rect2({j * W}, 0, {W}, {H})\nfilter_clip = true')
            fr.append(f'{{\n"duration": 1.0,\n"texture": SubResource("A{k}")\n}}')
        S.append(f'{{\n"frames": [{", ".join(fr)}],\n"loop": {str(meta[n]["loop"]).lower()},\n"name": &"{ID}_{n}",\n"speed": {float(meta[n]["fps"])}\n}}')
    return '\n'.join(L + A) + f'\n\n[resource]\nanimations = [{", ".join(S)}]\n'


def wgraj(wynik, tapes, straight):
    import re
    brak = [f'{n}:{i}' for n, c in tapes.items() for i in range(c) if not os.path.exists(f'{wynik}/kl/{n}_{i:02d}.png')]
    if brak:
        return 'brakuje klatek, nic nie wgrane: ' + ' '.join(brak)
    meta = {n: {'fps': int(f), 'loop': l == 'true', 'hit': None if h == 'null' else int(h)} for n, f, l, h in
            re.findall(r"name: '(\w+)', frames: \d+, fps: (\d+), loop: (\w+), hit: (\w+)", open(HERE + '/ruch.js').read())}
    os.makedirs(f'{ROOT}/{DIR}', exist_ok=True)
    for n, c in tapes.items():
        P = np.zeros((H, W * c, 4), np.uint8)
        for i in range(c):
            P[:, i * W:(i + 1) * W] = straight(np.asarray(Image.open(f'{wynik}/kl/{n}_{i:02d}.png')))
        Image.fromarray(P).save(f'{ROOT}/{DIR}/{ID}_{n}.png')
    open(f'{ROOT}/{DIR}/{ID}.tres', 'w').write(tres(tapes, meta))
    sp, fh = sprite(wynik, straight)
    sp.save(f'{ROOT}/{SPRITE}')
    ikona().save(f'{ROOT}/{ICON}')
    fx = f'{ROOT}/data/boss_fx/storm_wraith.json'
    t = open(fx).read()
    line = '  "conductor": ' + json.dumps(punkty(tapes), separators=(',', ':')) + ','
    old = re.search(r'^  "conductor": .*$', t, re.M)
    t = t.replace(old.group(0), line) if old else t.replace('  "mist": {', line + '\n  "mist": {', 1)
    json.loads(t)
    open(fx, 'w').write(t)
    E = [{'id': ID, 'file': SPRITE, 'size': list(sp.size), 'scale': 1, 'display_scale': 1, 'frames': 1, 'category': 'Postacie', 'status': 'ok', 'filter': 'linear', 'source': SRC,
          'note': 'Boss losowy 9 na polu (BossFigure): duch z ektoplazmy z przewodnikiem i obręczami na plecach; taśmy _idle, _walk, _attack, _hit, _die, _charge, _vent.'}]
    for n, c in tapes.items():
        m = meta[n]
        E.append({'id': f'{ID}_{n}', 'file': f'{DIR}/{ID}_{n}.png', 'category': 'Animacje', 'size': [W, H], 'scale': 1, 'display_scale': round(136 * 2.5 / fh, 4), 'filter': 'linear',
                  'frames': c, 'fps': m['fps'], 'loop': m['loop'], 'durations': [1] * c, 'hit_frame': m['hit'], 'gore': 'none', 'spriteframes': f'{DIR}/{ID}.tres',
                  'animations': [f'{ID}_{n}'], 'anchor': [AX, AY], 'figure_h': fh, **({'loop_px': 70.0, 'walk_px_s': 35} if n == 'walk' else {}), 'status': 'ok', 'source': SRC, 'note': NOTE[n]})
    E.append({'id': FX, 'file': ICON, 'size': [96, 96], 'scale': 1, 'display_scale': 0.35, 'frames': 1, 'category': 'Interfejs', 'status': 'placeholder', 'filter': 'linear',
              'source': 'art/v3/three/boss_figures/storm_wraith_v4/wpisy.py (2.01.2027 – ROBOCZE)', 'note': 'przewodnik z piorunem: zapowiedź wyładowania bossa 9 w walce i przed PLAY'})
    man = ROOT + '/data/assets.json'
    with open(os.environ.get('LOCK', man + '.lock'), 'a') as lk:
        fcntl.flock(lk, fcntl.LOCK_EX)
        d = json.load(open(man))
        own = {e['id'] for e in E}
        L = [a for a in d['assets'] if a['id'] not in own]
        k = [a['id'] for a in L].index('boss_fig_boiler_warden_die') + 1
        d['assets'] = L[:k] + E + L[k:]
        with open(man + '.sw', 'w') as f:
            f.write(json.dumps(d, ensure_ascii=False, indent=2) + '\n')
        os.replace(man + '.sw', man)
    print('wgrane:', ID, *tapes, 'figure_h', fh, 'sprite', sp.size)
    return 0
