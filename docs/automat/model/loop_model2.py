"""Model ROBOCZY v2: klasyczne linie (3 takie same na 5 liniach), każde pole losowane NIEZALEŻNIE z wag
(worek = wagi, jak w klasycznym automacie / CloverPit). Nie Godot – tylko kierunki.

Ekonomia (uproszczona, 1 waluta = Krew):
- start: 5 typów grzechów; wartość linii = 3 × wartość symbolu; symbole tańsze częstsze.
- Danina po każdej rundzie (6 spinów); kwota q(r) = q0 × g^(r-1), co 4. runda (Runda Demona) ×1.5.
- Niespłacona Danina = koniec runu. 12 rund = wygrana (Scena Demona).
- Po rundzie: oferta 1 z 3 (dokup kopię symbolu / nowy typ / +1 wartość symbolu) – darmowa.
- Sklep: nadwyżkę Krwi można wydać na +1 kopię symbolu (cena rośnie) – tylko bot 'skupiony'.
"""
import random, statistics

LINES = [(0, 1, 2), (3, 4, 5), (6, 7, 8), (0, 4, 8), (6, 4, 2)]


def make_state():
    # typ: [waga (kopie), wartość]
    return {"pycha": [4, 2], "chciwosc": [4, 2], "gniew": [3, 3], "zazdrosc": [3, 3], "lenistwo": [2, 5]}


def spin(st, rng):
    types = list(st)
    w = [st[t][0] for t in types]
    g = rng.choices(types, weights=w, k=9)
    pay = 0
    n = 0
    for ln in LINES:
        a, b, c = (g[i] for i in ln)
        if a == b == c:
            pay += 3 * st[a][1]
            n += 1
    return pay, n


def hit_stats(st, n=60000, seed=1):
    rng = random.Random(seed)
    h = 0
    ev = 0
    for _ in range(n):
        p, k = spin(st, rng)
        h += k > 0
        ev += p
    return h / n, ev / n


def run(policy, rng, q0, g, shop=False, rounds=12):
    st = make_state()
    blood = 0
    price = 8
    for r in range(1, rounds + 1):
        for _ in range(6):
            p, _ = spin(st, rng)
            blood += p
        q = q0 * g ** (r - 1) * (1.5 if r % 4 == 0 else 1)
        if blood < q:
            return r - 1
        blood -= q
        # nagroda po rundzie: 1 z 3
        offer = []
        for _ in range(3):
            kind = rng.choice(["copy", "copy", "value", "new"])
            offer.append((kind, rng.choice(list(st))))
        policy(st, offer, rng)
        if shop:
            while blood >= price + q0 * g ** r * 0.5:  # zostaw zapas na następną Daninę
                best = max(st, key=lambda t: st[t][0] * st[t][1])
                st[best][0] += 1
                blood -= price
                price = int(price * 1.4) + 1
    return rounds


def apply(st, o):
    kind, t = o
    if kind == "copy":
        st[t][0] += 1
    elif kind == "value":
        st[t][1] += 1
    else:
        name = f"nowy{len(st)}"
        st[name] = [2, 4]


def p_random(st, offer, rng):
    apply(st, rng.choice(offer))


def p_skip(st, offer, rng):
    pass


def p_focus(st, offer, rng):
    # zagęszczaj najsilniejszy typ: kopia > wartość; nigdy nowy typ (rozwadnia)
    best_t = max(st, key=lambda t: st[t][0] * st[t][1])
    for o in offer:
        if o == ("copy", best_t):
            return apply(st, o)
    for o in offer:
        if o[0] == "copy" and st[o[1]][0] >= 3:
            return apply(st, o)
    for o in offer:
        if o[0] == "value":
            return apply(st, o)
    for o in offer:
        if o[0] == "copy":
            return apply(st, o)


if __name__ == "__main__":
    st = make_state()
    h, ev = hit_stats(st)
    print(f"start (5 typów, wagi 4/4/3/3/2): spin z wygraną {h*100:.1f}%, średnio {ev:.2f} Krwi/spin → {ev*6:.1f}/rundę")
    st2 = make_state(); st2["gniew"][0] += 6
    h, ev = hit_stats(st2)
    print(f"Gniew +6 kopii: spin z wygraną {h*100:.1f}%, {ev:.2f}/spin → {ev*6:.1f}/rundę")
    st3 = make_state(); st3["gniew"][0] += 12; st3["gniew"][1] += 3
    h, ev = hit_stats(st3)
    print(f"Gniew +12 kopii, wartość +3: spin z wygraną {h*100:.1f}%, {ev:.2f}/spin → {ev*6:.1f}/rundę")
    print()
    for q0, g in [(6, 1.3), (6, 1.4), (6, 1.5), (8, 1.4), (8, 1.5)]:
        for name, pol, shop in [("losowy", p_random, False), ("pomija", p_skip, False),
                                ("skupiony", p_focus, False), ("skupiony+sklep", p_focus, True)]:
            rng = random.Random(3)
            res = [run(pol, rng, q0, g, shop) for _ in range(3000)]
            win = sum(r == 12 for r in res) / len(res)
            early = sum(r < 2 for r in res) / len(res)
            print(f"q0={q0} ×{g}  {name:15s} wygrywa {win*100:5.1f}%  mediana rund {statistics.median(res):4.1f}  pada w r1–2 {early*100:5.1f}%")
        print()
