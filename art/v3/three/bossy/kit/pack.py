#!/usr/bin/env python3
"""Klatki z paint.py -> taśmy PNG + SpriteFrames + sprite statyczny; wpisy manifestu wypisuje na ekran (wkleja się je ręcznie).
python3 pack.py <raw> <klatki> <id grafiki, np. boss_fig_boiler_warden> <wysokość na ekranie px> <źródło>"""
import sys, os, json, numpy as np
from PIL import Image
raw, fr, art, hpx, src = sys.argv[1], sys.argv[2], sys.argv[3], float(sys.argv[4]), sys.argv[5]
root = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../../../..')); d = f'assets/anim/boss/{art}'; os.makedirs(f'{root}/{d}', exist_ok=True)
M = json.load(open(f'{raw}/meta.json')); S = M['px'] / 2; ZOOM = 2.5; NOTE = dict(idle='unoszenie w miejscu, pętla', walk='marsz: sunie pochylony, pętla', attack='cios latarnią w marszu, pętla; hit_frame = uderzenie', hit='trafienie, jednorazowo: odrzut', die='śmierć, jednorazowo: osuwa się i rozwiewa')
f = {t['name']: [Image.open(f'{fr}/{t["name"]}_{i:02d}.png') for i in range(t['frames'])] for t in M['tapes']}; ents, ext, sub, an = [], [], [], []; k = 0
v = M['tapes'][0]['view']; box = M['body']      # obrys ciała [x0, y0, x1, y1] w jednostkach ekranu; dół = stopy
fh = round((box[3] - box[1]) * S); still = f['idle'][0].crop([round((box[0] - v[0]) * S), round((v[3] - box[3]) * S), round((box[2] - v[0]) * S), round((v[3] - box[3]) * S) + fh])
z = hpx / ZOOM / fh; still = still.resize((round(still.width * z), round(fh * z)), Image.LANCZOS); a = np.asarray(still).copy()
for y in (0, -1): a[y, a.shape[1] // 2, 3] = max(a[y, a.shape[1] // 2, 3], 2)      # obrys alfa = pełna wysokość (figure_tape.gd liczy z niej skalę)
Image.fromarray(a).save(f'{root}/assets/sprites/v3/cellar/{art}.png', optimize=True); still = a.shape
base = dict(status='placeholder', filter='linear', source=src)
ents.append(dict(id=art, file=f'assets/sprites/v3/cellar/{art}.png', size=[still[1], still[0]], scale=1, display_scale=1, frames=1, category='Postacie', **base, note='Boss losowy na polu (BossFigure); taśmy _idle, _walk, _attack, _hit, _die.'))
for n, t in enumerate(M['tapes'], 1):
    ims, tv = f[t['name']], t['view']; A = np.max([np.asarray(i)[..., 3] for i in ims], 0) > 5; ax, ay = round(-tv[0] * S), round((tv[3] - box[1]) * S); xs, ys = np.where(A.any(0))[0], np.where(A.any(1))[0]; P = 12     # zapas na kontur z shadera
    hw = max(ax - xs[0], xs[-1] + 1 - ax) + P; y0, y1 = ys[0] - P, ys[-1] + 1 + P; w, h = int(2 * hw), int(y1 - y0); o = Image.new('RGBA', (w * len(ims), h)); name = f'{art}_{t["name"]}'
    for i, im in enumerate(ims): o.paste(im.crop((ax - hw, y0, ax + hw, y1)), (w * i, 0))
    o.save(f'{root}/{d}/{name}.png', optimize=True); ext.append(f'[ext_resource type="Texture2D" path="res://{d}/{name}.png" id="{n}"]'); du = t.get('durations', [1] * len(ims)); q = []
    for i in range(len(ims)): k += 1; sub.append(f'[sub_resource type="AtlasTexture" id="A{k}"]\natlas = ExtResource("{n}")\nregion = Rect2({w * i}, 0, {w}, {h})\nfilter_clip = true\n'); q.append(f'{{"duration": {float(du[i])}, "texture": SubResource("A{k}")}}')
    an.append(f'{{"frames": [{", ".join(q)}], "loop": {str(t["loop"]).lower()}, "name": &"{name}", "speed": {float(t["fps"])}}}')
    e = dict(id=name, file=f'{d}/{name}.png', category='Animacje', size=[w, h], scale=1, display_scale=round(hpx / fh, 4), filter='linear', frames=len(ims), fps=t['fps'], loop=t['loop'], durations=du, hit_frame=t.get('hit'), gore='none', spriteframes=f'{d}/{art}.tres', animations=[name], anchor=[int(hw), int(ay - y0)], figure_h=fh)
    if 'px_s' in t: e['walk_px_s'] = t['px_s']
    ents.append(e | dict(status='placeholder', source=src, note=NOTE[t['name']])); print(name, w, h, w * len(ims), file=sys.stderr)
open(f'{root}/{d}/{art}.tres', 'w').write(f'[gd_resource type="SpriteFrames" load_steps={len(ext) + len(sub) + 1} format=3]\n\n' + '\n'.join(ext) + '\n\n' + '\n'.join(sub) + '\n[resource]\nanimations = [' + ', '.join(an) + ']\n')
for e in ents: print('    ' + json.dumps(e, ensure_ascii=False) + ',')
