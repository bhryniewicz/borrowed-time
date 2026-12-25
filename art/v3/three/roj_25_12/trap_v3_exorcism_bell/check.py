#!/usr/bin/env python3
"""python3 check.py – złoto (dokładne tokeny i żółte tony), sylwetka i paleta wobec pierwszej wersji."""
import json
from pathlib import Path
import numpy as np
from PIL import Image
R = Path(__file__).resolve().parents[5]; A = R / "assets/sprites/v3/roj"
T = {t["name"]: t["value"] for t in json.loads((R / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
rd = lambda n: np.asarray(Image.open(A / n).convert("RGBA")).astype(int)
for new, old in (("trap_v3_exorcism_bell", "trap_exorcism_bell"), ("trap_v3_exorcism_bell_idle", "anim_trap_exorcism_bell_idle"), ("trap_v3_exorcism_bell_work", "anim_trap_exorcism_bell_work")):
    a, b = rd(new + ".png"), rd(old + ".png")
    yel = lambda p: int(((p[..., 3] > 0) & (p[..., 1] - p[..., 2] > 12) & (p[..., 0] >= p[..., 1])).sum())
    tok = sum(int(((a[..., :3] == [int(T[k][i:i + 2], 16) for i in (1, 3, 5)]).all(-1) & (a[..., 3] > 0)).sum()) for k in ("gold", "gold-dark"))
    print(new, a.shape[1::-1], "| gold/gold-dark:", tok, "| żółte tony:", yel(a), "(stara:", str(yel(b)) + ")", "| różnica alfy px:",
          [int((a[:, i:i + 240, 3] != b[:, i:i + 240, 3]).sum()) for i in range(0, a.shape[1], 240)])
