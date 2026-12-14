#!/usr/bin/env python3
"""Audyt perków (23.11.2026): dźwignia statów – warianty `_etykieta` vs `baza` parami (bot, seed).

Użycie: python3 tools/sim/perki_audyt/dzwignia.py <wynik.json> [--json out.json]
Komórka: mediana ilorazu życia [q25–q75] / Lat / Krwi/min / Dusz/min / Blizn, udział par z życiem > baza.
"""
import argparse
import collections
import json


def q(a, p):
    a = sorted(x for x in a if x is not None)
    if not a:
        return None
    k = (len(a) - 1) * p
    f = int(k)
    c = min(f + 1, len(a) - 1)
    return a[f] + (a[c] - a[f]) * (k - f)


M = [("life", "life_length_s"), ("years", "years_peak_end"), ("blood", "blood_per_min"),
     ("souls", "souls_per_min"), ("scars", "scars_per_life")]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("file")
    ap.add_argument("--json")
    a = ap.parse_args()
    rows = json.load(open(a.file))["wiersze"]
    lab = lambda r: r["variant"].split("|")[0].strip()
    idx = {(r["bot"], r["seed"], lab(r)): r for r in rows}
    labs = []
    for r in rows:
        if lab(r) not in labs:
            labs.append(lab(r))
    bots = sorted({r["bot"] for r in rows})
    out = collections.defaultdict(dict)
    f2 = lambda x: "–" if x is None else "%.2f" % x
    print("| wariant | " + " | ".join("%s: życie [q25–q75] / Lata / Krew / Dusze / Blizny" % b for b in bots) + " |")
    for L in labs:
        if L == "baza":
            continue
        cells = []
        for b in bots:
            v = collections.defaultdict(list)
            for r in rows:
                if r["bot"] != b or lab(r) != L:
                    continue
                z = idx.get((b, r["seed"], "baza"))
                if not z:
                    continue
                for k, m in M:
                    x, y = r.get(m), z.get(m)
                    v[k].append(x / y if x and y else None)
            res = {k: q(v[k], .5) for k, _ in M}
            res.update(life_q25=q(v["life"], .25), life_q75=q(v["life"], .75), n=len(v["life"]))
            out[L][b] = res
            cells.append("%s [%s–%s] / %s / %s / %s / %s" % (f2(res["life"]), f2(res["life_q25"]), f2(res["life_q75"]),
                                                         f2(res["years"]), f2(res["blood"]), f2(res["souls"]), f2(res["scars"])))
        print("| %s | %s |" % (L, " | ".join(cells)))
    if a.json:
        json.dump(out, open(a.json, "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
