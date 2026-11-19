#!/usr/bin/env python3
"""Kolejności zakupu perków Drzewa Blizn dla kampanii (Analityk, 2026-11-16).

Czyta data/perks/*.tres (id, branch, cost, requires, status) i buduje listy `perk_priority` (pełne – wszystkie perki
implemented, w kolejności zgodnej z `requires`):
  - `<gałąź>-first`: najpierw cała gałąź (i węzły łączące, które z niej wynikają), potem reszta od najtańszego;
  - `cheapest`: zawsze najtańszy dostępny;
  - `random-<n>`: losowa topologiczna kolejność (deterministyczna dla n).
Użycie: python3 tools/sim/perk_orders.py [--json] → słownik {nazwa: [id, …]} do `bot.perk_priority` w scenariuszu.
"""
import glob
import json
import os
import random
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def load_perks(root=ROOT):
    perks = {}
    for f in sorted(glob.glob(os.path.join(root, "data", "perks", "*.tres"))):
        t = open(f, encoding="utf-8").read()
        g = lambda k: (re.search(r"^%s = (.+)$" % k, t, re.M) or [None, ""])[1]
        pid = g("id").strip('&"')
        if not pid:
            continue
        perks[pid] = {
            "branch": g("branch").strip('&"'),
            "cost": float(g("cost") or 0),
            "status": g("status").strip('&"'),
            "requires": re.findall(r'&"(\w+)"', g("requires")),
        }
    return perks


def _order(perks, key):
    """Topologiczna kolejność: z dostępnych (wymagania kupione) bierze min(key)."""
    left = {p for p, d in perks.items() if d["status"] == "implemented"}
    done, out = set(), []
    while left:
        avail = [p for p in left if all(r in done for r in perks[p]["requires"] if r in perks)]
        if not avail:  # wymaganie poza implemented – reszta odpada
            break
        p = min(avail, key=key)
        out.append(p)
        done.add(p)
        left.remove(p)
    return out


def orders(root=ROOT, n_random=3):
    perks = load_perks(root)
    branches = sorted({d["branch"] for d in perks.values() if d["branch"] not in ("junction", "pact", "capstone")})
    res = {"cheapest": _order(perks, lambda p: (perks[p]["cost"], p))}
    for b in branches:
        res["%s-first" % b] = _order(perks, lambda p, b=b: (0 if perks[p]["branch"] == b else 1, perks[p]["cost"], p))
    for i in range(n_random):
        rnd = random.Random(1000 + i)
        w = {p: rnd.random() for p in perks}
        res["random-%d" % i] = _order(perks, lambda p, w=w: (w[p], p))
    return res


if __name__ == "__main__":
    o = orders()
    if "--json" in sys.argv:
        print(json.dumps(o, indent=1))
    else:
        for k, v in o.items():
            print("%-18s %2d  %s" % (k, len(v), " ".join(v[:8]) + " …"))
