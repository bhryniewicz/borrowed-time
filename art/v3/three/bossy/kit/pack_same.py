#!/usr/bin/env python3
"""Klatki z toy.py -> ISTNIEJĄCE taśmy figury: te same pliki, kadr, liczba klatek, kotwica i wzrost z data/assets.json, więc
manifest, .tres i kod zostają bez zmian. Nadpisuje tylko PNG (taśmy + sprite spoczynkowy).
python3 pack_same.py <raw> <klatki> <id grafiki> [--gra]     bez --gra: wynik w <klatki>/podglad/ i tylko kontrola
Punkt stóp (0,0): z `view` taśmy w meta.json, a gdy render jest własny – pole `origin` taśmy [x, y] w px klatki."""
import json, os, sys
import numpy as np
from PIL import Image
from toy import ROOT, entries

raw, fr, art = [a for a in sys.argv[1:] if not a.startswith('--')]; live = '--gra' in sys.argv
E = entries(); M = json.load(open(f'{raw}/meta.json')); S = M.get('px', 64) / 2; bad = 0; idle = None
def dst(p):
    o = f'{ROOT}/{p}' if live else f'{fr}/podglad/{os.path.basename(p)}'; os.makedirs(os.path.dirname(o), exist_ok=True); return o
have = {t['name'] for t in M['tapes']}; need = {k[len(art) + 1:] for k in E if k.startswith(art + '_') and 'anchor' in E[k]}
if need != have: print('BŁĄD: taśmy w manifeście', sorted(need), 'a w meta.json', sorted(have)); bad += 1
for t in M['tapes']:
    if f'{art}_{t["name"]}' not in E: continue
    e = E[f'{art}_{t["name"]}']; (w, h), (ax, ay), n = e['size'], e['anchor'], e['frames']
    if n != t['frames']: print(f'BŁĄD: {t["name"]}: klatek {t["frames"]}, ma być {n}'); bad += 1; continue
    ox, oy = t.get('origin') or (round(-t['view'][0] * S), round(t['view'][3] * S)); o = Image.new('RGBA', (w * n, h)); cut = 0; near = 0
    for i in range(n):
        im = Image.open(f'{fr}/{t["name"]}_{i:02d}.png').convert('RGBA'); c = Image.new('RGBA', (w, h)); c.paste(im, (ax - ox, ay - oy))
        full = np.asarray(im)[..., 3] > 8; a = np.asarray(c)[..., 3] > 8; cut = max(cut, int(full.sum() - a.sum()))
        near = max(near, int(a[:4].sum() + a[-4:].sum() + a[:, :4].sum() + a[:, -4:].sum())); o.paste(c, (w * i, 0))
        if t['name'] == 'idle' and i == 0:
            idle = c; y = np.where(a.any(1))[0]; print(f'idle:0 wzrost nad stopami {ay - y[0]} px, figure_h {e["figure_h"]} (ma się różnić o < 3%); najniższy px {y[-1] - ay:+d}')
            if abs((ay - y[0]) / e['figure_h'] - 1) > .03: bad += 1; print('BŁĄD: zły wzrost')
    if cut: bad += 1
    print(f'{t["name"]}: {n} kl., kadr {w}×{h}, ucięte px {cut}' + (' BŁĄD' if cut else '') + (f', UWAGA: {near} px przy brzegu (kontur chce 4 px)' if near else ''))
    if bad and live: sys.exit('nie zapisuję: najpierw popraw błędy')
    o.save(dst(e['file']), optimize=True)
# sprite spoczynkowy: ten sam plik, rozmiar i wysokość obrysu alfa (figure_tape.gd liczy z niej skalę taśm)
e = E[art]; old = Image.open(f'{ROOT}/{e["file"]}').convert('RGBA'); b = old.getbbox(); im = idle.crop(idle.getbbox()); k = (b[3] - b[1]) / im.height
im = im.resize((min(old.width, max(1, round(im.width * k))), b[3] - b[1]), Image.LANCZOS); a = np.asarray(im).copy()
for y in (0, -1): a[y, a.shape[1] // 2, 3] = max(a[y, a.shape[1] // 2, 3], 2)
o = Image.new('RGBA', old.size); o.paste(Image.fromarray(a), ((old.width - im.width) // 2, b[1])); assert o.getbbox()[1::2] == b[1::2]
o.save(dst(e['file']), optimize=True); print('sprite', o.size, 'zapis do gry' if live else 'podgląd', '| błędów:', bad)
