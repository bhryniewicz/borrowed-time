"""Surowe numery z render.mjs → taśmy PNG (poziomy pas, 5 tokenów, alfa 0/255).
python3 pack.py <raw> [slash,flood,burst,rain]"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
LUT = np.zeros((6, 4), np.uint8)
for i, n in enumerate(["void", "gold-dark", "gold", "bone-shade", "bone"], 1):
    LUT[i] = [int(TOK[n][k:k + 2], 16) for k in (1, 3, 5)] + [255]
SS, HALF = 5, 13
PX = 2                                                    # komórka = 2 px gry


def cell(raw):
    """Render 5×5 próbek na komórkę → numer tonu; obrys `void` 1 komórka wokół każdej bryły (bliższa zasłania dalszą)."""
    a = np.asarray(raw.convert("RGBA")).astype(np.int32)
    h, w = a.shape[0] // SS, a.shape[1] // SS
    s = a.reshape(h, SS, w, SS, 4).swapaxes(1, 2).reshape(h, w, SS * SS, 4)
    on = s[..., 3] > 0
    ids = np.where(on, s[..., 1], 0)
    same = (ids[..., None] == ids[..., None, :]).sum(-1)
    top = np.take_along_axis(ids, same.argmax(-1)[..., None], -1)[..., 0]
    mine = ids == top[..., None]
    cnt = np.stack([((s[..., 0] == t) & mine).sum(-1) for t in range(6)], -1)
    ctr = s[..., HALF - 1, 0] * mine[..., HALF - 1]
    tone = np.where(ctr > 0, ctr, cnt.argmax(-1))        # środek komórki rozstrzyga, inaczej większość
    dep = np.where(mine, s[..., 2], 0).max(-1)
    solid = top > 0
    tone = np.where(solid, tone, 0)
    p = [np.pad(x, 1) for x in (top, dep)]
    line = np.zeros_like(solid)
    for dy in range(3):
        for dx in range(3):
            t, d = (x[dy:dy + h, dx:dx + w] for x in p)
            line |= (t > 0) & (t != top) & (~solid | (d > dep))
    tone[line] = 1
    return tone.astype(np.uint8)


def frames(raw, k):
    return [cell(Image.open(f)) for f in sorted(raw.glob(f"{k}_*.png"))]


def rgba(t, px):
    return Image.fromarray(LUT[t]).resize((t.shape[1] * px, t.shape[0] * px), Image.NEAREST)


def main():
    raw = Path(sys.argv[1])
    for k in (sys.argv[2] if len(sys.argv) > 2 else "slash,flood,burst,rain").split(","):
        fr = [rgba(t, PX) for t in frames(raw, k)]
        w, h = fr[0].size
        im = Image.new("RGBA", (w * len(fr), h))
        for i, f in enumerate(fr):
            im.paste(f, (i * w, 0))
        im.save(OUT / f"fx_coin_line_{k}.png", optimize=True)
        a = np.asarray(im).reshape(-1, 4)
        cols = {tuple(c) for c in np.unique(a[a[:, 3] > 0], axis=0)}
        assert cols <= {tuple(c) for c in LUT[1:]}, cols
        print(k, im.size, (w, h), len(fr), "barw:", len(cols))


if __name__ == "__main__":
    main()
