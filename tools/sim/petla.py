#!/usr/bin/env python3
"""Pomiar petli pietra: boty × warianty × seedy na prawdziwej logice gry, metryki z dziennika JSONL.

python3 tools/sim/petla.py --out KATALOG --boty budowniczy,hazardzista --seedy 1000-1019 \
    [--gra SCIEZKA] [--wariant "nazwa:phase.boss.main_hp=30;phase.boss.mini_hp=12"] [--param "nazwa:{json BT_BOT_PARAMS}"]
    [--procesy 4]
Wynik: OUT/<wariant>__<bot>__<seed>.json (dziennik kasowany po policzeniu) i tabela median na stdout.
Wariant „baza” (bez nadpisan) nie jest dokladany sam – podaj --wariant "baza:".
"""
import argparse
import collections
import json
import os
import re
import statistics as st
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

TICKS = 20.0  # time.tick_seconds 0.05
ROOT = Path(__file__).resolve().parents[2]


def metrics(log: Path, summary: dict) -> dict:
    """Metryki jednego biegu."""
    life = summary["lives"][0]
    m = {"won": life["reason"] == "level_closed", "reason": life["reason"], "time_s": life["life_time_s"],
         "depth": life["phase"]["depth"], "phase_end": life["phase"]["phase"], "wave_end": life["phase"]["wave"],
         "bosses": life["phase"]["bosses"], "machines": life["machines_built"], "souls_left": 0, "blood_left": 0}
    blood_in, blood_out, souls_in, souls_out = (collections.Counter() for _ in range(4))
    sand_in, sand_out = collections.Counter(), collections.Counter()
    spells, void, late = collections.Counter(), collections.Counter(), collections.Counter()
    bosses, floors, hordes, built = [], [], [], []
    boss, horde = {"killed_s": None, "pulls": 0, "hits": 0, "spell": 0}, {"pulls": 0}  # przed pierwszym bossem
    pulls = levers = hordes_done = waves_done = queue_wait = 0
    timed = []  # trwajace zaklecia na czas: [id, koniec, cykli]
    now = 0.0
    phase = ""
    phase_time = collections.Counter()
    phase_from = 0.0
    working = {}

    def close_timed(until: float) -> None:
        for t in [t for t in timed if t[1] <= until]:
            if t[2] == 0:
                void[t[0]] += 1
            timed.remove(t)

    for line in log.open():
        e = json.loads(line)
        n, p, now = e["e"], e["p"], e["t"] / TICKS
        close_timed(now - 0.001)
        if n == "currency_changed" and p["currency"] in ("blood", "souls"):
            src = p["source"].split(":")[0]
            pos, neg = (blood_in, blood_out) if p["currency"] == "blood" else (souls_in, souls_out)
            (pos if p["delta"] > 0 else neg)[src] += abs(p["delta"])
            m[p["currency"] + "_left"] = p["total"]
        elif n == "sand_added":
            sand_in[p["source"]] += p["amount_s"]
        elif n == "sand_removed":
            sand_out[p["source"]] += p["amount_s"]
        elif n == "machine_built" and not p["free"]:
            built.append(p["def"])
        elif n == "machine_state_changed":
            working[p["machine"]] = p["state"] == "active"
        elif n == "machine_cycle_finished":
            for t in timed:
                t[2] += 1
        elif n == "phase_changed":
            phase_time[phase] += now - phase_from
            phase, phase_from = p["phase"], now
        elif n == "floor_entered":
            floors.append({"depth": p["depth"], "from": now, "clock_s": p["time_s"], "left_s": None})
        elif n == "floor_descended":
            floors[-1].update(left_s=p["left_s"], length_s=now - floors[-1]["from"])
        elif n == "boss_spawned":
            boss = {"kind": p["kind"], "depth": p["depth"], "from": now, "hp": p["hp_max"], "hits": 0, "spell": 0,
                    "pulls": 0, "killed_s": None, "clock_s": e["sand"] / TICKS, "limit_s": 0, "left_s": 0}
            horde = {"from": now, "blood": m["blood_left"], "pulls": 0, "depth": p["depth"]}
            bosses.append(boss)
            hordes.append(horde)
        elif n == "boss_clock_set" and boss:
            boss.update(limit_s=p["limit_s"], clock_s=p["limit_s"], left_s=p["left_s"])
        elif n == "boss_hit" and boss:
            boss["hits"] += p["damage"]
            boss["spell"] += p["damage"] if p["machine"] < 0 else 0
        elif n == "boss_killed" and boss:
            boss["killed_s"] = p["time_s"]
        elif n == "wave_cleared":
            waves_done += 1
            if p["kind"] == "horde":
                hordes_done += 1
                horde["length_s"] = p["time_s"]
                close_timed(1e12)
        elif n == "battle_reels_spun":
            pulls += 1
            horde["pulls"] += 1
            boss["pulls"] += boss["killed_s"] is None
        elif n == "reels_spun":
            levers += 1
        elif n == "spell_cast":
            sid = p["id"]
            spells[sid] += 1
            late[sid] += boss["killed_s"] is not None
            if not p["applied"]:
                void[sid] += 1
            elif p["duration_s"] > 0 and not any(t[0] == sid for t in timed):
                timed.append([sid, now + p["duration_s"], 0])
    close_timed(1e12)
    if floors and "length_s" not in floors[-1]:
        floors[-1]["length_s"] = now - floors[-1]["from"]
    breaks = life.get("bot_stats", {}).get("breaks", [])
    m.update(hordes=hordes_done, waves=waves_done, pulls=pulls, levers=levers,
             blood_in=dict(blood_in), blood_out=dict(blood_out), souls_in=dict(souls_in), souls_out=dict(souls_out),
             sand_in=dict(sand_in), sand_out=dict(sand_out), spells=dict(spells), void=dict(void), late=dict(late),
             bosses_log=bosses, floors=floors, hordes_log=hordes, built=built, breaks=breaks,
             phase_time=dict(phase_time))
    return m


