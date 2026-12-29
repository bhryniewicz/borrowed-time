#!/usr/bin/env python3
"""Arkusz wszystkich klatek i film na tle sali. python3 pokaz.py <wynik z tasmy.json i taśmami> <kadr sali.png 1920×1080> -> klatki.png, ruch.mp4"""
import json, subprocess, sys
import numpy as np
from podglad import ekran, C, Image, ImageDraw, ImageFont
from podglad import A
O, SALA = A[1:3]
M = json.load(open(f'{O}/tasmy.json')); F = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', s); T = (230, 215, 205)
NAZ = {'idle': 'SPOCZYNEK – ciężki oddech, wywar kapie i bulgocze, wąż pompuje', 'walk': 'PEŁZNIĘCIE – całe ciało wyciąga się, dłonie chwytają posadzkę, ciało garbi się i dociąga tył', 'attack': 'ATAK – nabiera wężem, odchyla się i chlusta wywarem z dzioba', 'hit': 'TRAFIENIE – odrzut, płyn staje dęba, wywar pryska z kołnierza', 'die': 'ŚMIERĆ – wywar kipi, kolba pęka, pusty płaszcz opada w kałużę'}
def klatka(n, i): w, h, ax, ay = M[n]['box']; f = Image.new('RGBA', (544, 460)); f.paste(Image.open(f'{O}/boss_fig_distiller_{n}.png').crop((i * w, 0, i * w + w, h)), (272 - ax, 424 - ay)); return f
kl = {n: [klatka(n, i) for i in range(m['frames'])] for n, m in M.items()}
k = .7552; W, H, KOL = int(544 * k), int(460 * k), 8; rows = {n: -(-len(v) // KOL) for n, v in kl.items()}   # klatka w wielkości z ekranu gry
P = Image.new('RGB', (W * KOL + 40, 20 + sum(70 + r * (H + 8) for r in rows.values())), (58, 56, 72)); d = ImageDraw.Draw(P); y = 20
for n, v in kl.items():
    m = M[n]; d.text((20, y), f"{NAZ[n]}  ·  {n}  ·  {len(v)} klatek, {m['fps']} kl./s" + (f"  ·  cios w klatce {m['hit_frame']}" if n == 'attack' else ''), font=F(34), fill=T); y += 60
    for i, im in enumerate(v): e = ekran(im, k, 1, C['boss_gain'], C['boss_gamma'], 0); x = 20 + i % KOL * W; yy = y + i // KOL * (H + 8); P.paste(e, (x, yy), e); d.text((x + 6, yy + 4), str(i), font=F(18), fill=(160, 155, 175))
    y += rows[n] * (H + 8) + 10
P.save(f'{O}/klatki.png'); print(P.size)
if len(A) > 3: raise SystemExit                                       # trzeci argument = sam arkusz
# film ×3: tło = wycinek sali powiększony tak samo jak postać (px ekranu gry × 3/k)
z = 3; vw, vh = 544 * z, 460 * z; cw, ch = round(vw / (z / k)), round(vh / (z / k)); bg = Image.open(SALA).convert('RGB').crop((330, 180, 330 + cw, 180 + ch)).resize((vw, vh), Image.LANCZOS)
FPS = 60; ff = subprocess.Popen(f'ffmpeg -y -loglevel error -f rawvideo -pix_fmt rgb24 -s {vw}x{vh} -r {FPS} -i - -c:v libx264 -crf 18 -pix_fmt yuv420p {O}/ruch.mp4'.split(), stdin=subprocess.PIPE)
def rama(im, txt): f = bg.copy(); e = ekran(im, z, 1, C['boss_gain'], C['boss_gamma'], 0); f.paste(e, (0, 0), e); ImageDraw.Draw(f).text((24, vh - 60), txt, font=F(34), fill=T, stroke_width=3, stroke_fill=(20, 18, 26)); return f.tobytes()
R = {n: [rama(im, NAZ[n]) for im in v] for n, v in kl.items()}; t = 0.; done = 0
def gra(b, s):
    global t, done
    t += s; m = round(t * FPS) - done; done += m
    for _ in range(m): ff.stdin.write(b)
for n, ile in (('idle', 3), ('walk', 3), ('attack', 3), ('hit', 3), ('die', 2)):
    for _ in range(ile):
        for b in R[n]: gra(b, 1 / M[n]['fps'])
        if n == 'hit':
            for b in R['walk'][:6]: gra(b, 1 / M['walk']['fps'])
        if n == 'die': gra(R[n][-1], .5)
ff.stdin.close(); ff.wait(); print('film', t, 's')
