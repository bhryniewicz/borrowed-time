#!/usr/bin/env python3
"""Arkusz wszystkich klatek na kratce i film ×3 na tle sali (dym płynie między klatkami jak w grze). python3 pokaz.py <wynik z tasmy.json i kl/> <kadr sali.png 1920×1080> -> klatki.png, ruch.mp4"""
import json, subprocess, sys
import numpy as np
from podglad import EKR, Image, ImageDraw, ekran, tlo
from PIL import ImageFont
O, SALA = sys.argv[1:3]; M = json.load(open(f'{O}/tasmy.json')); F = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', s); T = (230, 215, 205)
NAZ = {'idle': 'SPOCZYNEK – dym wiruje, gęstnieje i rzednie', 'walk': 'LOT – przód zwarty, dym ciągnie się ogonem', 'attack': 'ATAK – dym się zbiera i wyrzuca szpon', 'hit': 'TRAFIENIE – cios rozrywa dym, postać zbiera się z powrotem', 'die': 'ŚMIERĆ – dym się rozwiewa, metal spada na posadzkę'}
kl = {n: [Image.open(f'{O}/kl/{n}_{i:02d}.png') for i in range(m['frames'])] for n, m in M.items()}
k = EKR; W, H, KOL = int(616 * k), int(449 * k), 8; rows = {n: -(-len(v) // KOL) for n, v in kl.items()}
P = Image.new('RGB', (W * KOL + 40, 20 + sum(70 + r * (H + 8) for r in rows.values())), (40, 38, 50)); d = ImageDraw.Draw(P); y = 20; kr = tlo('kratka', W, H, k)
for n, v in kl.items():
    m = M[n]; d.text((20, y), f"{NAZ[n]}  ·  {n}  ·  {len(v)} klatek, {m['fps']} kl./s" + (f"  ·  cios w klatce {m['hit_frame']}" if n == 'attack' else ''), font=F(34), fill=T); y += 60
    for i, im in enumerate(v): e = ekran(im, k); x = 20 + i % KOL * W; yy = y + i // KOL * (H + 8); P.paste(kr, (x, yy)); P.paste(e, (x, yy), e); d.text((x + 6, yy + 4), str(i), font=F(18), fill=T)
    y += rows[n] * (H + 8) + 10
P.save(f'{O}/klatki.png'); del P
z = 3 * EKR; vw, vh = int(616 * z) // 2 * 2, int(449 * z) // 2 * 2; bg = tlo(SALA, vw, vh, z); FPS = 30
ff = subprocess.Popen(f'ffmpeg -y -loglevel error -f rawvideo -pix_fmt rgb24 -s {vw}x{vh} -r {FPS} -i - -c:v libx264 -crf 17 -pix_fmt yuv420p {O}/ruch.mp4'.split(), stdin=subprocess.PIPE)
for n, ile in (('idle', 3), ('walk', 3), ('attack', 3), ('hit', 3), ('die', 2)):
    m = M[n]; c = m['frames']; seg = [(n, t / FPS * m['fps']) for t in range(round(c * (ile if n in ('idle', 'walk') else 1) / m['fps'] * FPS))]
    if n not in ('idle', 'walk'): seg = (seg + ([('walk', t / FPS * 12) for t in range(12)] if n != 'die' else [(n, c - 1)] * 20)) * ile
    for a, t in seg:
        v = kl[a]; i = int(t) % len(v); j = (i + 1) % len(v) if a in ('idle', 'walk') else min(i + 1, len(v) - 1); f = bg.copy(); e = ekran(v[i], z, v[j], t % 1); f.paste(e, (0, 0), e); ImageDraw.Draw(f).text((24, vh - 60), NAZ[n], font=F(30), fill=T, stroke_width=3, stroke_fill=(20, 18, 26)); ff.stdin.write(f.crop((0, 0, vw, vh)).tobytes())
ff.stdin.close(); ff.wait()
