#!/usr/bin/env python3
"""Analiza partii sondy. analyze.py <partia> [--group regex]"""
import json, glob, os, sys, re, collections, statistics as stt

S = os.path.dirname(os.path.abspath(__file__))

CAT = {
    "place_victim": "kladzenie",
    "buy_counter": "lada", "hire": "lada",
    "build_machine": "budowa", "dismantle": "budowa", "build_room": "budowa", "buy_schematic": "budowa",
    "pick_offer": "budowa", "decline_offer": "budowa", "reroll_offer": "budowa", "insert_crystal": "budowa",
    "buy_upgrade": "drzewko",
    "buy_envelope": "koperty", "take_envelope": "klik", "tear_envelope": "klik", "reveal_all": "klik",
    "sign_fine_print": "koperty", "refuse_fine_print": "koperty", "play_card": "koperty", "burn_card": "koperty",
    "reveal_card": "klik", "close_envelope": "klik",
    "survivor_choir": "ocaleni", "survivor_alembic": "ocaleni", "survivor_recruit": "ocaleni",
    "alembic_collect": "ocaleni", "alembic_insert": "ocaleni", "alembic_buy_cauldron": "ocaleni",
    "choir_buy_seat": "ocaleni", "choir_recruit": "ocaleni", "reels_survivor_pick": "ocaleni",
    "helper_assign": "pomocnicy", "helper_unassign": "pomocnicy", "helper_dismiss": "pomocnicy",
    "trophy_burn": "trofea", "trophy_hang": "trofea", "buy_hook": "trofea", "trophy_unhang_burn": "trofea",
    "pay_tribute": "lata/danina", "use_last_chance": "lata/danina", "pick_shackle": "lata/danina",
    "seal_stage": "lata/danina", "break_shackle": "lata/danina",
    "pull_lever": "automat",
}
SKIP = {"begin_life", "buy_perk", "continue_unlock", "noop", "dismiss_speech", "next_life", "tutorial_next"}
# akcje "zawsze dostępne", które nie są decyzją (zarządzanie / kara)
NOT_MEANINGFUL = {"sacrifice", "trophy_unhang_burn", "helper_dismiss", "helper_unassign", "dismantle",
                  "pull_lever"}
TIME_ITEMS = {"credit_hour", "discount", "seal", "break_shackle", "last_chance", "soul_wick", "hour_vial"}
PURCHASE = {"buy_counter", "build_machine", "buy_schematic", "buy_upgrade", "buy_envelope", "buy_hook",
            "choir_buy_seat", "alembic_buy_cauldron", "build_room"}


def cat(i):
    if i in CAT:
        return CAT[i]
    for p, c in (("shackle", "lata/danina"), ("seal", "lata/danina"), ("tribute", "lata/danina"),
                 ("envelope", "koperty"), ("card", "koperty"), ("trough", "inne")):
        if p in i:
            return c
    return "inne:" + i


def q(xs, p):
    xs = sorted(xs)
    if not xs:
        return float("nan")
    k = (len(xs) - 1) * p
    f = int(k)
    c = min(f + 1, len(xs) - 1)
    return xs[f] + (xs[c] - xs[f]) * (k - f)


def mi(xs):
    return "%.0f [%.0f–%.0f]" % (q(xs, .5), q(xs, .25), q(xs, .75)) if xs else "-"


def mf(xs, d=2):
    fmt = "%%.%df [%%.%df–%%.%df]" % (d, d, d)
    return fmt % (q(xs, .5), q(xs, .25), q(xs, .75)) if xs else "-"


def load(batch):
    out = []
    for f in sorted(glob.glob(os.path.join(S, "runs", batch, "*.json"))):
        d = json.load(open(f))
        out.append(d)
    return out


