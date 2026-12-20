"""Model ROBOCZY v3: Danina co 18 spinów (3 fale × 6), po każdej fali nagroda 1 z 3, po Daninie sklep.
Run = 8 Danin (wygrana). Każde pole niezależnie z wag. Wypłata linii = 3 × wartość symbolu.
Nadwyżka po Daninie przechodzi dalej (jak CloverPit)."""
import random, statistics, sys
sys.path.insert(0, ".")
from loop_model2 import make_state, spin, apply, p_random, p_skip, p_focus

def run(policy, rng, q0, g, shop, dan=8, spins_wave=6, waves=3):
    st = make_state(); blood = 0; price = 10
    for d in range(1, dan + 1):
        for w in range(waves):
            for _ in range(spins_wave):
                blood += spin(st, rng)[0]
            offer = [(rng.choice(["copy", "copy", "value", "new"]), rng.choice(list(st))) for _ in range(3)]
            policy(st, offer, rng)
        q = q0 * g ** (d - 1)
        if blood < q:
            return d - 1
        blood -= q
        if shop:
            nxt = q0 * g ** d
            while blood - price >= nxt * 0.4:
                best = max(st, key=lambda t: st[t][0] * st[t][1])
                if rng.random() < 0.5: st[best][0] += 1
                else: st[best][1] += 1
                blood -= price; price = int(price * 1.35) + 1
    return dan

if __name__ == "__main__":
    for q0, g in [(25, 1.6), (25, 1.8), (25, 2.0), (30, 1.8), (30, 2.0), (20, 2.2)]:
        for name, pol, shop in [("losowy", p_random, False), ("pomija", p_skip, False),
                                ("skupiony", p_focus, False), ("skupiony+sklep", p_focus, True)]:
            rng = random.Random(3)
            res = [run(pol, rng, q0, g, shop) for _ in range(3000)]
            win = sum(r == 8 for r in res) / len(res)
            early = sum(r < 1 for r in res) / len(res)
            print(f"q0={q0} ×{g}  {name:15s} wygrywa {win*100:5.1f}%  mediana Danin {statistics.median(res):3.0f}  pada na 1. Daninie {early*100:5.1f}%")
        print()
