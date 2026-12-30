"""Kreska Maszyn na druk schematu: małe rysunki z karty schematu (ink_src/, 134 px, z art/v3/roj_traps_wire.py) → gładki tusz ×3.
python3 -B ink.py ; potem import Godota. Podmienia assets/sprites/v3/roj_gra/schem_ink_<id>.png i `size`/`filter`/`source` ich wpisów
w data/assets.json (używa ich tylko ReelBonusPrize)."""
import json
import re
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[4]
K, N, PAD = 3, 8, 2


def smooth(im):
    a = np.pad(np.asarray(im).astype(np.float32) / 255, ((PAD, PAD), (PAD, PAD), (0, 0)))
    a[..., :3] *= a[..., 3:]
    b = cv2.GaussianBlur(cv2.resize(a, (a.shape[1] * N, a.shape[0] * N), interpolation=cv2.INTER_NEAREST), (0, 0), N * 0.52)
    e = np.clip((b[..., 3] - 0.44) / 0.10 + 0.5, 0, 1)  # próg na rozmytym obrysie = zaokrąglona linia bez schodków
    o = np.dstack([b[..., :3] / np.maximum(b[..., 3], 1e-3)[..., None] * e[..., None], e])[PAD * N:-PAD * N, PAD * N:-PAD * N]
    o = cv2.resize(o, (im.width * K, im.height * K), interpolation=cv2.INTER_AREA)
    o[..., :3] /= np.maximum(o[..., 3:], 1e-3)
    return Image.fromarray((o * 255).round().clip(0, 255).astype(np.uint8))


def main():
    done = {}
    for p in sorted((HERE / "ink_src").glob("*.png")):
        im = smooth(Image.open(p).convert("RGBA"))
        im.save(ROOT / f"assets/sprites/v3/roj_gra/schem_ink_{p.stem}.png", optimize=True)
        done[f"schem_ink_{p.stem}"] = im.size
    path = ROOT / "data/assets.json"
    s = path.read_text()
    for k, size in done.items():
        at = re.search(r'    \{\n      "id": "%s".*?\n    \}' % k, s, re.S)
        e = json.loads(at.group())
        e.update({"size": list(size), "filter": "linear", "source": "art/v3/roj_traps_wire.py → art/v3/three/bonus_prizes/schematic/ink.py (gładko ×3)"})
        s = s[:at.start()] + "\n".join("    " + ln for ln in json.dumps(e, ensure_ascii=False, indent=2).split("\n")) + s[at.end():]
    json.loads(s)
    path.write_text(s)
    print(len(done), "rysunków")


if __name__ == "__main__":
    main()
