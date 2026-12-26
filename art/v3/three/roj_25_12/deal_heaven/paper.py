#!/usr/bin/env python3
"""Druk umowy NIMB 420x560 bez tekstu. python3 paper.py <katalog wyniku>
Papier i oderwane brzegi = druki gry (gen_char_forms.sheet); pasek i kreski VOLT_DARK, w nagłówku znak klucza z chmurką."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, str(Path(__file__).resolve().parents[3]))
import gen_char_forms as cf
W, H = 420, 560; VD, V = (39, 82, 144), (85, 159, 232); S = 4

def sign(h, col):
    """Znak NIMB jako odcisk tuszu (ten sam kształt co emblem() w shapes.js)."""
    k = h * S / 2.2; im = Image.new('L', (int(1.9 * k), h * S), 0); d = ImageDraw.Draw(im); cx, cy = .95 * k, 1.1 * k
    P = lambda x, y: (cx + x * k, cy - y * k)
    def el(x, y, r, f=255): a, b = P(x, y); d.ellipse((a - r * k, b - r * k, a + r * k, b + r * k), fill=f)
    def bx(x, y, w, t, f=255): a, b = P(x, y); d.rectangle((a - w * k, b - t * k, a + w * k, b + t * k), fill=f)
    for q in ((-.50, .38, .27), (-.24, .62, .32), (.16, .72, .36), (.50, .46, .29), (0, .40, .34)): el(*q)
    bx(0, .25, .55, .13); bx(0, -.40, .085, .62); bx(0, .02, .19, .06); bx(.22, -.90, .19, .08); bx(.18, -.64, .15, .07); el(0, .52, .12, 0); bx(0, .36, .05, .12, 0)
    im = im.resize((im.width // S, h), Image.LANCZOS); o = Image.new('RGBA', im.size, col + (0,)); o.putalpha(im); return o

def draw(d):
    c = lambda a, col=VD: col + (a,)
    d.rectangle([28, 92, 392, 93], fill=c(215)); d.rectangle([28, 97, 392, 97], fill=c(110))          # pod nagłówkiem
    for y in (238, 354): d.rectangle([28, y, 392, y + 1], fill=c(190))                                   # DOSTAJESZ / PŁACISZ / ryzyko
    d.rectangle([28, 430, 392, 431], fill=c(215))
    x0, y0, x1, y1 = 262, 440, 390, 522                                                                   # pole pieczęci
    for x in range(x0, x1, 12): d.rectangle([x, y0, min(x + 7, x1), y0 + 1], fill=c(170)); d.rectangle([x, y1, min(x + 7, x1), y1 + 1], fill=c(170))
    for y in range(y0, y1, 12): d.rectangle([x0, y, x0 + 1, min(y + 7, y1)], fill=c(170)); d.rectangle([x1, y, x1 + 1, min(y + 7, y1)], fill=c(170))
    d.rectangle([28, 510, 236, 511], fill=c(140))                                                        # linia podpisu

img = cf.sheet(W, H, 4127, draw, margin=14, band=(20, 32))
a = np.asarray(img).astype(np.float32); rgb = a[..., :3]
red = np.clip((rgb[..., 0] - rgb[..., 1] - 26) / 60, 0, 1)[..., None]                                    # bordowy pasek i margines -> granat firmy
g = rgb.mean(-1, keepdims=True); blue = np.array(VD, np.float32) * (.62 + g / 330); rgb = rgb * (1 - red) + blue * red
rgb = rgb * (1 - np.array([.030, .012, -.006], np.float32))                                              # papier odrobinę chłodniejszy
img = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), a[..., 3]]).astype(np.uint8), 'RGBA')
rng = np.random.default_rng(5)
def stampit(sg, at, al):
    A = np.asarray(sg).copy(); A[..., 3] = (A[..., 3] * al * np.clip(.72 + .5 * rng.random(A.shape[:2]), 0, 1)).astype(np.uint8); img.alpha_composite(Image.fromarray(A), at)
s = sign(46, VD); stampit(s, (36, 40), .92)
wm = sign(250, VD); stampit(wm, (W // 2 - wm.width // 2, 150), .075)                                      # znak wodny
img.save(Path(sys.argv[1]) / 'deal_heaven_paper.png', optimize=True); print('deal_heaven_paper.png', img.size)
