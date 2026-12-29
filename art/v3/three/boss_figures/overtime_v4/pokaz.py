#!/usr/bin/env python3
"""Pokaz: python3 pokaz.py <wynik z kl/> <kadr sali 1920×1080> <katalog> [<stara taśma idle.png>] -> klatki.png, ruch.mp4, figury.png (części planszy)."""
import subprocess, sys
import cv2, numpy as np
from PIL import Image, ImageDraw, ImageFont
import shader_py as sp
O, SALA, OUT = sys.argv[1:4]; K = .8143; F = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', s); T = (230, 215, 205)
M = {'idle': (24, 10, 'SPOCZYNEK – dym unosi się i wiruje'), 'walk': (24, 12, 'LOT – ogon dymu ciągnie się z tyłu'), 'attack': (16, 14, 'ATAK – dym zbiera się i wyrzuca pasmo (cios w klatce 9)'), 'hit': (8, 24, 'TRAFIENIE – dym rozerwany na boki i zbiera się z powrotem'), 'die': (24, 14, 'ŚMIERĆ – dym się rozwiewa, atrybuty spadają')}
kl = {n: [np.asarray(Image.open(f'{O}/kl/{n}_{i:02d}.png')) for i in range(m[0])] for n, m in M.items()}; sala = np.asarray(Image.open(SALA).convert('RGB')); w, h = int(544 * K), int(366 * K)
# arkusz na kratce
KOL = 8; H = 20 + sum(56 + -(-m[0] // KOL) * (h + 6) for m in M.values()); P = np.full((H, w * KOL + 20, 3), (58, 56, 72), np.uint8); yy, xx = np.mgrid[0:h, 0:w]; krata = np.where(((yy // 12 + xx // 12) % 2)[..., None], 78, 52).astype(np.uint8).repeat(3, 2); y = 20; nap = []
for n, m in M.items():
    nap.append((y, f'{m[2]}  ·  {n}, {m[0]} klatek, {m[1]} kl./s')); y += 50
    for i, f in enumerate(kl[n]): o = sp.ekran(f, K, 1); P[y + i // KOL * (h + 6):, 10 + i % KOL * w:][:h, :w] = sp.na(krata.copy(), o[:h, :w])
    y += -(-m[0] // KOL) * (h + 6) + 6
P = Image.fromarray(P); d = ImageDraw.Draw(P); [d.text((14, a), b, font=F(30), fill=T) for a, b in nap]; P.save(f'{OUT}/klatki.png')
# film ×3 w 30 kl./s z przenikaniem klatek jak w shaderze
z = 3; vw, vh = w * z // 2 * 2, h * z // 2 * 2; bg = cv2.resize(sala[560:560 + h, 330:330 + w], None, fx=z, fy=z, interpolation=cv2.INTER_NEAREST)[:vh, :vw]
p = subprocess.Popen(f'ffmpeg -y -loglevel error -f rawvideo -pix_fmt rgb24 -s {vw}x{vh} -r 30 -i - -c:v libx264 -crf 19 -pix_fmt yuv420p {OUT}/ruch.mp4'.split(), stdin=subprocess.PIPE)


def mix(a, b, u):
    lit = (a[..., 3] > 250) | (b[..., 3] > 250); al = a[..., 3:] * (1 - u) + b[..., 3:] * u; c = (a[..., :3] * (a[..., 3:] * (1 - u)) + b[..., :3] * (b[..., 3:] * u)) / np.maximum(al, 1); o = np.dstack([c, al]); o[lit] = a[lit]; return np.uint8(o)


for n, ile in (('idle', 3), ('walk', 3), ('attack', 2), ('hit', 3), ('die', 2)):
    k, fps, txt = kl[n], M[n][1], M[n][2]
    for r in range(ile):
        for j in range(round(len(k) / fps * 30)):
            t = j / 30 * fps; i = int(t); b = k[(i + 1) % len(k)] if n in ('idle', 'walk') or i + 1 < len(k) else k[i]; f = Image.fromarray(sp.na(bg.copy(), sp.ekran(mix(k[i], b, t - i), K, z)[:vh, :vw])); ImageDraw.Draw(f).text((20, vh - 54), txt, font=F(30), fill=T, stroke_width=3, stroke_fill=(20, 18, 26)); p.stdin.write(f.tobytes())
        if n in ('hit', 'die'): [p.stdin.write(f.tobytes()) for _ in range(12)]
p.stdin.close(); p.wait()
