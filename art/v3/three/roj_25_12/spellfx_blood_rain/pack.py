"""Numery z render.mjs → taśmy PNG (tokeny, alfa 0/255) i podgląd na zrzucie gry 1:1.
python3 pack.py <raw> <katalog roboczy> [cast,fly,hit,mark,floor]"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
TONES = ["", "void", "gold-dark", "gold", "bone-shade", "bone", "ash-light", "steel-dark", "steel", "bone", "scab", "blood",
         "alarm", "void-deep"]
LUT = np.zeros((len(TONES), 4), np.uint8)
for i, n in enumerate(TONES[1:], 1):
    LUT[i] = [int(TOK[n][k:k + 2], 16) for k in (1, 3, 5)] + [255]
SS, MID, PX = 5, 12, 2
COLS = {"cast": 9, "fly": 10, "hit": 4, "mark": 11, "floor": 11}


def cell(f):
    """5×5 próbek na komórkę → ton; obrys `void` tylko wokół brył twardych (numer < 128)."""
    a = np.asarray(Image.open(f).convert("RGBA")).astype(np.int32)
    h, w = a.shape[0] // SS, a.shape[1] // SS
    s = a.reshape(h, SS, w, SS, 4).swapaxes(1, 2).reshape(h, w, SS * SS, 4)
    ids = np.where(s[..., 3] > 0, s[..., 1], 0)
    same = (ids[..., None] == ids[..., None, :]).sum(-1)
    top = np.take_along_axis(ids, same.argmax(-1)[..., None], -1)[..., 0]
    mine = ids == top[..., None]
    cnt = np.stack([((s[..., 0] == t) & mine).sum(-1) for t in range(len(TONES))], -1)
    ctr = s[..., MID, 0] * mine[..., MID]
    tone = np.where(top > 0, np.where(ctr > 0, ctr, cnt.argmax(-1)), 0)
    dep = np.where(mine, s[..., 2], 0).max(-1)
    hard = (top > 0) & (top < 128)
    p = [np.pad(x, 1) for x in (hard, top, dep)]
    line = np.zeros_like(hard)
    for dy, dx in ((0, 1), (1, 0), (1, 2), (2, 1)):
        b, t, d = (x[dy:dy + h, dx:dx + w] for x in p)
        # między bryłami twardymi linia tylko przy skoku głębokości, żeby płaty chmury zlewały się w jedną
        line |= b & (t != top) & (~hard | (d > dep + 6))
    tone[line] = 1
    return tone.astype(np.uint8)


def main():
    raw = Path(sys.argv[1])
    for k in sys.argv[3].split(","):
        fr = [Image.fromarray(LUT[cell(f)]) for f in sorted(raw.glob(f"{k}_*.png"))]
        w, h = fr[0].width * PX, fr[0].height * PX
        c = COLS[k]
        im = Image.new("RGBA", (w * c, h * -(-len(fr) // c)))
        for i, f in enumerate(fr):
            im.paste(f.resize((w, h), Image.NEAREST), (i % c * w, i // c * h))
        im.save(OUT / f"spellfx_blood_rain_{k}.png", optimize=True)
        a = [int((np.asarray(f)[..., 3] > 0).sum()) for f in fr]
        box = [f.getbbox() for f in fr]
        edge = [i for i, b in enumerate(box) if b and (b[0] == 0 or b[1] == 0 or b[2] == fr[0].width or b[3] == fr[0].height)]
        print(k, im.size, "klatka", (w, h), "x", len(fr), "komórki:", a, "dotyka brzegu:", edge)


if __name__ == "__main__":
    main()
