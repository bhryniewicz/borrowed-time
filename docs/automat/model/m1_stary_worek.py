"""Model ROBOCZY pętli automatu 3×3 z klasycznymi liniami (3 takie same na 5 liniach).
Nie Godot – tylko kierunki. Worek bez zwracania (9 z worka na spin).
Run: 12 rund × 6 spinów; po każdej rundzie Danina (kwota rośnie); po każdej fali (3 spiny) wybór 1 z 3 symboli.
Niespłacona Danina = koniec runu (wariant twardy) – mierzymy, w której rundzie gracz pada.
"""
import random, statistics, sys

LINES = [(0, 1, 2), (3, 4, 5), (6, 7, 8), (0, 4, 8), (6, 4, 2)]
SINS = ["pycha", "chciwosc", "nieczystosc", "zazdrosc", "obzarstwo", "gniew", "lenistwo"]


def start_bag(copies=2, kat=1, demon=2, innocent=2):
    b = [s for s in SINS for _ in range(copies)]
    b += ["kat"] * kat + ["demon"] * demon + ["niewinny"] * innocent
    return b


def spin(bag, rng, val, kat_wild=True):
    g = rng.sample(bag, 9)
    win = 0
    lines = 0
    for ln in LINES:
        s = [g[i] for i in ln]
        if "demon" in s or "niewinny" in s:
            continue
        core = [x for x in s if x != "kat"] if kat_wild else s
        if not core:
            continue
        if all(x == core[0] for x in core) and core[0] in val:
            win += val[core[0]] * 3
            lines += 1
    return win, lines


def hit_stats(bag, n=100000, seed=1):
    rng = random.Random(seed)
    val = {s: 1 for s in SINS}
    hits = 0
    tot_lines = 0
    for _ in range(n):
        w, l = spin(bag, rng, val)
        hits += l > 0
        tot_lines += l
    return hits / n, tot_lines / n


def run(policy, rng, q0, growth, base_val, pick_every=3, offers=3, demon_round=4, demon_mult=1.5,
        bag_add=None, value_up=0):
    bag = start_bag()
    val = {s: base_val for s in SINS}
    blood = 0
    spins = 0
    for r in range(1, 13):
        for sp in range(6):
            w, _ = spin(bag, rng, val)
            blood += w
            spins += 1
            if (sp + 1) % pick_every == 0:
                # oferta 1 z 3: losowe symbole (grzech / kat / niewinny / demon-klątwa)
                pool = SINS * 3 + ["kat", "niewinny", "demon"]
                offer = rng.sample(pool, offers)
                choice = policy(bag, offer, val)
                if choice:
                    bag.append(choice)
                    if choice in val:
                        val[choice] += value_up
        q = q0 * growth ** (r - 1) * (demon_mult if r % demon_round == 0 else 1)
        if blood < q:
            return r - 1, blood
        blood -= q
    return 12, blood


def p_random(bag, offer, val):
    return random.choice(offer)


def p_focus(bag, offer, val):
    # dokłada grzech, którego ma najwięcej; unika demona
    best = None
    for o in offer:
        if o == "demon":
            continue
        if o == "kat":
            return o
        if o in SINS and (best is None or bag.count(o) > bag.count(best)):
            best = o
    return best


def p_skip(bag, offer, val):
    return None


if __name__ == "__main__":
    print("== trafienia startowy worek (20: 7×2 grzechy, Kat 1 wild, Demon 2, Niewinny 2) ==")
    for name, b in [("start", start_bag()), ("bez kata", start_bag(kat=0)),
                    ("Gniew x6", start_bag() + ["gniew"] * 4),
                    ("Gniew x10", start_bag() + ["gniew"] * 8),
                    ("3 kopie", start_bag(copies=3))]:
        h, l = hit_stats(b)
        print(f"{name:10s} worek {len(b):2d}: spin z wygraną {h*100:5.1f}%  linii/spin {l:.3f}")

    print("\n== run 12 rund × 6 spinów; kwota q0 × wzrost^(r-1), Runda Demona co 4 ×1.5 ==")
    base_val = 5  # Krew za symbol w trafionej linii (linia = 15)
    for q0, gr in [(10, 1.0), (10, 1.3), (10, 1.5), (15, 1.5), (10, 1.7)]:
        for pname, pol in [("losowy", p_random), ("pomija", p_skip), ("skupiony", p_focus)]:
            res = []
            rng = random.Random(7)
            random.seed(7)
            for _ in range(2000):
                res.append(run(pol, rng, q0, gr, base_val, value_up=1))
            surv = sum(1 for r, _ in res if r == 12) / len(res)
            med = statistics.median(r for r, _ in res)
            early = sum(1 for r, _ in res if r < 3) / len(res)
            print(f"q0={q0:2d} wzrost ×{gr:.1f}  {pname:9s}: wygrywa {surv*100:5.1f}%  mediana rund {med:4.1f}  pada przed r3 {early*100:5.1f}%")
        print()
