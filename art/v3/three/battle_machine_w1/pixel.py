"""Render → siatka 2 px i tokeny palety, z obrysem void na skokach głębi. python3 pixel.py <warstwa> [--alpha]"""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image
W = Path(__file__).resolve().parent.parent if (Path(__file__).resolve().parent.parent/'raw').exists() else Path(sys.argv[-1])
TOK = {t['name']: t['value'] for t in json.load(open('/home/user/borrowed-time/assets/palette/tokens.json'))['color']['tokens'] if t['value'].startswith('#')}
rgb = lambda n: np.array([int(TOK[n][i:i+2], 16) for i in (1, 3, 5)], float)
GREY = ['ink', 'void-deep', 'iron-shadow', 'void', 'pause-stripe', 'void-2', 'wall-seam', 'panel', 'ash-light', 'flesh-dark', 'flesh']
# progi jasności (0–255) dobrane do histogramu dzisiejszego panelu
GT = [4, 9, 15, 23, 31, 41, 53, 74, 108, 138]
RED = ['void-deep', 'scab-deep', 'scab-dark', 'scab', 'blood', 'alarm']
RT = [16, 38, 74, 128, 196]
B4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16 - .5
S = 2

def pix(name, use_depth=False):
    im = np.asarray(Image.open(W / f'raw/{name}.png').convert('RGBA')).astype(float)
    a = im[..., 3:] / 255; h, w = im.shape[:2]
    pm = (im[..., :3] * a).reshape(h // S, S, w // S, S, 3).mean((1, 3)); al = a.reshape(h // S, S, w // S, S).mean((1, 3))
    c = pm / np.maximum(al, .02)[..., None]
    lum = c @ np.array([.3, .59, .11])
    t = np.tile(B4, (h // S // 4 + 1, w // S // 4 + 1))[:h // S, :w // S]
    # lekkie wyostrzenie krawędzi przed kwantyzacją
    p = np.pad(lum, 1, 'edge'); bl = (p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]) / 4
    l2 = np.clip(lum + (lum - bl) * .6, 0, 255)
    gi = np.digitize(l2 * (1 + t * .09), GT); out = np.array([rgb(n) for n in GREY])[gi]
    red = c[..., 0] - np.maximum(c[..., 1], c[..., 2]); isr = red > np.maximum(16, lum * .62)
    ri = np.digitize(c[..., 0] * (1 + t * .22), RT); out[isr] = np.array([rgb(n) for n in RED])[ri][isr]
    if use_depth:
        d = np.asarray(Image.open(W / 'raw/depth.png').convert('L')).astype(float).reshape(h // S, S, w // S, S).max((1, 3))
        q = np.pad(d, 1, 'edge'); hi = np.max([q[:-2, 1:-1], q[2:, 1:-1], q[1:-1, :-2], q[1:-1, 2:]], 0)
        far = d < 78; f3 = np.array([rgb(n) for n in GREY]); out[far & ~isr] = f3[np.clip(gi, 2, 6)][far & ~isr]
        ed = ((hi - d) > 11) & (hi > 85)
        out[ed] = np.where(isr[ed][:, None], rgb('void-deep'), rgb('void-deep'))
    o = np.dstack([out, (al > .5) * 255]).astype(np.uint8)
    return Image.fromarray(o).resize((w, h), 0)

if __name__ == '__main__':
    for n in sys.argv[1:]: pix(n, n == 'all').save(W / f'raw/px_{n}.png')
