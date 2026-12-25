"""Jasność z three.js -> arkusze pikselowe (komórka 2 px, barwy z tokenów). python3 pack.py <surowe> [katalog wyniku]"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
CELL, SS = 2, 6  # px gry na komórkę, px renderu na komórkę
# (próg jasności, token, alfa) – rdzeń kryjący, poświata schodzi w trzech płaskich stopniach
LEVELS = [(0.10, "flesh-dark", 0.16), (0.24, "flesh-dark", 0.34), (0.48, "flesh", 0.58), (0.85, "bone-shade", 0.88), (1.55, "bone", 1.0)]


def frame(path):
    a = (np.asarray(Image.open(path).convert("RGB"))[..., 0] / 255.0) ** 2 * 4
    h, w = a.shape
    v = a.reshape(h // SS, SS, w // SS, SS).mean((1, 3))
    out = np.zeros((*v.shape, 4), np.uint8)
    for lim, tok, alpha in LEVELS:
        out[v >= lim] = [*(int(TOK[tok][i:i + 2], 16) for i in (1, 3, 5)), round(alpha * 255)]
    return out.repeat(CELL, 0).repeat(CELL, 1)


raw = Path(sys.argv[1])
dst = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / "assets/sprites/v3/roj"
for kind, name in (("beam", "fx_light_beam"), ("hit", "fx_light_beam_hit")):
    im = Image.fromarray(np.concatenate([frame(raw / f"{kind}_{i}.png") for i in range(6)], 1))
    im.save(dst / f"{name}.png", optimize=True)
    print(name, im.size)
