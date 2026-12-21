#!/usr/bin/env python3
"""Sweep wagi wilda na automacie 3x3 (Analityk). Uruchamia tools/sim/reel_wild_probe.gd (prawdziwa logika
ReelSystem/ReelWild w Godot headless) dla wariantow nadpisan x seedow, sumuje agregaty i liczy RTP.

python3 tools/sim/reel_wild_sweep.py --spins 50000 --seeds 1,2,3,4 --jobs 3 --out sim/wyniki/<data>-reel-wild
Wariant = nazwa + lista nadpisan (sciezka balance.json = wartosc JSON). Python niczego nie losuje ani nie liczy regul.

Jednostka wartosci "pkt": 1 Krew = 1 Dusza = 1 s piasku; Ocalony = reels.survivor.souls_value Dusz; schemat z bonusu
= fallback (60 Krwi). W danych gry nie ma kursu walut - pkt to umowna wspolna miara, wnioski opieraj na zmianie %.
"""
import argparse
import json
import os
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

VARIANTS = {
    "wild_0": {"reels.symbols.wild.weight": 0},
    "wild_0.2": {"reels.symbols.wild.weight": 0.2},
    "wild_0.4": {"reels.symbols.wild.weight": 0.4},
    "wild_0.8": {},
    "wild_1.2": {"reels.symbols.wild.weight": 1.2},
    "wild_1.6": {"reels.symbols.wild.weight": 1.6},
    "wild_0.8_allwild_none": {"reels.wild.all_wild_sym": ""},
    "wild_0.8_except_seal_surv": {"reels.wild.except": ["seal", "survivor"]},
    "wild_0.8_huge3": {"reels.tier_huge_lines": 3},
    "wild_0_huge3": {"reels.symbols.wild.weight": 0, "reels.tier_huge_lines": 3},
}


def run_one(variant, ovr, seed, spins):
    cmd = ["godot", "--headless", "--path", ROOT, "-s", "tools/sim/reel_wild_probe.gd", "--",
           f"--seed={seed}", f"--spins={spins}"]
    for k, v in ovr.items():
        cmd.append(f"--override={k}={json.dumps(v)}")
    p = subprocess.run(cmd, capture_output=True, text=True, cwd=ROOT)
    line = [l for l in p.stdout.strip().splitlines() if l.startswith("{")]
    if p.returncode != 0 or not line:
        raise RuntimeError(f"{variant} seed {seed}: kod {p.returncode}\n{p.stderr[-2000:]}")
    return variant, seed, json.loads(line[-1])


def quant(hist, q, only_pos=False):
    items = sorted((float(k), c) for k, c in hist.items() if (not only_pos or float(k) > 0))
    n = sum(c for _, c in items)
    if n == 0:
        return 0.0
    tgt = q * (n - 1)
    cum = 0
    for v, c in items:
        cum += c
        if cum - 1 >= tgt:
            return v
    return items[-1][0]


