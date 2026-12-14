"""Analiza wyników „notatki 22.11” z kolumn `wiersze` w wynik.json (bez dzienników) + opcjonalnie luki decyzji
z zdarzenia/*.jsonl (tools/sim/regrywalnosc/luki.py). Użycie: analiza.py <katalog_wyniku> [--luki]."""
import json, sys, os, collections, statistics as st
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "regrywalnosc"))

def f(x):
    try: return float(x)
    except Exception: return 0.0

def med(v): return st.median(v) if v else float("nan")

def cv(v):
    return st.pstdev(v) / st.mean(v) if len(v) > 1 and st.mean(v) else float("nan")

def load(d):
    w = json.load(open(os.path.join(d, "wynik.json")))["wiersze"]
    g = collections.defaultdict(dict)
    for r in w:
        var = r["variant"]
        g[(r["bot"], var)][r["seed"]] = r
    return g

def summarize(d, luki=False):
    g = load(d)
    L = {}
    if luki and os.path.isdir(os.path.join(d, "zdarzenia")):
        import luki as LK
        for fn in os.listdir(os.path.join(d, "zdarzenia")):
            parts = fn.split("__"); r = LK.analyse(os.path.join(d, "zdarzenia", fn))
            if r: L.setdefault((parts[2], parts[0]), []).append(r)
    out = []
    bots = sorted({b for b, _ in g})
    for b in bots:
        base = None
        for (bb, var) in g:
            if bb == b and var.split(",")[-1].strip().endswith("baza") and (base is None):
                pass
        for (bb, var), rows in sorted(g.items()):
            if bb != b: continue
            basekey = (b, var.rsplit(",", 1)[0] + ",baza") if "," in var else (b, "baza")
            if basekey not in g:
                basekey = next((k for k in g if k[0] == b and k[1].endswith("baza") and k[1].split(",")[0] == var.split(",")[0]), (b, "baza"))
            br = g.get(basekey, {})
            seeds = sorted(rows)
            life = [f(rows[s]["life_length_s"]) for s in seeds]
            yrs = [f(rows[s]["years_peak"]) for s in seeds]
            rl = [f(rows[s]["life_length_s"]) / f(br[s]["life_length_s"]) for s in seeds if s in br and f(br[s]["life_length_s"])]
            ry = [f(rows[s]["years_peak"]) / f(br[s]["years_peak"]) for s in seeds if s in br and f(br[s]["years_peak"])]
            rb = [f(rows[s]["blood_per_min"]) / f(br[s]["blood_per_min"]) for s in seeds if s in br and f(br[s]["blood_per_min"])]
            rs = [f(rows[s]["souls_per_min"]) / f(br[s]["souls_per_min"]) for s in seeds if s in br and f(br[s]["souls_per_min"])]
            rec = dict(bot=b, var=var, n=len(seeds), life_s=med(life), life_cv=cv(life), years=med(yrs), years_cv=cv(yrs),
                       won=sum(f(rows[s]["won"]) for s in seeds), r_life=med(rl), r_years=med(ry), r_blood=med(rb), r_souls=med(rs),
                       blood_min=med([f(rows[s]["blood_per_min"]) for s in seeds]),
                       souls_min=med([f(rows[s]["souls_per_min"]) for s in seeds]),
                       arr_min=med([f(rows[s]["victims_arrived_per_min"]) for s in seeds]),
                       proc_min=med([f(rows[s]["victims_per_min"]) for s in seeds]),
                       lost=med([f(rows[s]["wave_lost_share"]) for s in seeds]),
                       auto=med([f(rows[s]["automation_share"]) for s in seeds]),
                       idle=med([f(rows[s]["machine_idle_share"]) for s in seeds]),
                       loot_per_victim=med([(f(rows[s]["blood_total"]) + f(rows[s]["souls_total"])) / max(1, f(rows[s]["kills"]) + f(rows[s]["spared"])) for s in seeds]))
            # źródła piasku i walut (udział, mediana sum)
            for pref, key in [("sand_added_by_source.", "sand"), ("currency_by_source.blood.", "cb"), ("currency_by_source.souls.", "cs"),
                              ("crystals_inserted_by_kind.", "cry_in"), ("crystals_gained.", "cry_g"), ("years_by_source.", "yrs_src")]:
                acc = collections.Counter()
                for s in seeds:
                    for k, v in rows[s].items():
                        if k.startswith(pref): acc[k[len(pref):]] += f(v)
                rec[key] = {k: round(v / len(seeds), 1) for k, v in acc.most_common() if v}
            rec["cry_unused"] = med([f(rows[s].get("crystals_unused_share", 0)) for s in seeds])
            if (b, var) in L or (b, var.replace("+", "_")) in L:
                lk = L.get((b, var)) or L.get((b, var.replace("+", "_")))
                for x in ["mom_per_min", "dead20", "gap_med", "place_per_min"]:
                    rec[x] = med([r[x] for r in lk])
            out.append(rec)
    return out

def fmt(recs, extra=()):
    cols = ["bot", "var", "n", "life_s", "r_life", "life_cv", "years", "r_years", "years_cv", "won", "r_blood", "r_souls",
            "arr_min", "proc_min", "lost", "auto", "idle", "loot_per_victim", "mom_per_min", "dead20", "place_per_min"] + list(extra)
    lines = ["\t".join(cols)]
    for r in recs:
        lines.append("\t".join(("%.3g" % r[c]) if isinstance(r.get(c), float) else str(r.get(c, "")) for c in cols))
    return "\n".join(lines)

if __name__ == "__main__":
    recs = summarize(sys.argv[1], "--luki" in sys.argv)
    print(fmt(recs))
    if "--src" in sys.argv:
        for r in recs:
            print(r["bot"], r["var"], "SAND", r["sand"], "\n   CB", r["cb"], "\n   CS", r["cs"], "\n   CRY", r["cry_g"], r["cry_in"], r["cry_unused"], "\n   YRS", r["yrs_src"])
