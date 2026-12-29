#!/usr/bin/env python3
"""Arkusz wszystkich klatek (z aurą) i film ×3 na ciemnym tle. python3 pokaz.py <katalog z gra.py> <wyjście> -> klatki.png, ruch.mp4"""
import json, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from podglad import ekran, C, Image, ImageDraw, ImageFont, A
G, O = A[1:3]; ID = 'boss_fig_angel_nimbus'; W_ = {w['id']: w for w in json.load(open(G + '/wpisy.json'))}; KOL = 6; TLO = (46, 43, 58); T = (230, 215, 205); F = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', s)
NAZ = {'idle': 'ZAWIS – ciężkie machnięcia, fala od barku do lotek', 'walk': 'LOT – pochylony, mocniejsze uderzenia skrzydeł', 'attack': 'ATAK – laska w górę, piorun w posadzkę', 'hit': 'TRAFIENIE – odrzut, łapie powietrze', 'die': 'ŚMIERĆ – skrzydła pękają, spada, światło i aura gasną'}
def tasma(i): w = W_[i]; im = Image.open(f'{G}/{i}.png').convert('RGBA'); a, b = w['size']; return [im.crop((k % KOL * a, k // KOL * b, k % KOL * a + a, k // KOL * b + b)) for k in range(w['frames'])], w
KW, KH, FX, FY = 928, 672, 448, 624
def pelna(n):   # klatki i aura na wspólnym kadrze (stopy 448, 624)
    f, w = tasma(f'{ID}_{n}'); g, v = tasma(f'{ID}_aura_{n}'); o = []
    for a, b in zip(f, g): x = Image.new('RGBA', (KW, KH)); x.paste(a, (FX - w['anchor'][0], FY - w['anchor'][1])); y = Image.new('RGBA', (KW, KH)); y.paste(b.resize((b.width * 2, b.height * 2), Image.BILINEAR), (FX - 2 * v['anchor'][0], FY - 2 * v['anchor'][1])); o.append((x, y))
    return o, w
def klatka(xy, k):
    f, g = xy; p = Image.new('RGB', (round(KW * k), round(KH * k)), TLO); g = g.resize(p.size, Image.BILINEAR); p.paste(g, (0, 0), g); e = ekran(f, k, 1, C['boss_gain'], C['boss_gamma'], 0); p.paste(e, (0, 0), e); return p
K = {n: pelna(n) for n in NAZ}; k = .5; w, h = round(KW * k), round(KH * k); rows = {n: -(-len(v[0]) // KOL) for n, v in K.items()}
P = Image.new('RGB', (w * KOL + 40, 20 + sum(60 + r * (h + 6) for r in rows.values())), TLO); d = ImageDraw.Draw(P); y = 20
for n, (v, m) in K.items():
    d.text((20, y), f"{NAZ[n]}  ·  {n}  ·  {len(v)} klatek, {m['fps']} kl./s" + (f"  ·  zdarzenie w klatce {m['hit_frame']}" if m['hit_frame'] else ''), font=F(30), fill=T); y += 50
    for i, q in enumerate(v): x, yy = 20 + i % KOL * w, y + i // KOL * (h + 6); P.paste(klatka(q, k), (x, yy)); d.text((x + 6, yy + 4), str(i), font=F(18), fill=(160, 155, 175))
    y += rows[n] * (h + 6) + 10
P.save(O + '/klatki.png'); print(P.size)
z = 3 * .72; vw, vh = round(KW * z) // 2 * 2, round(KH * z) // 2 * 2; FPS = 60; ff = subprocess.Popen(f'ffmpeg -y -loglevel error -f rawvideo -pix_fmt rgb24 -s {vw}x{vh} -r {FPS} -i - -c:v libx264 -crf 18 -pix_fmt yuv420p {O}/ruch.mp4'.split(), stdin=subprocess.PIPE)
def rama(q, n): f = Image.new('RGB', (vw, vh), TLO); f.paste(klatka(q, z), (0, 0)); ImageDraw.Draw(f).text((28, vh - 64), NAZ[n], font=F(36), fill=T, stroke_width=3, stroke_fill=(20, 18, 26)); return f.tobytes()
t = 0.; done = 0
for n, ile in (('idle', 3), ('walk', 4), ('attack', 3), ('hit', 3), ('die', 2)):
    v, m = K[n]; R = [rama(q, n) for q in v]; lot = [rama(q, n) for q in K['walk'][0][:12]] if n == 'hit' else []
    tempo = m['frames'] / 1.2 if n == 'attack' else m['fps']   # gra rozciąga cios do 1,2 s
    for _ in range(ile):
        for b, s in [(b, 1 / tempo) for b in R] + [(b, 1 / 18) for b in lot] + ([(R[-1], .6)] if n == 'die' else []):
            t += s; c = round(t * FPS) - done; done += c
            for _ in range(c): ff.stdin.write(b)
ff.stdin.close(); ff.wait(); print('film', round(t, 1), 's', vw, vh)
