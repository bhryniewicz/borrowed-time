#!/usr/bin/env python3
"""Arkusz wszystkich klatek i film na tle sali. python3 pokaz.py <wynik z tasmy.json i taśmami> <kadr sali.png 1920×1080> -> klatki.png, ruch.mp4"""
import json, subprocess, sys
import numpy as np
from podglad import ekran, C, Image, ImageDraw, ImageFont
from podglad import A
O, SALA = A[1:3]
M = json.load(open(f'{O}/tasmy.json')); F = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', s); T = (230, 215, 205)
NAZ = {'idle': 'SPOCZYNEK – ciężki oddech, bęben sam się kręci', 'walk': 'RUCH – kolebie się z krawędzi na krawędź i siada z hukiem', 'attack': 'ATAK – dźwignia, bębny, 777 i uderzenie o posadzkę', 'hit': 'TRAFIENIE – szarpnięcie, bębny wybite z zapadek', 'die': 'ŚMIERĆ – rozbieg, wybuch, bębny się rozsypują, skrzynia siada'}
kl = {n: [Image.open(f'{O}/boss_fig_triple_seven_{n}.png').crop((i * 576, 0, i * 576 + 576, 400)) for i in range(m['frames'])] for n, m in M.items()}
k = .816; W, H, KOL = int(576 * k), int(400 * k), 8; rows = {n: -(-len(v) // KOL) for n, v in kl.items()}   # klatka w wielkości z ekranu gry
P = Image.new('RGB', (W * KOL + 40, 20 + sum(70 + r * (H + 8) for r in rows.values())), (58, 56, 72)); d = ImageDraw.Draw(P); y = 20
for n, v in kl.items():
    m = M[n]; d.text((20, y), f"{NAZ[n]}  ·  {n}  ·  {len(v)} klatek, {m['fps']} kl./s" + (f"  ·  cios w klatce {m['hit_frame']}" if n == 'attack' else ''), font=F(34), fill=T); y += 60
    for i, im in enumerate(v): e = ekran(im, k, 1, C['boss_gain'], C['boss_gamma'], 0); x = 20 + i % KOL * W; yy = y + i // KOL * (H + 8); P.paste(e, (x, yy), e); d.text((x + 6, yy + 4), str(i), font=F(18), fill=(160, 155, 175))
    y += rows[n] * (H + 8) + 10
P.save(f'{O}/klatki.png'); print(P.size)
# film ×3: tło = wycinek sali powiększony tak samo jak postać (px ekranu gry × 3/k)
z = 3; vw, vh = 576 * z, 400 * z; cw, ch = round(vw / (z / k)), round(vh / (z / k)); bg = Image.open(SALA).convert('RGB').crop((330, 200, 330 + cw, 200 + ch)).resize((vw, vh), Image.LANCZOS)
FPS = 60; ff = subprocess.Popen(f'ffmpeg -y -loglevel error -f rawvideo -pix_fmt rgb24 -s {vw}x{vh} -r {FPS} -i - -c:v libx264 -crf 17 -pix_fmt yuv420p {O}/ruch.mp4'.split(), stdin=subprocess.PIPE)
def rama(im, txt): f = bg.copy(); e = ekran(im, z, 1, C['boss_gain'], C['boss_gamma'], 0); f.paste(e, (0, 0), e); ImageDraw.Draw(f).text((24, vh - 60), txt, font=F(34), fill=T, stroke_width=3, stroke_fill=(20, 18, 26)); return f.tobytes()
R = {n: [rama(im, NAZ[n]) for im in v] for n, v in kl.items()}; t = 0.; done = 0
def gra(b, s):
    global t, done
    t += s; m = round(t * FPS) - done; done += m
    for _ in range(m): ff.stdin.write(b)
for n, ile in (('idle', 3), ('walk', 3), ('attack', 3), ('hit', 3), ('die', 2)):
    for _ in range(ile):
        for i, b in enumerate(R[n]): gra(b, (2 if n == 'die' and i in (18, 19, 20) else 1) / M[n]['fps'])
        if n == 'hit':
            for b in R['walk'][:6]: gra(b, 1 / M['walk']['fps'])
        if n == 'die': gra(R[n][-1], .5)
ff.stdin.close(); ff.wait(); print('film', t, 's')
