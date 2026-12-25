#!/usr/bin/env python3
"""python3 pack_all.py <raw> <katalog PNG> [--raw-only]  → trap_states_ecto_<id>_{damaged,broken}.png (240×240)."""
import importlib.util, sys
from pathlib import Path
import numpy as np
from PIL import Image
HERE = Path(__file__).resolve().parent; sys.path.insert(0, str(HERE))
import marks
IDS = ("resonance_cage", "mist_compressor", "soul_separator", "ecto_still")


def ids(raw, st, S):
    a = np.asarray(Image.open(raw / f"{st}_id.png").convert("RGB")).astype(int)
    return a.reshape(120, S, 120, S, 3).swapaxes(1, 2).reshape(120, 120, -1)


def untouched(raw, st, S):
    """Komórki, których bryła nie drgnęła, dalej niż 2 komórki od czegokolwiek ruszonego."""
    a, b = ids(raw, 0, S), ids(raw, st, S); moved = (a != b).any(-1); m = moved.copy()
    for dy in range(-2, 3):
        for dx in range(-2, 3): m |= np.roll(moved, (dy, dx), (0, 1))
    return ~m


if __name__ == "__main__":
    raw, out = Path(sys.argv[1]), Path(sys.argv[2])
    for t in IDS:
        sp = importlib.util.spec_from_file_location(t, HERE / t / "pack.py"); mod = importlib.util.module_from_spec(sp); sp.loader.exec_module(mod)
        base = np.asarray(Image.open(HERE.parents[4] / f"assets/sprites/v3/roj/trap_{t}.png").convert("RGBA"))
        if "--check" in sys.argv:
            z = np.kron(mod.draw(raw / t, 0)[0], np.ones((2, 2, 1), np.uint8)); print(t, "stan 0 vs sprite: różnych pikseli", int((z != base).any(-1).sum()))
        for st, name in ((1, "damaged"), (2, "broken")):
            im, part = mod.draw(raw / t, st)
            im = im.astype(float); b = base[::2, ::2].astype(float)
            # nieruszone = piksele zdrowej maszyny; wolno im tylko stracić odblask żaru/mgły albo dostać cień gruzu
            keep = untouched(raw / t, st, 6 if t == "resonance_cage" else 8) & (im[..., 3] == 255) & ~((im[..., 0] < b[..., 0]) | (im[..., 1] < b[..., 1]))
            keep &= (b[..., 0] <= b[..., 2] + 4) & (b[..., 1] <= b[..., 2] + 2)   # tylko czyste żelazo i kamień, nie odblask
            im[keep] = b[keep]
            if "--raw-only" not in sys.argv: getattr(marks, f"{t}_{name}")(im, part)
            im = np.rint(im).clip(0, 255).astype(np.uint8); im[im[..., 3] == 0] = 0
            im = np.kron(im, np.ones((2, 2, 1), np.uint8)); Image.fromarray(im, "RGBA").save(out / f"trap_states_ecto_{t}_{name}.png", optimize=True)
            print(t, name, "piksele bez zmian: %.0f%%" % (100 * (im == base).all(-1)[base[..., 3] > 0].mean()), Image.fromarray(im).getbbox())
