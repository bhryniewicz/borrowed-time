#!/usr/bin/env python3
"""python3 kontrola.py <kopie przed> – złoto, odcienie złota, stary błękit, alfa; każdy ruszony plik."""
import sys
import numpy as np
from wspolne import C, SRC, Path, gold, load, old_blue
bad = 0; fs = sorted(Path(sys.argv[1]).glob("*.png")); tot = np.zeros(6, int)
for p in fs:
    a, b = load(p), load(SRC / p.name)
    tk = lambda z: int(sum(((np.abs(z[..., :3] - C[k]).max(-1) < 6) & (z[..., 3] > 0)).sum() for k in ("gold", "gold-dark")))
    r = np.array([tk(a), tk(b), gold(a).sum(), gold(b).sum(), old_blue(a).sum(), old_blue(b).sum()]); tot += r
    al = int((a[..., 3] != b[..., 3]).sum()) if a.shape == b.shape else -1
    if r[1] or r[3] or r[5] or al: bad += 1; print("ŹLE", p.name, r, "alfa", al)
print(len(fs), "plików, złych", bad, "| tokeny złota %d->%d, odcienie %d->%d, stary błękit %d->%d" % tuple(tot))
