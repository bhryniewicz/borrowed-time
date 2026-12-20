#!/usr/bin/env python3
"""Wykresy PNG: plot.py <partia> <out_prefix> grupy..."""
import sys, os, collections, statistics as stt
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from analyze import load, group_of, cat, SKIP
from phase import bins

batch, out = sys.argv[1], sys.argv[2]
groups = sys.argv[3:]
runs = load(batch)
G = collections.defaultdict(list)
for d in runs:
    G[group_of(d)].append(d)

CATS = ["kladzenie", "ocaleni", "pomocnicy", "lada", "budowa", "drzewko", "koperty", "trofea", "lata/danina", "automat"]
COL = ["#b0302a", "#7a9a6a", "#4a6a8a", "#d0a040", "#8a6a4a", "#6a4a8a", "#c07090", "#606060", "#30a0a0", "#e07020"]

# 1) akcje/min wg kategorii, per minuta, per grupa
fig, axes = plt.subplots(1, len(groups), figsize=(5 * len(groups), 4), sharey=True)
for ax, g in zip(axes, groups):
    ds = G[g]
    nmax = 12
    mat = {c: [] for c in CATS}
    alive_n = []
    for m in range(nmax):
        alive = [d for d in ds if float(d["life"]["seconds"]) >= (m + 1) * 60 - 1]
        alive_n.append(len(alive))
        for c in CATS:
            vals = []
            for d in alive:
                vals.append(sum(1 for a in d["events"].get("act", []) if a[2] and a[1] not in SKIP and a[0] > 0
                                and m * 60 <= a[0] < (m + 1) * 60 and cat(a[1]) == c))
            mat[c].append(stt.mean(vals) if len(alive) >= 2 else float("nan"))
    bottom = [0] * nmax
    xs = list(range(1, nmax + 1))
    for c, col in zip(CATS, COL):
        ax.bar(xs, mat[c], bottom=bottom, color=col, label=c)
        bottom = [b + (v if v == v else 0) for b, v in zip(bottom, mat[c])]
    ax.set_title("%s (n=%d)" % (g, len(ds)))
    ax.set_xlabel("minuta życia")
axes[0].set_ylabel("akcje bota / min (średnia żyjących)")
axes[-1].legend(fontsize=7, loc="upper right")
plt.tight_layout()
plt.savefig(out + "_akcje.png", dpi=90)

# 2) krzywe: piasek, Krew/min, Dusze/min, ofiary gracz vs pomocnik
fig, axes = plt.subplots(2, 2, figsize=(11, 7))
for g in groups:
    B = [bins(d) for d in G[g]]
    for ax, key, lab in ((axes[0][0], "sand", "piasek (s) koniec minuty"), (axes[0][1], "blood_in", "Krew / min"),
                         (axes[1][0], "souls_in", "Dusze / min"), (axes[1][1], "pl_player", "ofiary kładzione przez gracza / min")):
        ys = []
        for m in range(14):
            alive = [b for b in B if b["T"] >= (m + 1) * 60 - 1 and len(b[key]) > m and b[key][m] is not None]
            ys.append(stt.median([b[key][m] for b in alive]) if len(alive) >= 2 else float("nan"))
        ax.plot(range(1, 15), ys, marker="o", label=g)
        ax.set_title(lab)
        ax.grid(alpha=.3)
axes[0][0].legend(fontsize=8)
plt.tight_layout()
plt.savefig(out + "_krzywe.png", dpi=90)
print("ok", out)
