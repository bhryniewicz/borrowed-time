#!/usr/bin/env python3
"""Audyt perków (Analityk, 23.11.2026): ablacja perków Drzewa Blizn parami (ten sam bot i seed).

Użycie: python3 tools/sim/perki_audyt/analiza.py <wynik.json> [--json out.json]
Wariant = `perki=<id+id…>` (sim_run `perki:`). Baza = wariant z najmniejszą różnicą do pozostałych
(konto 0: `perki=-`; konto 16: lista 16 perków). Dla każdego wariantu: perk dodany (+id) albo odjęty (−id),
mediana ilorazu wariant/baza po seedach dla życia, Lat (years_peak_end), Krwi/min, Dusz/min, Blizn.
Efekt „ze znakiem perka” = iloraz (dodany) albo 1/iloraz (odjęty) – zawsze „z perkiem / bez”.
"""
import argparse
import json
import re
import collections


def q(a, p):
    a = sorted(x for x in a if x is not None)
    if not a:
        return None
    k = (len(a) - 1) * p
    f = int(k)
    c = min(f + 1, len(a) - 1)
    return a[f] + (a[c] - a[f]) * (k - f)


def perks_of(variant):
    m = re.search(r"perki=([^,|]*)", variant)
    tag = m.group(1) if m else "-"
    return frozenset() if tag in ("-", "") else frozenset(tag.split("+"))


METRICS = [("life", "life_length_s"), ("years", "years_peak_end"), ("blood", "blood_per_min"),
           ("souls", "souls_per_min"), ("scars", "scars_per_life")]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("file")
    ap.add_argument("--json")
    a = ap.parse_args()
    w = json.load(open(a.file))
    rows = w["wiersze"]
    sets = collections.Counter()
    for r in rows:
        r["_p"] = perks_of(r["variant"])
        sets[r["_p"]] += 1
    allsets = list(sets)
    # baza: zbiór, od którego każdy inny różni się o dokładnie 1 perk
    base = min(allsets, key=lambda s: sum(len(s ^ t) for t in allsets))
    idx = {(r["bot"], r["seed"], r["_p"]): r for r in rows}
    out = collections.defaultdict(dict)
    bots = sorted({r["bot"] for r in rows})
    for s in allsets:
        if s == base:
            continue
        d = s ^ base
        if len(d) != 1:
            continue
        pid = next(iter(d))
        sign = 1 if pid in s else -1
        for bot in bots:
            vals = collections.defaultdict(list)
            absl = []
            for r in rows:
                if r["bot"] != bot or r["_p"] != s:
                    continue
                z = idx.get((bot, r["seed"], base))
                if not z:
                    continue
                for k, m in METRICS:
                    x, y = r.get(m), z.get(m)
                    if x is None or y is None or not y or not x:
                        vals[k].append(None)
                        continue
                    vals[k].append((x / y) if sign > 0 else (y / x))
                absl.append(r["life_length_s"])
            res = {"n": len([v for v in vals["life"] if v is not None]), "sign": "+" if sign > 0 else "-"}
            for k, _ in METRICS:
                res[k] = q(vals[k], .5)
                res[k + "_q25"] = q(vals[k], .25)
                res[k + "_q75"] = q(vals[k], .75)
            res["life_up_share"] = (sum(1 for v in vals["life"] if v and v > 1.0) / res["n"]) if res["n"] else None
            out[pid][bot] = res
    basel = {}
    for bot in bots:
        b = [r for r in rows if r["bot"] == bot and r["_p"] == base]
        basel[bot] = {m: q([r.get(m) for r in b], .5) for _, m in METRICS}
    f2 = lambda x: "–" if x is None else "%.2f" % x
    print("baza: %d perków; mediany: %s" % (len(base), json.dumps(basel, ensure_ascii=False)))
    print("| perk | " + " | ".join("%s życie [q25–q75] / Lata / Krew / Dusze / Blizny" % b for b in bots) + " |")
    for pid in sorted(out):
        cells = []
        for bot in bots:
            r = out[pid].get(bot)
            if not r:
                cells.append("–")
                continue
            cells.append("%s [%s–%s] / %s / %s / %s / %s" % (f2(r["life"]), f2(r["life_q25"]), f2(r["life_q75"]),
                                                         f2(r["years"]), f2(r["blood"]), f2(r["souls"]), f2(r["scars"])))
        print("| %s%s | %s |" % (out[pid][bots[0]]["sign"], pid, " | ".join(cells)))
    if a.json:
        json.dump({"base_n": len(base), "base": basel, "perks": out}, open(a.json, "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
