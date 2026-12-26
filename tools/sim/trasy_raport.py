#!/usr/bin/env python3
"""Tabele z wynikow tools/sim/trasy.py: warianty, porownania parami (te same seedy), sale wg szablonu, druki.

python3 tools/sim/trasy_raport.py KATALOG_RAW [--json wynik.json]
"""
import argparse
import collections
import json
import statistics as st
from pathlib import Path


def med(v):
    v = [x for x in v if x is not None]
    return st.median(v) if v else float("nan")


def quart(v):
    v = sorted(v)
    if len(v) < 4:
        return (v[0], v[-1]) if v else (float("nan"), float("nan"))
    q = st.quantiles(v, n=4)
    return q[0], q[2]


def mean(v):
    v = list(v)
    return st.mean(v) if v else 0.0


def clock_left(r):
    """Zapas zegara na koniec; przegrana z zegara = 0."""
    return r["sand_left_s"]


def pre_boss(r):
    """Zegar pietra w chwili wejscia do bossa glownego (przed nadpisaniem zegarem bossa)."""
    return next((x["sand_from"] for x in r["rooms"] if x["kind"] == "main"), None)


def arm_row(g):
    reasons = collections.Counter(r["reason"] for r in g)
    floors = collections.Counter("W" if r["won"] else str(r["depth"]) for r in g)
    t = [r["time_s"] for r in g]
    left1 = [f["left_s"] for r in g for f in r["floors"] if f["depth"] == 1 and f["left_s"] is not None]
    left2 = [f["left_s"] for r in g for f in r["floors"] if f["depth"] == 2 and f["left_s"] is not None]
    end = [clock_left(r) for r in g if r["won"]]
    return {
        "n": len(g), "wygrane": sum(r["won"] for r in g), "powody": dict(reasons), "koniec_na_pietrze": dict(floors),
        "pietra_sr": mean(r["depth"] if not r["won"] else 3 for r in g),
        "sale_sr": mean(r["waves_done"] for r in g),
        "czas_med": med(t), "czas_iqr": quart(t),
        "zapas_p1": med(left1), "zapas_p2": med(left2), "zapas_koniec": med(end),
        "zapas_przed_bossem": med(pre_boss(r) for r in g),
        "zapas_koniec_iqr": quart(end), "zapas_min": min(end) if end else None,
        "krew_sr": mean(r["earn"].get("blood", 0) for r in g),
        "dusze_sr": mean(r["earn"].get("souls", 0) for r in g),
        "zawory_sr": mean(r["earn"].get("scrap", 0) for r in g),
        "krew_zostaje": mean(r["left"].get("blood", 0) for r in g),
        "dusze_zostaje": mean(r["left"].get("souls", 0) for r in g),
        "maszyny_sr": mean(r["machines"] for r in g),
        "dmg_sr": mean(r["machine_dmg"] for r in g), "zepsute_sr": mean(r["broken"] for r in g),
        "kontrole_sr": mean(r["visits"] for r in g), "druki_sr": mean(len(r["deals"]) for r in g),
        "uniewaznione_sr": mean(sum(d["voided"] for d in r["deals"]) for r in g),
        "krecenia_sr": mean(r["levers"] for r in g),
    }


