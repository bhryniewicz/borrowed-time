#!/usr/bin/env python3
"""Krzywe per minuta + ekonomia. phase.py <partia> [grupy...] -> tabele md + PNG w scratchpadzie."""
import json, glob, os, sys, collections, statistics as stt
from analyze import load, group_of, q, mi, mf, PURCHASE

S = os.path.dirname(os.path.abspath(__file__))


def bins(d, width=60):
    sm = d["samples"]
    T = float(d["life"].get("seconds") or (sm[-1]["s"] if sm else 0))
    nb = int(T // width) + 1
    z = lambda: [0.0] * nb
    r = {k: z() for k in ("blood_in", "souls_in", "blood_mach", "sand_in", "sand_out_buy", "buys", "pl_player",
                          "pl_helper", "acts", "spend_b", "spend_s")}
    for t, c, a, s in d["events"].get("earn", []):
        i = min(int(t // width), nb - 1)
        if c == "blood":
            r["blood_in"][i] += a
            if s == "machine":
                r["blood_mach"][i] += a
        elif c == "souls":
            r["souls_in"][i] += a
    for t, c, a, s in d["events"].get("spend", []):
        i = min(int(t // width), nb - 1)
        if c == "blood":
            r["spend_b"][i] += a
        elif c == "souls":
            r["spend_s"][i] += a
    for t, a, s in d["events"].get("sand_add", []):
        r["sand_in"][min(int(t // width), nb - 1)] += a
    for t, a, s in d["events"].get("sand_rem", []):
        r["sand_out_buy"][min(int(t // width), nb - 1)] += a
    for b in d["events"].get("buy", []):
        r["buys"][min(int(b[0] // width), nb - 1)] += 1
    for p in d["events"].get("placed", []):
        i = min(int(p[0] // width), nb - 1)
        r["pl_player" if p[1] == "player" else "pl_helper"][i] += 1
    # stany z próbki: na koniec przedziału
    st = {k: [None] * nb for k in ("sand", "b", "so", "nm", "nh", "y")}
    for s in sm:
        i = min(int(s["s"] // width), nb - 1)
        for k in st:
            st[k][i] = s[k]
    r.update(st)
    r["T"] = T
    return r


def firsts(d):
    ev = d["events"]
    out = {}
    def first(lst, pred):
        for x in lst:
            if pred(x):
                return x[0]
        return None
    out["1st_helper"] = first(ev.get("helper_added", []), lambda x: True)
    out["1st_upgrade"] = first(ev.get("buy", []), lambda x: x[1].startswith("upgrade"))
    out["1st_schematic"] = first(ev.get("buy", []), lambda x: x[1].startswith("schematic"))
    out["1st_build"] = first(ev.get("buy", []), lambda x: x[1].startswith("build"))
    out["1st_envelope"] = first(ev.get("buy", []), lambda x: x[1].startswith("envelope"))
    out["1st_tribute"] = first(ev.get("tribute_demanded", []), lambda x: True)
    out["tier2"] = d["life"].get("tier2_first_at_s")
    pl = ev.get("placed", [])
    # moment, od którego pomocnicy kładą > 50% w oknie 60 s
    hand = None
    for i in range(0, int(d["life"].get("seconds") or 0), 30):
        w = [p for p in pl if i <= p[0] < i + 60]
        if len(w) >= 3 and sum(1 for p in w if p[1] != "player") / len(w) > 0.5:
            hand = i
            break
    out["helpers_majority"] = hand
    sm = d["samples"]
    if sm:
        peak = max(sm, key=lambda s: s["sand"])
        out["sand_peak_t"] = peak["s"]
        out["sand_peak"] = peak["sand"]
    return out


def main():
    batch = sys.argv[1]
    groups_req = sys.argv[2:]
    runs = load(batch)
    G = collections.defaultdict(list)
    for d in runs:
        G[group_of(d)].append(d)
    if groups_req:
        G = {g: G[g] for g in groups_req if g in G}
    print("## 3. Krzywe per minuta (mediana po życiach żyjących w tej minucie)")
    for g, ds in G.items():
        B = [bins(d) for d in ds]
        nmax = max(len(b["blood_in"]) for b in B)
        print("\n### %s (n=%d, życie %s s)" % (g, len(ds), mi([b["T"] for b in B])))
        print("| min | żyje | piasek s | Krew/min | Dusze/min | piasek+ s/min | zakupów/min | Maszyn | pomocn. | ofiar gracz/pom. | Krew w kasie | Dusze w kasie | Lata |")
        print("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
        for m in range(nmax):
            alive = [b for b in B if len(b["blood_in"]) > m and b["T"] >= (m + 1) * 60 - 1]
            if len(alive) < max(2, len(B) // 3):
                break
            md = lambda k: stt.median([b[k][m] for b in alive if b[k][m] is not None]) if any(b[k][m] is not None for b in alive) else float("nan")
            print("| %d | %d | %.0f | %.0f | %.0f | %.0f | %.1f | %.0f | %.0f | %.0f/%.0f | %.0f | %.0f | %.0f |" % (
                m + 1, len(alive), md("sand"), md("blood_in"), md("souls_in"), md("sand_in"), md("buys"), md("nm"),
                md("nh"), md("pl_player"), md("pl_helper"), md("b"), md("so"), md("y")))
        F = [firsts(d) for d in ds]
        keys = ["1st_helper", "helpers_majority", "1st_envelope", "1st_upgrade", "1st_schematic", "1st_build", "tier2",
                "1st_tribute", "sand_peak_t", "sand_peak"]
        print("\nPierwsze momenty (s, mediana [IQR], udział żyć):", "; ".join(
            "%s %s (%d/%d)" % (k, mi([f[k] for f in F if f.get(k) is not None]),
                               sum(1 for f in F if f.get(k) is not None), len(F)) for k in keys))


if __name__ == "__main__":
    main()
