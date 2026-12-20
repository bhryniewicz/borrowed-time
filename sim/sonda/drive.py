#!/usr/bin/env python3
"""Driver sondy: uruchamia probe_runner w kopii repo (snap), redukuje dziennik do kompaktowego JSON-a.
Użycie: drive.py <nazwa_partii> <jobs.json> [--procs 3]
job: {name, bot, seed, meta?, env?{}, overrides?[], probe?bool}
"""
import json, os, subprocess, sys, time, collections
from concurrent.futures import ThreadPoolExecutor

S = os.path.dirname(os.path.abspath(__file__))
SNAP = os.path.join(S, "snap")
TICK = 0.05


def reduce_log(path):
    r = collections.defaultdict(list)
    for line in open(path):
        e = json.loads(line)
        n, p, t = e["e"], e["p"], e["t"] * TICK
        if e.get("life", 1) == 0 and n == "action":
            continue
        if n == "action":
            r["act"].append([t, p["id"], p["ok"]])
        elif n == "victim_placed":
            r["placed"].append([t, p.get("by"), p.get("family")])
        elif n == "currency_changed" and p.get("delta", 0) > 0:
            r["earn"].append([t, p["currency"], p["delta"], p.get("source")])
        elif n == "currency_changed" and p.get("delta", 0) < 0:
            r["spend"].append([t, p["currency"], -p["delta"], p.get("source")])
        elif n == "sand_added":
            r["sand_add"].append([t, p["amount_s"], p.get("source")])
        elif n == "sand_removed":
            r["sand_rem"].append([t, p["amount_s"], p.get("source")])
        elif n == "years_changed":
            r["years"].append([t, p["years"], p.get("delta"), p.get("source")])
        elif n in ("unrest_stage", "shackle_picked", "shackle_offer", "stage_sealed", "tribute_demanded",
                   "tribute_missed", "tribute_paid", "wave_fell", "helper_added", "survivor_appeared",
                   "survivor_decided", "schematic_goal_met", "life_ended", "reels_bonus_spun",
                   "alembic_inserted", "alembic_started", "demon_offer_shown", "chute_full"):
            keep = {k: p[k] for k in list(p)[:12] if not isinstance(p[k], (list, dict))}
            r[n].append([t, keep])
        elif n == "reels_spun":
            r["reels"].append([t, p.get("cost_s", p.get("cost")), p.get("total"), p.get("tier"), p.get("mode")])
        elif n in ("counter_bought",):
            r["buy"].append([t, "counter:" + str(p.get("item")), p.get("price"), p.get("currency")])
        elif n == "schematic_bought" and p.get("source") != "start":
            r["buy"].append([t, "schematic:" + str(p.get("schematic")), p.get("cost"), p.get("source")])
        elif n == "machine_built" and not p.get("free"):
            r["buy"].append([t, "build:" + str(p.get("def")), p.get("cost"), p.get("tier")])
        elif n == "upgrade_installed":
            r["buy"].append([t, "upgrade:" + str(p.get("branch")), p.get("cost_souls", 0) + p.get("cost_blood", 0), p.get("currency")])
        elif n == "envelope_bought":
            r["buy"].append([t, "envelope:" + str(p.get("envelope", p.get("id"))), p.get("price"), p.get("currency")])
        elif n == "hook_bought" or n == "room_built":
            r["buy"].append([t, n, p.get("price", p.get("cost")), ""])
    return r


def run_job(job, outdir):
    name = job["name"]
    res_path = os.path.join(outdir, name + ".json")
    if os.path.exists(res_path):
        return name, "skip", 0
    log = os.path.join(outdir, name + ".events.jsonl")
    probe = os.path.join(outdir, name + ".probe.jsonl")
    out = os.path.join(outdir, name + ".stdout")
    env = dict(os.environ)
    env.update(job.get("env", {}))
    env["PROBE_OUT"] = probe if job.get("probe", True) else ""
    cmd = ["godot", "--headless", "--path", SNAP, "-s", "probe/probe_runner.gd", "--", "--sim",
           "--seed=%d" % job["seed"], "--lives=1", "--bot=" + job["bot"], "--log-events=" + log]
    if job.get("meta"):
        cmd.append("--meta=" + os.path.join(SNAP, "sim/profile_meta", job["meta"] + ".json"))
    if job.get("overrides_file"):
        cmd.append("--overrides=" + job["overrides_file"])
    for o in job.get("overrides", []):
        cmd.append("--override=" + o)
    t0 = time.time()
    with open(out, "w") as fo:
        rc = subprocess.call(cmd, stdout=fo, stderr=subprocess.DEVNULL, env=env, cwd=SNAP)
    dt = time.time() - t0
    summ = None
    try:
        last = open(out).read().strip().splitlines()[-1]
        summ = json.loads(last)
    except Exception:
        pass
    red = reduce_log(log) if os.path.exists(log) else {}
    samples = []
    if os.path.exists(probe):
        samples = [json.loads(l) for l in open(probe)]
    life = summ["lives"][0] if summ else {}
    keep_keys = ["seconds", "time_s", "reason", "blood_total", "souls_total", "kills", "spared", "years", "years_peak",
                 "years_by_source", "machines_built", "schematics_bought", "schematics_bought_at_s", "counter_uses",
                 "counter_spent", "envelopes_bought", "upgrades_bought", "upgrade_totals", "helpers_max", "hires",
                 "recruits", "survivors", "survivor_choices", "automation_share", "scars_gained", "tier2_first_at_s",
                 "tier3_first_at_s", "stage_reached", "shackles_picked", "tribute_demanded", "tribute_paid",
                 "tribute_missed", "victims_processed", "trophies_hung", "trophies_burnt", "hooks_bought",
                 "keys_used", "rooms_open", "upgrade_blood_spent", "upgrade_souls_spent", "upgrade_sand_spent_s",
                 "sand_bought_s", "streak_max", "trials_total", "trials_won", "alembic_results", "perks_bought",
                 "victims_rolled", "unpaid_s", "life_time_s"]
    data = {"job": job, "rc": rc, "wall_s": dt, "life": {k: life.get(k) for k in keep_keys},
            "events": red, "samples": samples}
    json.dump(data, open(res_path, "w"))
    for p in (log, probe):
        if os.path.exists(p):
            os.remove(p)
    return name, rc, dt


def main():
    batch = sys.argv[1]
    jobs = json.load(open(sys.argv[2]))
    procs = int(sys.argv[sys.argv.index("--procs") + 1]) if "--procs" in sys.argv else 3
    outdir = os.path.join(S, "runs", batch)
    os.makedirs(outdir, exist_ok=True)
    t0 = time.time()
    done = 0
    with ThreadPoolExecutor(procs) as ex:
        for name, rc, dt in ex.map(lambda j: run_job(j, outdir), jobs):
            done += 1
            print("%3d/%d %-40s rc=%s %.0fs  elapsed %.0fs" % (done, len(jobs), name, rc, dt, time.time() - t0),
                  flush=True)


if __name__ == "__main__":
    main()
