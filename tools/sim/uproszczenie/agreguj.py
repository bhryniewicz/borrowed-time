#!/usr/bin/env python3
"""Uproszczenie (22.11.2026): agregaty z wyjscia analiza.py (lista zyc) -> tabele Markdown na stdout + JSON.

Uzycie: python3 tools/sim/uproszczenie/agreguj.py baza_an.json [--json agregaty.json]
"""
import argparse
import collections
import json

BOTS = ["krwawy", "duszny", "pol-na-pol"]


def q(a, p):
    a = sorted(x for x in a if x is not None)
    if not a:
        return None
    k = (len(a) - 1) * p
    f = int(k)
    c = min(f + 1, len(a) - 1)
    return a[f] + (a[c] - a[f]) * (k - f)


def mq(a, fmt="%.1f"):
    m, lo, hi = q(a, .5), q(a, .25), q(a, .75)
    if m is None:
        return "–"
    return (fmt + " [" + fmt + "–" + fmt + "]") % (m, lo, hi)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("inp")
    ap.add_argument("--json")
    a = ap.parse_args()
    L = json.load(open(a.inp))
    out = {}
    by = {b: [r for r in L if r["bot"] == b] for b in BOTS}
    print("## Zycia: n, dlugosc (s)")
    for b in BOTS:
        print("- %s: n=%d, zycie %s s" % (b, len(by[b]), mq([r["life_s"] for r in by[b]], "%.0f")))
    # 1. uzycie akcji
    keys = sorted({k for r in L for k in r["acts"]} | {k for r in L for k in r["avail_ids"]})
    print("\n## Akcje: %% zyc z uzyciem / mediana uzyc na zycie / udzial krokow, gdy wlaczona (srednia)")
    print("| akcja | " + " | ".join(BOTS) + " |")
    print("| --- |" + " --- |" * len(BOTS))
    tab = {}
    for k in keys:
        row = []
        for b in BOTS:
            rs = by[b]
            used = [r["acts"].get(k, 0) for r in rs]
            share = sum(1 for u in used if u > 0) / len(rs)
            av = sum(r["avail_ids"].get(k, 0) for r in rs) / len(rs)
            tab.setdefault(k, {})[b] = {"used_share": share, "uses_med": q(used, .5), "avail": av,
                                        "uses_per_min": sum(used) / sum(r["life_s"] for r in rs) * 60}
            row.append("%.0f%% / %s / %.0f%%" % (100 * share, ("%.0f" % q(used, .5)), 100 * av))
        print("| %s | %s |" % (k, " | ".join(row)))
    out["actions"] = tab
    # 2. wydatki walut
    print("\n## Wydatki walut wg zrodla (suma po zyciach, udzial)")
    sp = {}
    for b in BOTS:
        for c in ("blood", "souls", "scrap"):
            tot = collections.Counter()
            for r in by[b]:
                tot.update(r["spend"].get(c, {}))
            g = collections.Counter()
            for r in by[b]:
                g.update(r["gain"].get(c, {}))
            T = sum(tot.values())
            G = sum(g.values())
            sp.setdefault(b, {})[c] = {"spent": T, "gained": G, "by": {k: v / T for k, v in tot.items()} if T else {},
                                      "gain_by": {k: v / G for k, v in g.items()} if G else {}}
            if T or G:
                print("- %s %s: zarobione %.0f/zycie, wydane %.0f/zycie; wydatki: %s; przychody: %s" % (
                    b, c, G / len(by[b]), T / len(by[b]),
                    ", ".join("%s %.0f%%" % (k, 100 * v / T) for k, v in tot.most_common(9)) if T else "–",
                    ", ".join("%s %.0f%%" % (k, 100 * v / G) for k, v in g.most_common(6)) if G else "–"))
    out["spend"] = sp
    # piasek
    print("\n## Piasek: dodany / zabrany wg zrodla (s na zycie)")
    sand = {}
    for b in BOTS:
        ad, rm = collections.Counter(), collections.Counter()
        for r in by[b]:
            ad.update(r["sand_add"])
            rm.update(r["sand_rem"])
        n = len(by[b])
        sand[b] = {"add": {k: v / n for k, v in ad.items()}, "rem": {k: v / n for k, v in rm.items()}}
        print("- %s: +%s | −%s" % (b, ", ".join("%s %.0f" % (k, v / n) for k, v in ad.most_common(10)),
                                    ", ".join("%s %.0f" % (k, v / n) for k, v in rm.most_common(8))))
    out["sand"] = sand
    print("\n## Lata wg zrodla (na zycie)")
    yr = {}
    for b in BOTS:
        y = collections.Counter()
        for r in by[b]:
            y.update(r["years_src"])
        n = len(by[b])
        yr[b] = {k: v / n for k, v in y.items()}
        print("- %s: %s" % (b, ", ".join("%s %.1f" % (k, v / n) for k, v in y.most_common())))
    out["years"] = yr
    print("\n## Inne zdarzenia (na zycie)")
    oth = {}
    for b in BOTS:
        o = collections.Counter()
        for r in by[b]:
            o.update(r["other"])
        n = len(by[b])
        oth[b] = {k: v / n for k, v in o.items()}
        print("- %s: %s" % (b, ", ".join("%s %.1f" % (k, v / n) for k, v in sorted(o.items()))))
    out["other"] = oth
    print("\n## Monity z terminem / wymuszone (na minute)")
    pr = {}
    for b in BOTS:
        o = collections.Counter()
        for r in by[b]:
            o.update(r["prompts"])
        mins = sum(r["life_s"] for r in by[b]) / 60
        pr[b] = {k: v / mins for k, v in o.items()}
        print("- %s: %s; razem %.2f/min" % (b, ", ".join("%s %.2f" % (k, v / mins) for k, v in sorted(o.items())),
                                            sum(o.values()) / mins))
    out["prompts_per_min"] = pr
    # 3. trzymanie walut
    print("\n## Czas trzymania wydanej jednostki (FIFO, s): mediana zyc z mediany [q25–q75]; udzial wydany <= 10 s")
    hold = {}
    for b in BOTS:
        for c in ("blood", "souls", "scrap"):
            hs = [r["hold"][c] for r in by[b] if c in r["hold"]]
            if not hs:
                continue
            hold.setdefault(b, {})[c] = {"med": q([h["med"] for h in hs], .5), "le10": q([h["share_le10"] for h in hs], .5),
                                        "spent_over_gained": q([h["spent"] / h["gained"] for h in hs if h["gained"]], .5)}
            print("- %s %s: trzymanie %s s; <=10 s: %s; wydane/zarobione %s" % (
                b, c, mq([h["med"] for h in hs], "%.0f"), mq([h["share_le10"] for h in hs], "%.2f"),
                mq([h["spent"] / h["gained"] for h in hs if h["gained"]], "%.2f")))
    out["hold"] = hold
    # 4. rytm
    print("\n## Rytm decyzji (mediana [q25–q75] po zyciach)")
    print("| bot | faza | decyzje/min | chwile decyzji/min | zakupy/min | chwile zakupu/min | przerwa miedzy zakupami s (p50/p75/p90, pula) | czas w przerwach > 20 s | okna 10 s z >= 5 decyzjami | czas bez opcji za walute (ciagi > 20 s) | opcji za walute naraz |")
    print("| --- |" + " --- |" * 10)
    rh = {}
    for b in BOTS:
        for ph in ("rh_early", "rh_late", "rh_all"):
            rs = [r[ph] for r in by[b] if r.get(ph)]
            gaps = [g for x in rs for g in x["gaps"]]
            d = {"n": len(rs), "dec": q([x["dec_per_min"] for x in rs], .5),
                 "gap_p50": q(gaps, .5), "gap_p75": q(gaps, .75), "gap_p90": q(gaps, .9),
                 "idle": q([x["idle_share"] for x in rs], .5), "burst": q([x["burst_share"] for x in rs], .5),
                 "noopt20": q([x["noopt_share_gt20"] for x in rs], .5), "opts": q([x["opts_med"] for x in rs], .5),
                 "pm": q([x["purchase_moments_per_min"] for x in rs], .5)}
            rh.setdefault(b, {})[ph] = d
            print("| %s | %s (n=%d) | %s | %s | %s | %s | %.0f / %.0f / %.0f | %s | %s | %s | %s |" % (
                b, {"rh_early": "0–10 min", "rh_late": "> 10 min", "rh_all": "cale"}[ph], len(rs),
                mq([x["dec_per_min"] for x in rs]), mq([x["moments_per_min"] for x in rs]),
                mq([x["purchases_per_min"] for x in rs]), mq([x["purchase_moments_per_min"] for x in rs]),
                d["gap_p50"], d["gap_p75"], d["gap_p90"], mq([x["idle_share"] for x in rs], "%.2f"),
                mq([x["burst_share"] for x in rs], "%.2f"), mq([x["noopt_share_gt20"] for x in rs], "%.2f"),
                mq([x["opts_med"] for x in rs], "%.0f")))
    out["rhythm"] = rh
    if a.json:
        json.dump(out, open(a.json, "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
