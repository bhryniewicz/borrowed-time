"""Surowe numery z render.mjs → taśmy PNG (tokeny, alfa 0/255) + podgląd.
python3 pack.py <raw> <katalog podglądu> [idle,win,pile]"""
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
# taśma: komórka px, kolumny, klatka w grze, margines wycinka w płótnie, fps, hit, czasy
IDLE_T = [434, 9, 14, 7, 9, 11, 8, 10, 150, 6, 6, 6, 6, 6, 6, 6, 6]
SPEC = {"idle": (3, 17, (168, 168), 100, IDLE_T), "win": (3, 10, (138, 138), 30, [1] * 58 + [2]), "pile": (1, 8, (0, 0), 30, [1] * 45)}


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
    raw, prev = Path(sys.argv[1]), Path(sys.argv[2])
    for k in (sys.argv[3] if len(sys.argv) > 3 else "idle,win,pile").split(","):
        px, cols, margin, fps, dur = SPEC[k]
        fr = [rgba(t, px) for t in frames(raw, k)]
        w, h = fr[0].size
        assert len(fr) == len(dur)
        im = Image.new("RGBA", (w * cols, h * -(-len(fr) // cols)))
        for i, f in enumerate(fr):
            im.paste(f, (i % cols * w, i // cols * h))
        im.save(OUT / f"anim_coin_{k}.png", optimize=True)
        print(k, im.size, (w, h), len(fr))
        if k == "idle":
            a, b = np.asarray(fr[0]).astype(int), np.asarray(Image.open(ROOT / "assets/ui/reels/sym_coin.png").convert("RGBA")).astype(int)
            print("klatka 0 != sym_coin:", int((np.abs(a - b).max(-1) > 0).sum()) // px ** 2, "komórek")
        up = {"idle": 3, "win": 3, "pile": 4}[k]
        seq = []
        for f, d in zip(fr, dur):
            bg = Image.new("RGBA", f.size, tuple(LUT[1]))
            bg.alpha_composite(f)
            seq.append(bg.convert("RGB").resize((w * up, h * up), Image.NEAREST))
        ms = [max(20, min(1200, d * 1000 // fps)) for d in dur]
        if k == "pile":
            ms[38] += 900                                 # gra trzyma tę klatkę na podpis
        seq[0].save(prev / f"{k}.gif", save_all=True, append_images=seq[1:], duration=ms, loop=0)
        step = {"idle": 1, "win": 2, "pile": 3}[k]
        pick = fr[::step] + ([fr[-1]] if (len(fr) - 1) % step else [])
        c = {"idle": 6, "win": 8, "pile": 4}[k]
        z = {"idle": 2, "win": 1, "pile": 2}[k]
        g = Image.new("RGBA", (c * w * z, -(-len(pick) // c) * h * z), tuple(LUT[1]) if k != "pile" else (36, 35, 42, 255))
        for i, f in enumerate(pick):
            g.alpha_composite(f.resize((w * z, h * z), Image.NEAREST), (i % c * w * z, i // c * h * z))
        g.save(prev / f"{k}_arkusz.png")


if __name__ == "__main__":
    main()
