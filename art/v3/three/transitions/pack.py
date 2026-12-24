#!/usr/bin/env python3
"""Klatki z render.mjs (biurowe po paint.py) → taśmy gry (assets/sprites/v3/transitions/).

python3 pack.py gate|stamp|portcullis <katalog klatek>
gate:   transition_gate.webp (RGBA premultiplied, siatka 4 × n, 960×540) + transition_gate_shut.webp (1920×1080)
reszta: transition_<r>.webp (scena bez ekranu), transition_<r>_shade.webp (ile widać ekranu × cień),
        transition_<r>_still.webp (ostre klatki 1920×1080: uderzenie i zakrycie – parami scena | cień, jedna pod drugą),
        transition_<r>_path.png (wiersz = ćwierć klatki: 9 floatów macierzy piksel → ekran, światło k, warp; float32 LE
        zapisane bajtami w RGBA8 – dane, nie obraz)
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

W, H = 960, 540
OUT = Path(__file__).resolve().parents[4] / "assets/sprites/v3/transitions"


def sheet(files, mode, cols, alpha=None):
    im = Image.new(mode, (cols * W, -(-len(files) // cols) * H))
    for i, f in enumerate(files):
        fr = Image.open(f).convert("RGB")
        if alpha:
            fr.putalpha(Image.open(alpha[i]).convert("L"))
        im.paste(fr, (i % cols * W, i // cols * H))
    return im


def main():
    kind, src = sys.argv[1], Path(sys.argv[2])
    rgb = sorted(src.glob("rgb_*.png"))
    if kind == "gate":
        mask = sorted(src.glob("mask_*.png"))
        sheet(rgb[:-1], "RGBA", 4, mask[:-1]).save(OUT / "transition_gate.webp", quality=88, method=6, exact=True)
        Image.open(rgb[-1]).convert("RGB").save(OUT / "transition_gate_shut.webp", quality=92, method=6)
    else:
        shade, name = sorted(src.glob("shade_*.png")), f"transition_{kind}"
        d = json.loads((src / "data.json").read_text())
        n = (len(d["homs"]) - 1) // d["sub"]
        cols = 4 if kind == "portcullis" else 6      # 44 klatki = pełna siatka 4 × 11
        sheet(rgb[:n], "RGB", cols).save(OUT / f"{name}.webp", quality=84, method=6)
        sheet(shade[:n], "RGB", cols).save(OUT / f"{name}_shade.webp", quality=80, method=6)
        st = Image.new("RGB", (3840, 1080 * (len(rgb) - n)))
        for i in range(n, len(rgb)):
            st.paste(Image.open(rgb[i]).convert("RGB"), (0, (i - n) * 1080))
            st.paste(Image.open(shade[i]).convert("RGB"), (1920, (i - n) * 1080))
        st.save(OUT / f"{name}_still.webp", quality=88, method=6)
        a = np.zeros((len(d["homs"]), 12), "<f4")
        a[:, :11] = d["homs"]
        Image.fromarray(np.frombuffer(a.tobytes(), np.uint8).reshape(-1, 12, 4), "RGBA").save(OUT / f"{name}_path.png")
        print("klatki:", n, "wiersze:", len(a))
    for f in sorted(OUT.glob(f"transition_{kind}*")):
        if f.suffix != ".import":
            print(f.name, Image.open(f).size, f"{f.stat().st_size / 1024:.0f} KB")


main()
