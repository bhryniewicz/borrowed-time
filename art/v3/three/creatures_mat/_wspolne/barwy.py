#!/usr/bin/env python3
"""Przydział barw sześciu stworów (barwy.json) → plansza na posadzce, w dymie i tabela odległości (Lab ΔE). Uruchom: barwy.py <plik.png>"""
import itertools
import json
import os
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

B = json.load(open(os.path.dirname(os.path.abspath(__file__)) + '/barwy.json'))
rgb = lambda c: [int(c[i:i + 2], 16) for i in (1, 3, 5)]
lab = lambda c: cv2.cvtColor(np.float32([[rgb(c)]]) / 255, cv2.COLOR_RGB2LAB)[0, 0]
R, TLO = list(B['rodzaje']), {'posadzka': '#2d2b3a', 'posadzka jasna': '#3d3a50', 'dym fiolet': '#4b3f63', 'dym popiół': '#54505f'}
F = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 14)
P = Image.new('RGB', (150 * len(R), 130 * len(TLO)))
d = ImageDraw.Draw(P)
for y, (n, t) in enumerate(TLO.items()):
    d.rectangle((0, y * 130, P.width, y * 130 + 130), fill=t)
    for x, k in enumerate(R):
        c = B['rodzaje'][k]
        for i, j in enumerate(c['cialo']):
            d.rectangle((x * 150 + 20 + i * 24, y * 130 + 30, x * 150 + 43 + i * 24, y * 130 + 95), fill=j)
        d.rectangle((x * 150 + 96, y * 130 + 30, x * 150 + 120, y * 130 + 95), fill=c['akcent'])
        d.rectangle((x * 150 + 18, y * 130 + 28, x * 150 + 122, y * 130 + 97), outline='#0d0b12', width=3)
        d.text((x * 150 + 20, y * 130 + 6), k if not y else n if not x else '', font=F, fill='#f0e0d8')
P.save(sys.argv[1])
S = lambda k: lab(B['rodzaje'][k]['cialo'][1])
print('środkowy ton ciała – ΔE między rodzajami:')
for a, b in itertools.combinations(R, 2):
    print(f'  {a:9s} {b:9s} {np.linalg.norm(S(a) - S(b)):5.1f}')
for n, t in TLO.items():
    print(n, {k: round(float(np.linalg.norm(S(k) - lab(t))), 1) for k in R})
