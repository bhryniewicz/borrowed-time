#!/usr/bin/env python3
"""Porównanie wariantów (te same seedy) – compare.py"""
import json, glob, os, collections, statistics as stt
from analyze import q, mi, mf, cat, SKIP

S = os.path.dirname(os.path.abspath(__file__))
SEEDS = [101, 102, 103, 104]


def get(bot, variant, seed):
    if variant == "bot":
        for b in ("A", "A_old"):
            p = os.path.join(S, "runs", b, "%s-nowe-%d.json" % (bot, seed))
            if os.path.exists(p):
                return json.load(open(p))
        return None
    for b in ("B", "D", "E", "F"):
        p = os.path.join(S, "runs", b, "%s-%s-%d.json" % (bot, variant, seed))
        if os.path.exists(p):
            return json.load(open(p))
    return None


def metr(d):
    L = d["life"]
    ev = d["events"]
    T = float(L["seconds"])
    acts = [a for a in ev.get("act", []) if a[2] and a[1] not in SKIP and a[0] > 0 and cat(a[1]) != "klik"]
    manual = [a for a in acts if a[1] != "place_victim" and a[1] != "pull_lever"]
    pl = ev.get("placed", [])
    reels = ev.get("reels", [])
    spins = len(reels)
    cost = sum((r[1] or {}).get("sand", 0) for r in reels if isinstance(r[1], dict))
    win_b = sum((r[2] or {}).get("blood", 0) for r in reels if isinstance(r[2], dict))
    win_s = sum((r[2] or {}).get("souls", 0) for r in reels if isinstance(r[2], dict))
    win_t = sum((r[2] or {}).get("sand", 0) for r in reels if isinstance(r[2], dict))
    bonus = len(ev.get("reels_bonus_spun", []))
    return {"T": T, "blood": L.get("blood_total") or 0, "souls": L.get("souls_total") or 0,
            "victims": L.get("victims_processed") or 0, "scars": L.get("scars_gained") or 0,
            "pl_player": sum(1 for p in pl if p[1] == "player"), "pl_helper": sum(1 for p in pl if p[1] != "player"),
            "dec_min": len(manual) / T * 60, "spins": spins, "spin_cost": cost, "win_b": win_b, "win_s": win_s,
            "win_t": win_t, "bonus": bonus, "years": L.get("years") or 0}


def main():
    print("| bot | wariant | n | życie s (med [IQR]) | Δ życia vs bot (med par) | Krew | Dusze | ofiar przerobionych | Blizny | kładzie gracz/pom. | decyzji/min poza kładzeniem | spinów | piasek na spiny s | wygrana Krew/Dusze/piasek |")
    print("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
    for bot in ("bloody", "soulful", "balanced"):
        base = {s: get(bot, "bot", s) for s in SEEDS}
        for v in ("bot", "autovalue", "autorandom", "reels", "autoreels", "reelsx8", "autoreelsx8", "offer180"):
            M = []
            dT = []
            for s in SEEDS:
                d = get(bot, v, s)
                if d is None:
                    continue
                m = metr(d)
                M.append(m)
                if base[s] is not None:
                    dT.append(m["T"] / metr(base[s])["T"] - 1)
            if not M:
                continue
            md = lambda k: stt.median([m[k] for m in M])
            print("| %s | %s | %d | %s | %s | %.0f | %.0f | %.0f | %.0f | %.0f/%.0f | %.1f | %.0f | %.0f | %.0f/%.0f/%.0f |" % (
                bot, v, len(M), mi([m["T"] for m in M]),
                ("%+.0f%% [%+.0f…%+.0f]" % (100 * stt.median(dT), 100 * min(dT), 100 * max(dT))) if dT else "-",
                md("blood"), md("souls"), md("victims"), md("scars"), md("pl_player"), md("pl_helper"), md("dec_min"),
                md("spins"), md("spin_cost"), md("win_b"), md("win_s"), md("win_t")))


if __name__ == "__main__":
    main()
