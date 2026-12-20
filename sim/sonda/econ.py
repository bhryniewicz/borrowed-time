#!/usr/bin/env python3
"""Ekonomia zakupów. econ.py <partia>"""
import json, os, sys, collections, statistics as stt
from analyze import load, group_of, q, mi, mf

COUNTER_ITEMS = ["discount", "crowd", "frenzy", "quartz", "floor_slot", "bloodletting", "hour_vial", "credit_hour",
                 "press", "temper", "hire_executioner", "ransom", "sieve", "grace", "soul_wick", "garnet",
                 "hire_confessor", "seal", "break_shackle", "last_chance"]


def main():
    batch = sys.argv[1]
    runs = load(batch)
    G = collections.defaultdict(list)
    for d in runs:
        G[group_of(d)].append(d)
    # zakupy wg rzeczy: udział żyć, mediana liczby, mediana 1. zakupu
    print("## 4. Co boty kupują (udział żyć z zakupem · mediana sztuk w tych życiach · 1. zakup s)")
    items = collections.Counter()
    for d in runs:
        for b in d["events"].get("buy", []):
            items[b[1].split(":")[0] + ":" + (b[1].split(":")[1] if ":" in b[1] else "")] += 1
    allitems = sorted(items, key=lambda k: -items[k])
    print("| rzecz | " + " | ".join(G) + " |")
    print("|---|" + "---|" * len(G))
    for it in allitems:
        row = [it]
        for g, ds in G.items():
            cnt = [sum(1 for b in d["events"].get("buy", []) if b[1].rstrip(":") == it.rstrip(":")) for d in ds]
            first = [min([b[0] for b in d["events"].get("buy", []) if b[1].rstrip(":") == it.rstrip(":")] or [None])
                     if any(b[1].rstrip(":") == it.rstrip(":") for b in d["events"].get("buy", [])) else None for d in ds]
            have = [c for c in cnt if c > 0]
            fs = [f for f in first if f is not None]
            row.append("%d/%d · %s · %s" % (len(have), len(ds), ("%.0f" % stt.median(have)) if have else "-",
                                            ("%.0f" % stt.median(fs)) if fs else "-"))
        print("| " + " | ".join(row) + " |")
    # Lada: dostępne vs kupione
    print("\n## 5. Lada: % sekund, w których pozycja była dostępna (enabled) vs sztuk kupionych (suma po grupie)")
    print("| pozycja | " + " | ".join(G) + " |")
    print("|---|" + "---|" * len(G))
    for it in COUNTER_ITEMS:
        row = [it]
        anyv = False
        for g, ds in G.items():
            secs = sum(len(d["samples"]) for d in ds)
            av = sum(1 for d in ds for s in d["samples"] if it in s.get("ci", []))
            has_ci = sum(1 for d in ds for s in d["samples"] if "ci" in s)
            bought = sum(1 for d in ds for b in d["events"].get("buy", []) if b[1] == "counter:" + it)
            if av or bought:
                anyv = True
            row.append("%s · %d" % (("%.0f%%" % (100 * av / has_ci)) if has_ci else "?", bought))
        if anyv:
            print("| " + " | ".join(row) + " |")
    # wydatki i oszczędności
    print("\n## 6. Przepływ waluty na życie (mediana [IQR])")
    print("| grupa | Krew zarobiona | Krew wydana % | Krew w kasie przy śmierci | Dusze zarobione | Dusze wydane % | Dusze w kasie przy śmierci | śr. Krew w kasie (min dochodu) | top wydatki Krwi | top wydatki Dusz | piasek kupiony (karty/Upust/kill) s |")
    print("|---|---|---|---|---|---|---|---|---|---|---|")
    for g, ds in G.items():
        be, bs, bk, se, ss, sk, hoard = [], [], [], [], [], [], []
        tb = collections.Counter()
        ts = collections.Counter()
        sand_bought = []
        for d in ds:
            ev = d["events"]
            e_b = sum(a for t, c, a, s in ev.get("earn", []) if c == "blood")
            e_s = sum(a for t, c, a, s in ev.get("earn", []) if c == "souls")
            s_b = sum(a for t, c, a, s in ev.get("spend", []) if c == "blood")
            s_s = sum(a for t, c, a, s in ev.get("spend", []) if c == "souls")
            for t, c, a, s in ev.get("spend", []):
                (tb if c == "blood" else ts if c == "souls" else collections.Counter())[str(s).split(":")[0]] += a
            sm = d["samples"]
            be.append(e_b); bs.append(s_b / max(e_b, 1)); se.append(e_s); ss.append(s_s / max(e_s, 1))
            if sm:
                bk.append(sm[-1]["b"]); sk.append(sm[-1]["so"])
                T = max(sm[-1]["s"], 1)
                inc = e_b / T * 60
                hoard.append(stt.mean(s["b"] for s in sm) / max(inc, 1))
            sand_bought.append(sum(a for t, a, s in ev.get("sand_add", [])))
        tot_b = sum(tb.values()) or 1
        tot_s = sum(ts.values()) or 1
        print("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % (
            g, mi(be), mf([100 * x for x in bs], 0), mi(bk), mi(se), mf([100 * x for x in ss], 0), mi(sk), mf(hoard, 1),
            ", ".join("%s %.0f%%" % (k, 100 * v / tot_b) for k, v in tb.most_common(4)),
            ", ".join("%s %.0f%%" % (k, 100 * v / tot_s) for k, v in ts.most_common(4)), mi(sand_bought)))


if __name__ == "__main__":
    main()
