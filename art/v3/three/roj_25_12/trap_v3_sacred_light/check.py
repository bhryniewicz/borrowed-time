#!/usr/bin/env python3
"""python3 check.py – złoto, sylwetka względem pierwszej wersji, niebieski > zielony."""
from pathlib import Path
import numpy as np
from PIL import Image
P = Path(__file__).resolve().parents[5] / "assets/sprites/v3/roj"
load = lambda n: np.asarray(Image.open(P / f"{n}.png").convert("RGBA")).astype(int)
for new, old in (("", "trap_sacred_light"), ("_idle", "anim_trap_sacred_light_idle"), ("_work", "anim_trap_sacred_light_work")):
    a, b = load("trap_v3_sacred_light" + new), load(old)
    r, g, bl, on = a[..., 0], a[..., 1], a[..., 2], a[..., 3] > 0
    exact = sum(int(((a[..., :3] == c).all(2) & on).sum()) for c in ((199, 159, 82), (127, 95, 48)))
    warm = int((on & (r > bl + 25) & (g > bl + 12)).sum())          # także tony pośrednie złota
    diff = a[..., 3] != b[..., 3]
    print(f"{new or 'statyczna':10} {a.shape[1]}x{a.shape[0]} złoto {exact} (odcienie {warm}) | różnice alfy {int(diff.sum())}"
          f" | niebieskie {int((on & (bl > r + 25) & (bl > g + 12)).sum())} zielone {int((on & (g > r + 12) & (g > bl + 12)).sum())}")
