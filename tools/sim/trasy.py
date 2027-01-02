#!/usr/bin/env python3
"""Losowe trasy i oferty obcych firm: warianty x boty x seedy na prawdziwej logice (tools/sim/trasy_runner.gd).

python3 tools/sim/trasy.py --plan sim/scenariusze/trasy_oferty.json --gra KOPIA_GRY --out KATALOG --etap A [--procesy 4]
Plan: {"etapy": {"A": [{"nazwa", "boty": [...], "seedy": "1000-1029", "override": [...], "nadpisania": {...},
"param": {...}, "patch": {...}}]}}. Wynik: OUT/<nazwa>__<bot>__<seed>.json (dziennik kasowany po policzeniu).
Istniejacy wynik jest pomijany (mozna wznawiac).
"""
import argparse
import collections
import json
import os
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

TICKS = 20.0


def metrics(log: Path, summary: dict) -> dict:
    life = summary["lives"][0]
    m = {"won": life["reason"] == "level_closed", "reason": life["reason"], "time_s": life["life_time_s"],
         "depth": life["phase"]["depth"], "phase_end": life["phase"]["phase"], "wave_end": life["phase"]["wave"],
         "waves_end": life["phase"]["waves"], "bosses": life["phase"]["bosses"],
         "sand_left_s": life["phase"]["sand_left_s"], "machines": life["machines_built"],
         "scars": life.get("scars_gained")}
    earn, spent = collections.Counter(), collections.Counter()
    by_src = collections.Counter()
    bal = collections.Counter()
    sand_out, sand_in = collections.Counter(), collections.Counter()
    rooms, floors, routes, deals, decrees = [], [], [], [], []
    visits = waves_done = machine_dmg = broken = repairs = levers = pulls = doors_seen = declined = 0
    offers_seen = collections.Counter()
    room = None
    for line in log.open():
        e = json.loads(line)
        n, p, now = e["e"], e["p"], e["t"] / TICKS
        if n == "currency_changed":
            cur, d = p["currency"], p["delta"]
            (earn if d > 0 else spent)[cur] += abs(d)
            by_src["%s:%s:%s" % (cur, "+" if d > 0 else "-", p["source"].split(":")[0])] += abs(d)
            bal[cur] = p["total"]
        elif n == "sand_removed":
            sand_out[p["source"]] += p["amount_s"]
        elif n == "sand_added":
            sand_in[p["source"]] += p["amount_s"]
        elif n == "floor_generated":
            routes.append({k: p[k] for k in ("depth", "waves", "battles", "mini", "shops", "events", "templates",
                                             "counts")})
        elif n == "floor_entered":
            floors.append({"depth": p["depth"], "from": now, "clock_s": p["time_s"], "left_s": None, "len_s": None})
        elif n == "floor_descended":
            floors[-1].update(left_s=p["left_s"], len_s=now - floors[-1]["from"])
        elif n == "wave_started":
            room = {"depth": p["depth"], "wave": p["wave"], "kind": p["boss"] or "wave", "template": p["template"],
                    "count": p["count"], "from": now, "time_s": None, "dmg": 0, "broken": 0,
                    "sand_from": e["sand"] / TICKS}
            rooms.append(room)
        elif n == "machine_hit":
            machine_dmg += p["damage"]
            if room is not None:
                room["dmg"] += p["damage"]
        elif n == "machine_broken":
            broken += 1
            if room is not None:
                room["broken"] += 1
        elif n == "machine_repaired":
            repairs += p.get("by") != "spell"
        elif n == "wave_cleared":
            waves_done += 1
            if room is not None:
                room["time_s"] = p["time_s"]
        elif n == "reels_spun":
            levers += 1
        elif n == "battle_reels_spun":
            pulls += 1
        elif n == "controller_visit":
            visits += 1
        elif n == "shackle_picked":
            decrees.append(p["shackle"])
        elif n == "side_deal_offered":
            doors_seen += 1  # przystanek firmy (dawniej drzwi): nazwa pola zostaje dla starych zestawień
            offers_seen.update(p["offers"])
        elif n == "side_deal_accepted":
            deals.append({"id": p["id"], "firm": p["firm"], "depth": p["depth"], "at_s": now, "voided": False})
        elif n == "side_deal_declined":
            declined += 1
        elif n == "side_deal_voided":
            for d in deals:
                if d["id"] == p["id"]:
                    d["voided"] = True
    if floors and floors[-1]["len_s"] is None:
        floors[-1]["len_s"] = life["life_time_s"] - floors[-1]["from"]
    m.update(earn=dict(earn), spent=dict(spent), left=dict(bal), by_src=dict(by_src), sand_out=dict(sand_out),
             sand_in=dict(sand_in), rooms=rooms, floors=floors, routes=routes, deals=deals, decrees=decrees,
             visits=visits, waves_done=waves_done, machine_dmg=machine_dmg, broken=broken, repairs=repairs,
             levers=levers, pulls=pulls, doors_seen=doors_seen, offers_seen=dict(offers_seen), declined=declined)
    return m