def summarize(runs):
    acc, hist, syml = {}, {}, {}
    per_seed = []
    for r in runs:
        a = r["acc"]
        for k, v in a.items():
            acc[k] = acc.get(k, 0) + v
        for k, v in r["hist"].items():
            hist[k] = hist.get(k, 0) + v
        for k, v in r["sym_lines"].items():
            syml[k] = syml.get(k, 0) + v
        per_seed.append(seed_rtp(r))
    r0 = runs[0]
    cost, sv, fb = r0["cost_sand"], r0["surv_val"], r0["schem_fb"]
    n = acc["spins"]
    base_pts = acc["blood"] + acc["souls"] + acc["sand"] + acc["survivors"] * sv
    bonus_pts = acc["bonus_blood"] + acc["bonus_souls"] + acc["bonus_sand"] + acc["bonus_schem"] * fb
    total = base_pts + bonus_pts
    wsum = sum(r0["weights"])
    wi = r0["ids"].index("wild") if "wild" in r0["ids"] else -1
    return {
        "spins": n,
        "seeds": [r["seed"] for r in runs],
        "wild_cell_share": (r0["weights"][wi] / wsum) if wi >= 0 else 0.0,
        "rtp_pts": total / (n * cost),
        "rtp_pts_seed_min": min(per_seed), "rtp_pts_seed_max": max(per_seed),
        "rtp_pts_lines": base_pts / (n * cost),
        "rtp_pts_bonus": bonus_pts / (n * cost),
        "rtp_sand": (acc["sand"] + acc["bonus_sand"]) / (n * cost),
        "blood_per_spin": (acc["blood"] + acc["bonus_blood"]) / n,
        "souls_per_spin": (acc["souls"] + acc["bonus_souls"]) / n,
        "sand_per_spin": (acc["sand"] + acc["bonus_sand"]) / n,
        "survivors_per_100": 100 * acc["survivors"] / n,
        "schematics_per_1000": 1000 * acc["bonus_schem"] / n,
        "hit_any": acc["hit_any"] / n,
        "hit_line": acc["hit_line"] / n,
        "hit_line_needs_wild": acc["hit_line_needs_wild"] / n,
        "multi_line": acc["multi_line"] / n,
        "scatter": acc["scatter"] / n,
        "scatter_with_wild_share": acc["scatter_with_wild"] / acc["scatter"] if acc["scatter"] else 0.0,
        "bonus_trig": acc["bonus_trig"] / n,
        "bonus_trig_wild_share": acc["bonus_trig_wild"] / acc["bonus_trig"] if acc["bonus_trig"] else 0.0,
        "bonus_jackpots_per_1e5": 1e5 * acc["bonus_jackpots"] / n,
        "spins_with_wild": acc["spins_with_wild"] / n,
        "lines_per_spin": acc["lines"] / n,
        "lines_wild_share": acc["lines_wild"] / acc["lines"] if acc["lines"] else 0.0,
        "val_lines_wild_share": acc["val_lines_wild"] / acc["val_lines"] if acc["val_lines"] else 0.0,
        "lines_all_wild_per_1e5": 1e5 * acc["lines_all_wild"] / n,
        "val_all_wild_share_of_total": acc["val_lines_all_wild"] / total if total else 0.0,
        "spin_val_median": quant(hist, 0.5),
        "spin_val_p95": quant(hist, 0.95),
        "spin_val_p99": quant(hist, 0.99),
        "spin_val_max": max(float(k) for k in hist),
        "win_val_median": quant(hist, 0.5, True),
        "win_val_p95": quant(hist, 0.95, True),
        "win_val_p99": quant(hist, 0.99, True),
        "sym_lines_per_1000": {k: round(1000 * v / n, 2) for k, v in sorted(syml.items())},
    }


def seed_rtp(r):
    a, cost = r["acc"], r["cost_sand"]
    pts = (a["blood"] + a["souls"] + a["sand"] + a["survivors"] * r["surv_val"] + a["bonus_blood"]
           + a["bonus_souls"] + a["bonus_sand"] + a["bonus_schem"] * r["schem_fb"])
    return pts / (a["spins"] * cost)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--spins", type=int, default=50000)
    ap.add_argument("--seeds", default="1,2,3,4")
    ap.add_argument("--jobs", type=int, default=3)
    ap.add_argument("--variants", default=",".join(VARIANTS))
    ap.add_argument("--out", default="")
    args = ap.parse_args()
    seeds = [int(s) for s in args.seeds.split(",")]
    names = args.variants.split(",")
    jobs = [(v, VARIANTS[v], s, args.spins) for v in names for s in seeds]
    t0 = time.time()
    res = {}
    with ThreadPoolExecutor(max_workers=args.jobs) as ex:
        for i, (v, s, d) in enumerate(ex.map(lambda j: run_one(*j), jobs)):
            res.setdefault(v, []).append(d)
            print(f"[{i + 1}/{len(jobs)}] {v} seed {s} {time.time() - t0:.0f}s", file=sys.stderr)
    out = {v: summarize(res[v]) for v in names}
    for v in names:
        out[v]["overrides"] = VARIANTS[v]
    meta = {"spins_per_seed": args.spins, "seeds": seeds, "elapsed_s": round(time.time() - t0, 1),
            "commit": subprocess.run(["git", "rev-parse", "--short", "HEAD"], capture_output=True, text=True,
                                     cwd=ROOT).stdout.strip()}
    doc = {"meta": meta, "variants": out}
    if args.out:
        os.makedirs(os.path.join(ROOT, args.out), exist_ok=True)
        with open(os.path.join(ROOT, args.out, "wynik.json"), "w") as f:
            json.dump(doc, f, indent=1, ensure_ascii=False)
    print(json.dumps(doc, indent=1, ensure_ascii=False))


if __name__ == "__main__":
    main()