def play(job: tuple) -> dict:
    game, out, variant, overrides, params, bot, seed = job
    name = "%s__%s__%d" % (variant, bot, seed)
    result = out / (name + ".json")
    if result.exists():
        return json.loads(result.read_text())
    log = out / (name + ".jsonl")
    home = out / "home" / ("%s_%s_%d" % (variant, bot, seed))
    home.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ, HOME=str(home))
    if params:
        env["BT_BOT_PARAMS"] = params
    cmd = ["godot", "--headless", "--path", str(game), "-s", "tools/sim/bots_runner.gd", "--", "--sim",
           "--seed=%d" % seed, "--lives=1", "--circle=1", "--bot=" + bot, "--max-ticks=120000",
           "--log-events=%s" % log, "--override=phase.enabled=true"] + ["--override=" + o for o in overrides]
    run = subprocess.run(cmd, env=env, capture_output=True, text=True, stdin=subprocess.DEVNULL)
    subprocess.run(["rm", "-rf", str(home)], check=False)
    script_errors = [x for x in run.stderr.splitlines() if "SCRIPT ERROR" in x or "UWAGA" in x]
    if run.returncode or script_errors:
        print("BLAD", name, run.returncode, script_errors[:2], run.stderr[-300:] if run.returncode else "", flush=True)
        if run.returncode:
            return {}
    data = metrics(log, json.loads(run.stdout.strip().splitlines()[-1]))
    data.update(variant=variant, bot=bot, seed=seed)
    log.unlink()
    result.write_text(json.dumps(data))
    return data


def med(values: list) -> float:
    values = [v for v in values if v is not None]
    return round(st.median(values), 1) if values else float("nan")


def table(rows: list) -> None:
    groups = collections.OrderedDict()
    for r in rows:
        if r:
            groups.setdefault((r["variant"], r["bot"]), []).append(r)
    head = ("wariant", "bot", "n", "wygr.", "pietro", "hordy", "czas s", "Maszyny", "kręc.", "boss gł. s", "boss gł. min–max")
    print("\t".join(head))
    for (variant, bot), g in groups.items():
        main = [b for r in g for b in r["bosses_log"] if b["kind"] == "main"]
        kills = [b["killed_s"] for b in main if b["killed_s"] is not None]
        print("\t".join(str(x) for x in (
            variant, bot, len(g), "%d/%d" % (sum(r["won"] for r in g), len(g)), med([r["depth"] for r in g]),
            med([r["hordes"] for r in g]), med([r["time_s"] for r in g]), med([r["machines"] for r in g]),
            med([r["pulls"] for r in g]), med(kills),
            "%s–%s z %d" % (min(kills), max(kills), len(main)) if kills else "0 z %d" % len(main))))


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--gra", type=Path, default=ROOT)
    ap.add_argument("--out", type=Path, required=True)
    ap.add_argument("--boty", required=True)
    ap.add_argument("--seedy", default="1000-1019")
    ap.add_argument("--wariant", action="append", default=[])
    ap.add_argument("--param", action="append", default=[], help="wariant zachowania bota: nazwa:{json}")
    ap.add_argument("--procesy", type=int, default=4)
    a = ap.parse_args()
    a.out.mkdir(parents=True, exist_ok=True)
    first, last = (a.seedy.split("-") * 2)[:2]
    behaviours = [("", "")] + [tuple(x.split(":", 1)) for x in a.param] if not a.param else \
        [tuple(x.split(":", 1)) for x in a.param]
    jobs = []
    for v in a.wariant or ["baza:"]:
        name, _, rest = v.partition(":")
        overrides = [o for o in re.split(r";", rest) if o]
        for tag, params in behaviours:
            for seed in range(int(first), int(last) + 1):
                for bot in a.boty.split(","):
                    jobs.append((a.gra.resolve(), a.out.resolve(), name + ("+" + tag if tag else ""), overrides, params,
                                 bot, seed))
    with ThreadPoolExecutor(min(10, a.procesy)) as pool:
        rows = []
        for i, r in enumerate(pool.map(play, jobs)):
            rows.append(r)
            if i % 20 == 19:
                print("%d/%d" % (i + 1, len(jobs)), file=sys.stderr, flush=True)
    table(sorted((r for r in rows if r), key=lambda r: (r["variant"], r["bot"])))


if __name__ == "__main__":
    main()