def play(job: tuple) -> bool:
    game, out, arm, bot, seed = job
    name = "%s__%s__%d" % (arm["nazwa"], bot, seed)
    result = out / (name + ".json")
    if result.exists():
        return True
    log = out / (name + ".jsonl")
    home = out / "home" / name
    home.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ, HOME=str(home))
    if arm.get("param"):
        env["BT_BOT_PARAMS"] = json.dumps(arm["param"])
    if arm.get("patch"):
        env["BT_SIM_PATCH"] = json.dumps(arm["patch"])
    cmd = ["godot", "--headless", "--path", str(game), "-s", "tools/sim/trasy_runner.gd", "--", "--sim",
           "--seed=%d" % seed, "--lives=1", "--circle=1", "--bot=" + bot, "--max-ticks=120000",
           "--log-events=%s" % log] + ["--override=" + o for o in arm.get("override", [])]
    if arm.get("nadpisania"):
        over = out / ("over_%s.json" % arm["nazwa"])
        over.write_text(json.dumps(arm["nadpisania"]))
        cmd.append("--overrides=%s" % over)
    try:
        run = subprocess.run(cmd, env=env, capture_output=True, text=True, stdin=subprocess.DEVNULL, timeout=600)
        errors = [x for x in run.stderr.splitlines() if "SCRIPT ERROR" in x or "UWAGA" in x]
        if run.returncode or errors:
            print("BLAD", name, run.returncode, errors[:2], run.stderr[-300:], flush=True)
        if run.returncode:
            return False
        data = metrics(log, json.loads(run.stdout.strip().splitlines()[-1]))
        data.update(variant=arm["nazwa"], bot=bot, seed=seed, script_errors=len(errors))
        result.write_text(json.dumps(data))
        return True
    except Exception as exc:  # noqa: BLE001 - jeden bieg nie zatrzymuje serii
        print("BLAD", name, repr(exc), flush=True)
        return False
    finally:
        log.unlink(missing_ok=True)
        shutil.rmtree(home, ignore_errors=True)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--plan", type=Path, required=True)
    ap.add_argument("--gra", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--etap", required=True, help="nazwy etapow po przecinku")
    ap.add_argument("--procesy", type=int, default=4)
    a = ap.parse_args()
    a.out.mkdir(parents=True, exist_ok=True)
    plan = json.loads(a.plan.read_text())
    jobs = []
    for stage in a.etap.split(","):
        arms = plan["etapy"][stage]
        first, last = (int(x) for x in plan["seedy"].split("-"))
        for seed in range(first, last + 1):
            for arm in arms:
                for bot in arm["boty"]:
                    jobs.append((a.gra.resolve(), a.out.resolve(), arm, bot, seed))
    bad = 0
    with ThreadPoolExecutor(max(1, min(8, a.procesy))) as pool:
        for i, ok in enumerate(pool.map(play, jobs)):
            bad += not ok
            if i % 20 == 19:
                print("%d/%d bledy %d" % (i + 1, len(jobs), bad), file=sys.stderr, flush=True)
    print("gotowe %d, bledy %d" % (len(jobs), bad))


if __name__ == "__main__":
    main()