def paired(base, arm):
    """Roznice parami po (bot, seed)."""
    keys = sorted(set(base) & set(arm))
    out = {"n": len(keys)}
    if not keys:
        return out
    out["wygrane_base"] = sum(base[k]["won"] for k in keys)
    out["wygrane_arm"] = sum(arm[k]["won"] for k in keys)
    out["tylko_base_wygral"] = sum(base[k]["won"] and not arm[k]["won"] for k in keys)
    out["tylko_arm_wygral"] = sum(arm[k]["won"] and not base[k]["won"] for k in keys)
    both = [k for k in keys if base[k]["won"] and arm[k]["won"]]
    reached = [k for k in keys if pre_boss(base[k]) is not None and pre_boss(arm[k]) is not None]
    for name, fn, sel in (
            ("przed_bossem_s", pre_boss, reached),
            ("czas_s", lambda r: r["time_s"], both), ("zapas_s", clock_left, both),
            ("zapas_wszyscy_s", clock_left, keys), ("krew", lambda r: r["earn"].get("blood", 0), keys),
            ("dmg", lambda r: r["machine_dmg"], both), ("zepsute", lambda r: r["broken"], keys),
            ("kontrole", lambda r: r["visits"], keys), ("sale", lambda r: r["waves_done"], keys),
            ("maszyny", lambda r: r["machines"], keys)):
        d = [fn(arm[k]) - fn(base[k]) for k in sel]
        if d:
            out[name] = (round(mean(d), 1), round(1.96 * st.pstdev(d) / len(d) ** 0.5, 1), med(d))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("raw", type=Path)
    ap.add_argument("--json", type=Path)
    a = ap.parse_args()
    rows = [json.loads(p.read_text()) for p in sorted(a.raw.glob("*__*__*.json"))]
    arms = collections.defaultdict(dict)
    for r in rows:
        arms[(r["variant"], r["bot"])][r["seed"]] = r
    out = {"biegi": len(rows), "bledy_skryptu": sum(r["script_errors"] for r in rows), "warianty": {}, "parami": {}}
    for (v, b), g in sorted(arms.items()):
        row = arm_row(list(g.values()))
        out["warianty"]["%s|%s" % (v, b)] = row
        print(v, b, json.dumps({k: (round(x, 1) if isinstance(x, float) else x) for k, x in row.items()}))
    print("\n=== parami vs nigdy (ten sam bot i seed): srednia, +-95%, mediana ===")
    for (v, b), g in sorted(arms.items()):
        ref = "ciasno_nigdy" if v.startswith("ciasno_") else "nigdy"
        if v == ref or (ref, b) not in arms:
            continue
        p = paired(arms[(ref, b)], g)
        out["parami"]["%s|%s" % (v, b)] = p
        print(v, b, json.dumps(p))

    print("\n=== sale (wariant nigdy) wg pietra i szablonu ===")
    rooms = collections.defaultdict(list)
    for r in rows:
        if r["variant"] == "nigdy":
            for x in r["rooms"]:
                rooms[(x["depth"], x["template"] or x["kind"])].append(x)
    out["sale"] = {}
    for k, g in sorted(rooms.items()):
        s = {"n": len(g), "stwory_med": med(x["count"] for x in g), "czas_med": med(x["time_s"] for x in g),
             "dmg_sr": round(mean(x["dmg"] for x in g), 1), "zepsute_sr": round(mean(x["broken"] for x in g), 3),
             "niedokonczone": sum(x["time_s"] is None for x in g)}
        out["sale"]["p%d_%s" % k] = s
        print(k, s)

    print("\n=== przegrane: gdzie ===")
    for r in rows:
        if not r["won"]:
            last = r["rooms"][-1] if r["rooms"] else {}
            print(r["variant"], r["bot"], r["seed"], r["reason"], "p%d" % r["depth"], r["phase_end"],
                  "sala %d/%d" % (r["wave_end"], r["waves_end"]), last.get("kind"), last.get("template"),
                  last.get("count"), "druki", [d["id"] for d in r["deals"]], "dekrety", r["decrees"])

    print("\n=== druki: podpisane / pokazane (nimb, siarka, wszystko) ===")
    acc, seen, voided = collections.Counter(), collections.Counter(), collections.Counter()
    for r in rows:
        if r["variant"] in ("nimb", "siarka", "wszystko"):
            acc.update(d["id"] for d in r["deals"])
            voided.update(d["id"] for d in r["deals"] if d["voided"])
            seen.update(r["offers_seen"])
    out["druki"] = {k: {"pokazany": seen[k], "podpisany": acc[k], "uniewazniony": voided[k]} for k in seen}
    print(out["druki"])
    print("\n=== sam_<druk>: ile podpisow, kiedy, ile uniewaznien ===")
    for (v, b), g in sorted(arms.items()):
        if v.startswith("sam_"):
            d = [x for r in g.values() for x in r["deals"]]
            print(v, "biegi z podpisem", sum(bool(r["deals"]) for r in g.values()), "/", len(g), "pietro",
                  dict(collections.Counter(x["depth"] for x in d)), "uniewaznione", sum(x["voided"] for x in d),
                  "zrodla sand", round(mean(sum(s for k, s in r["sand_out"].items() if k.startswith("deal:"))
                                            for r in g.values()), 1))

    print("\n=== dekrety kontrolera (wszystkie biegi) ===")
    print(collections.Counter(x for r in rows for x in r["decrees"]))
    print("\n=== losowa trasa (nigdy, 3 pietra): cechy a wynik ===")
    for b in ("zrownowazony", "budowniczy", "hazardzista", "nowicjusz"):
        g = list(arms.get(("nigdy", b), {}).values())
        if not g:
            continue
        tot = [sum(sum(p["counts"]) for p in r["routes"]) for r in g]
        t = [r["time_s"] for r in g]
        if len(set(tot)) > 1 and len(g) > 2:
            print(b, "stwory", min(tot), med(tot), max(tot), "corr(stwory,czas)=%.2f" % st.correlation(tot, t),
                  "czas", min(t), med(t), max(t),
                  "clock p1", min(f["clock_s"] for r in g for f in r["floors"]),
                  max(f["clock_s"] for r in g for f in r["floors"]))
            fl = [(f["len_s"], f["left_s"], f["clock_s"], f["depth"]) for r in g for f in r["floors"]]
            for d in (1, 2, 3):
                lens = [x[0] for x in fl if x[3] == d and x[0]]
                if lens:
                    print("   pietro", d, "dlugosc", round(min(lens)), round(med(lens)), round(max(lens)),
                          "zapas przy zejsciu", med(x[1] for x in fl if x[3] == d))
    print("\n=== zrodla walut i piasku (nigdy + wszystko, srednio na bieg) ===")
    for v in ("nigdy", "wszystko"):
        g = [r for r in rows if r["variant"] == v and r["bot"] == "zrownowazony"]
        if not g:
            continue
        c, s = collections.Counter(), collections.Counter()
        for r in g:
            c.update(r["by_src"])
            s.update(r["sand_out"])
        print(v, {k: round(x / len(g)) for k, x in sorted(c.items())})
        print(v, "sand_out", {k: round(x / len(g)) for k, x in s.most_common(10)})
    if a.json:
        a.json.write_text(json.dumps(out, ensure_ascii=False, indent=1, default=str))


if __name__ == "__main__":
    main()