def per_life(d):
    L = d["life"]
    T = float(L.get("seconds") or L.get("time_s") or (d["samples"][-1]["s"] if d["samples"] else 0))
    ev = d["events"]
    acts_all = [a for a in ev.get("act", []) if a[2] and a[1] not in SKIP and a[0] > 0]
    acts = [a for a in acts_all if cat(a[1]) != "klik"]
    c = collections.Counter(cat(a[1]) for a in acts_all)
    placed = ev.get("placed", [])
    by = collections.Counter(p[1] for p in placed)
    # sekundy z próbki
    sm = d["samples"]
    n = len(sm)
    place_av = sum(1 for s in sm if s["pl"])
    place_real = sum(1 for s in sm if any(p[0] >= 2 for p in s["pl"]))
    place_valdiff = sum(1 for s in sm if any(p[1] >= 2 and p[3] > p[2] * 1.2 for p in s["pl"]))
    buy_av = sum(1 for s in sm if any(k in PURCHASE and k != "buy_counter" for k in s["ids"]) or any(c not in TIME_ITEMS for c in s.get("ci", [])))
    buy_multi = sum(1 for s in sm if len([k for k in s["ids"] if k in PURCHASE and k != "buy_counter"]) + len([c for c in s.get("ci", []) if c not in TIME_ITEMS]) >= 2)
    nopt = [sum(v for k, v in s["ids"].items() if k in PURCHASE and k != "buy_counter") + len([c for c in s.get("ci", []) if c not in TIME_ITEMS]) for s in sm]
    meaningful = sum(1 for s in sm if s["pl"] or any(k not in NOT_MEANINGFUL and k not in PURCHASE for k in s["ids"]) or any(k in PURCHASE and k != "buy_counter" for k in s["ids"]) or any(c not in TIME_ITEMS for c in s.get("ci", [])))
    only_place = sum(1 for s in sm if s["pl"] and not any(k in PURCHASE for k in s["ids"]))
    # bezczynność bota: sekundy bez żadnej akcji bota (poza auto) w oknie [s, s+1)
    act_secs = set(int(a[0]) for a in acts)
    idle_bot = sum(1 for s in sm if int(s["s"]) not in act_secs and int(s["s"]) - 1 not in act_secs)
    gaps = []
    ts = sorted(set(a[0] for a in acts))
    for a, b in zip(ts, ts[1:]):
        gaps.append(b - a)
    if ts:
        gaps.append(T - ts[-1])
    return {
        "T": T, "acts": len(acts), "cat": c, "placed_player": by.get("player", 0),
        "placed_helper": sum(v for k, v in by.items() if k != "player"), "n": n,
        "place_av": place_av / max(n, 1), "place_real": place_real / max(n, 1),
        "place_valdiff": place_valdiff / max(n, 1),
        "buy_av": buy_av / max(n, 1), "buy_multi": buy_multi / max(n, 1), "meaningful": meaningful / max(n, 1),
        "nopt": q(nopt, .5) if nopt else 0,
        "only_place": only_place / max(n, 1), "idle_bot": idle_bot / max(n, 1),
        "gap_max": max(gaps) if gaps else T, "gap_p90": q(gaps, .9) if gaps else T,
        "gaps_ge10": sum(g for g in gaps if g >= 10) / max(T, 1),
    }


def group_of(d):
    name = d["job"]["name"]
    return name.rsplit("-", 1)[0]


def main():
    batch = sys.argv[1]
    runs = load(batch)
    groups = collections.defaultdict(list)
    for d in runs:
        groups[group_of(d)].append(per_life(d))
    cats = ["kladzenie", "ocaleni", "pomocnicy", "lada", "budowa", "drzewko", "koperty", "trofea", "lata/danina",
            "automat"]
    print("## 1. Akcje gracza (bota) na minutę, mediana [IQR]")
    print("| grupa | n | życie s | akcji/min | " + " | ".join(cats) + " | % kładzenie | ofiar: gracz / pomocnik |")
    print("|" + "---|" * (len(cats) + 6))
    for g, ls in groups.items():
        row = [g, str(len(ls)), mi([l["T"] for l in ls]), mf([l["acts"] / l["T"] * 60 for l in ls], 1)]
        for c in cats:
            row.append("%.2f" % stt.median([l["cat"].get(c, 0) / l["T"] * 60 for l in ls]))
        row.append("%.0f%%" % (100 * stt.median([l["cat"].get("kladzenie", 0) / max(l["acts"], 1) for l in ls])))
        row.append("%.0f / %.0f" % (stt.median([l["placed_player"] for l in ls]), stt.median([l["placed_helper"] for l in ls])))
        print("| " + " | ".join(row) + " |")
    print()
    print("## 2. Sekundy życia (próbka co 1 s), mediana udziału")
    print("| grupa | kładzenie możliwe | ≥2 rodziny dla ofiary | ≥2 Maszyny o różnej wartości (>20%) | zakup możliwy | ≥2 zakupy możliwe | opcji zakupu naraz | coś sensownego | bot nic nie robi (±1 s) | luki ≥10 s (% życia) | max luka s |")
    print("|---|---|---|---|---|---|---|---|---|---|---|")
    for g, ls in groups.items():
        f = lambda k: "%.0f%%" % (100 * stt.median([l[k] for l in ls]))
        print("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % (
            g, f("place_av"), f("place_real"), f("place_valdiff"), f("buy_av"), f("buy_multi"), mi([l["nopt"] for l in ls]), f("meaningful"),
            f("idle_bot"), f("gaps_ge10"), mi([l["gap_max"] for l in ls])))


if __name__ == "__main__":
    main()
