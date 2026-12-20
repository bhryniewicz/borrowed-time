import random, statistics, sys
sys.path.insert(0, ".")
import loop_model2 as m
from loop_model3 import run

def apply2(st, o):
    kind, t = o
    if kind == "copy": st[t][0] += 2
    elif kind == "value": st[t][1] += 1
    else: st[f"nowy{len(st)}"] = [2, 4]
m.apply = apply2
import loop_model3; loop_model3.apply = apply2
# p_* używają m.apply przez globalne odwołanie w module m
pols = [("losowy", m.p_random, False), ("pomija", m.p_skip, False), ("skupiony", m.p_focus, False), ("skup+sklep", m.p_focus, True)]
best = []
for q0 in (12, 15, 18):
    for g in (1.3, 1.4, 1.5, 1.6):
        row = {}
        for name, pol, shop in pols:
            rng = random.Random(5)
            res = [run(pol, rng, q0, g, shop) for _ in range(2000)]
            row[name] = (sum(r == 8 for r in res) / len(res), sum(r < 1 for r in res) / len(res), statistics.median(res))
        print(f"q0={q0} ×{g}: " + " | ".join(f"{n} {w*100:4.1f}% (1.D {e*100:4.1f}%, med {md:.0f})" for n, (w, e, md) in row.items()))
