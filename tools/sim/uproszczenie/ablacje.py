#!/usr/bin/env python3
"""Uproszczenie (22.11.2026): A/B „bez mechaniki X” parami (ten sam bot, konto, seed) z `wiersze` wynik.json.

Uzycie: python3 tools/sim/uproszczenie/ablacje.py <wynik.json> [<wynik.json> ...] [--json out.json]
Wiersz: wariant, n par, zycie/baza mediana [q25–q75], udzial par z zyciem nizszym o > 5%, Lata/baza, Krew/min,
Dusze/min wzgledem bazy, wygrane.
"""
import argparse
import json
import re


def q(a, p):
    a = sorted(x for x in a if x is not None)
    if not a:
        return None
    k = (len(a) - 1) * p
    f = int(k)
    c = min(f + 1, len(a) - 1)
    return a[f] + (a[c] - a[f]) * (k - f)


def split(v):
    m = re.search(r"meta=([A-Za-z0-9-]+)", v)
    acc = m.group(1) if m else ""
    lab = re.sub(r",?meta=[A-Za-z0-9-]+,?", "", v).strip(",") or "baza"
    return acc, lab


def ratio(a, b):
    return a / b if a is not None and b else None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("files", nargs="+")
    ap.add_argument("--json")
    a = ap.parse_args()
    out = {}
    for f in a.files:
        w = json.load(open(f))
        rows = w["wiersze"]
        idx = {}
        for r in rows:
            acc, lab = split(r["variant"])
            r["_acc"], r["_lab"] = acc, lab
            idx[(lab, r["bot"], acc, r["seed"])] = r
        labs = []
        for r in rows:
            if r["_lab"] not in labs:
                labs.append(r["_lab"])
        bot = rows[0]["bot"]
        print("\n## %s (%s)" % (bot, w["nazwa"]))
        print("| wariant | par | zycie / baza | par z zyciem < 0,95 | Lata / baza | Krew/min / baza | Dusze/min / baza | wygrane |")
        print("| --- | --- | --- | --- | --- | --- | --- | --- |")
        for lab in labs:
            L, Y, B, S, won = [], [], [], [], 0
            for r in rows:
                if r["_lab"] != lab:
                    continue
                z = idx.get(("baza", r["bot"], r["_acc"], r["seed"]))
                if not z:
                    continue
                L.append(ratio(r["life_length_s"], z["life_length_s"]))
                Y.append(ratio(r.get("years_peak_end"), z.get("years_peak_end")))
                B.append(ratio(r.get("blood_per_min"), z.get("blood_per_min")))
                S.append(ratio(r.get("souls_per_min"), z.get("souls_per_min")))
                won += int(r.get("won") or 0)
            n = len(L)
            low = sum(1 for x in L if x is not None and x < 0.95) / n if n else 0
            d = {"n": n, "life": q(L, .5), "life_q25": q(L, .25), "life_q75": q(L, .75), "low_share": low,
                 "years": q(Y, .5), "blood": q(B, .5), "souls": q(S, .5), "won": won,
                 "life_abs_med": q([r["life_length_s"] for r in rows if r["_lab"] == lab], .5)}
            out.setdefault(bot, {})[lab] = d
            f2 = lambda x: "–" if x is None else "%.2f" % x
            print("| %s | %d | %s [%s–%s] | %.0f%% | %s | %s | %s | %d |" % (
                lab, n, f2(d["life"]), f2(d["life_q25"]), f2(d["life_q75"]), 100 * low, f2(d["years"]),
                f2(d["blood"]), f2(d["souls"]), won))
    if a.json:
        json.dump(out, open(a.json, "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
