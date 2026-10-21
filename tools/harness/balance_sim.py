"""Symulator balansu: kolejne życia, zakupy perków za Blizny, siła pojedynczych perków.

Model jest celowo prosty (Wyrok w każdym Gnieździe, ofiary co `victim_interval_s`,
Dusza od razu oddana demonowi). Służy do porównań „przed/po zmianie”, nie do
przewidywania dokładnych czasów w grze. Gdy mechanika w grze się zmieni, Mechanik
aktualizuje ten model razem z kodem.

Użycie:
  python3 tools/harness/balance_sim.py [--lives 15] [--json] [--strategy cheapest|branch:<gałąź>]
Kod wyjścia 1 tylko przy złych danych; złamane cele z tools/harness/sim_targets.json to ostrzeżenia.

Wejście: eksport danych .tres, który robi validate_data (.godot/harness/data.json).
Adapter `load_inputs` tłumaczy klasy zasobów na model symulatora. Dopóki w danych nie ma
Balance i PerkDef (M2/M5), symulator jest POMINIĘTY. Mechanik uzupełnia adapter i model
razem z kodem mechaniki, której dotyczą (propozycja P-008 – do zgody autora zmiany modelu robi Reżyser).
"""
from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import ROOT, Report, load_json, setup_stdout  # noqa: E402

MODELLED_STATS = {
    "sand_start_seconds", "sand_drain_per_sec", "trap_slots", "trap_durability",
    "repair_cost_mult", "victim_queue", "victim_interval_s", "sand_per_victim_mult",
    "soul_value_mult", "scars_mult",
}


def base_stats(stats_doc: dict) -> dict[str, dict]:
    return {s["id"]: s for s in stats_doc["stats"]}


def compute_stats(stat_defs: dict[str, dict], perks: dict[str, dict], levels: dict[str, int]) -> dict[str, float]:
    add = {k: 0.0 for k in stat_defs}
    mul = {k: 1.0 for k in stat_defs}
    for pid, lvl in levels.items():
        if lvl <= 0:
            continue
        for e in perks[pid].get("effects_per_level", []):
            st = e.get("stat")
            if st not in stat_defs:
                continue
            if e.get("type") == "stat_add":
                add[st] += e["value"] * lvl
            elif e.get("type") == "stat_mult":
                mul[st] *= e["value"] ** lvl
    out = {}
    for k, d in stat_defs.items():
        v = (d["default"] + add[k]) * mul[k]
        out[k] = min(max(v, d["min"]), d["max"])
    return out


def simulate_life(st: dict[str, float], sim: dict) -> dict:
    tick = sim["tick_s"]
    cap = sim["life_cap_s"]
    slots = int(st["trap_slots"])
    qmax = int(st["victim_queue"])
    durability = max(1, int(st["trap_durability"]))
    interval = st["victim_interval_s"]
    reward = sim["sand_per_victim"] * st["sand_per_victim_mult"] + sim["soul_sand_value"] * st["soul_value_mult"]
    repair = sim["repair_cost_sand"] * st["repair_cost_mult"]
    sand = st["sand_start_seconds"]
    t = 0.0
    queue = 0
    next_arrival = interval
    traps = [{"free_at": 0.0, "uses": durability} for _ in range(slots)]
    pending: list[float] = []
    victims = 0
    repairs = 0
    while sand > 0 and t < cap:
        t += tick
        sand -= st["sand_drain_per_sec"] * tick
        while t >= next_arrival:
            if queue < qmax:
                queue += 1
            next_arrival += interval
        done = [p for p in pending if p <= t]
        if done:
            sand += reward * len(done)
            victims += len(done)
            pending = [p for p in pending if p > t]
        for trap in traps:
            if queue > 0 and t >= trap["free_at"]:
                if trap["uses"] <= 0:
                    sand -= repair
                    repairs += 1
                    trap["uses"] = durability
                queue -= 1
                trap["uses"] -= 1
                trap["free_at"] = t + sim["trap_cycle_s"]
                pending.append(trap["free_at"])
    scars_raw = t / 60 * sim["scars_per_minute"] * st["scars_mult"]
    scars = max(sim["scars_min_per_life"], math.floor(scars_raw))
    return {"seconds": round(t), "victims": victims, "repairs": repairs, "scars": scars,
            "scars_raw": scars_raw, "capped": t >= cap}


def cost_of(perk: dict, next_level: int) -> int:
    c = perk["cost"]
    return int(round(c["base"] * c["growth"] ** (next_level - 1)))


def available(perks: dict, levels: dict, flags: set, pid: str) -> bool:
    p = perks[pid]
    if levels.get(pid, 0) >= p["max_level"]:
        return False
    for req in p.get("requires", []):
        if levels.get(req["perk"], 0) < req.get("level", 1):
            return False
    return all(f in flags for f in p.get("requires_flags", []))


def shop(perks: dict, levels: dict, flags: set, scars: int, strategy: str) -> tuple[int, list[str]]:
    bought = []
    while True:
        options = [pid for pid in perks if available(perks, levels, flags, pid)]
        if strategy.startswith("branch:"):
            br = strategy.split(":", 1)[1]
            preferred = [pid for pid in options if perks[pid]["branch"] == br]
            options = preferred or options
        options = [pid for pid in options if cost_of(perks[pid], levels.get(pid, 0) + 1) <= scars]
        if not options:
            return scars, bought
        pid = min(options, key=lambda x: cost_of(perks[x], levels.get(x, 0) + 1))
        price = cost_of(perks[pid], levels.get(pid, 0) + 1)
        scars -= price
        levels[pid] = levels.get(pid, 0) + 1
        for e in perks[pid].get("effects_per_level", []):
            if e.get("type") == "unlock":
                flags.add(e["flag"])
        bought.append(f"{pid}→{levels[pid]} ({price})")


EXPORT_PATH = ROOT / ".godot/harness/data.json"
TARGETS_PATH = ROOT / "tools/harness/sim_targets.json"


def load_inputs() -> tuple[dict, dict, dict, dict] | str:
    """Zwraca (stat_defs, sim, targets, perks) albo powód pominięcia.

    TODO(mechanik, M2/M5): zmapuj klasy z eksportu na model:
      stat_defs: {stat_id: {"default", "min", "max"}} – z Balance (+ granice z rejestru statów),
      sim: tick_s, life_cap_s, trap_cycle_s, sand_per_victim, soul_sand_value, repair_cost_sand,
           scars_per_minute, scars_min_per_life – z Balance/TrapDef,
      perks: {perk_id: {"branch", "max_level", "cost": {"base", "growth"}, "requires",
              "effects_per_level": [{"type": "stat_add"|"stat_mult"|"unlock", "stat", "value"}]}} – z PerkDef.
    """
    if not EXPORT_PATH.exists():
        import validate_data
        validate_data.run()
    if not EXPORT_PATH.exists():
        return "brak eksportu danych (.godot/harness/data.json) – czy Godot jest dostępny?"
    export = load_json(EXPORT_PATH)
    if "Balance" not in export:
        return "brak zasobu Balance w data/ (powstaje w M1/M2) – symulator czeka na dane"
    if "PerkDef" not in export:
        return "brak PerkDef w data/perks/ (powstają w M5) – symulator czeka na dane"
    return "adapter eksportu nie jest jeszcze napisany (TODO w load_inputs)"


def run(lives: int = 15, strategy: str = "cheapest") -> tuple[Report, dict]:
    rep = Report("Symulator balansu")
    inputs = load_inputs()
    if isinstance(inputs, str):
        rep.info("POMINIĘTE: " + inputs)
        return rep, {}
    stat_defs, sim, targets, perks = inputs
    missing = MODELLED_STATS - set(stat_defs)
    if missing:
        rep.error("brak statów wymaganych przez symulator: " + ", ".join(sorted(missing)))
        return rep, {}

    levels: dict[str, int] = {}
    flags: set[str] = set()
    bank = 0
    history = []
    streak = 0
    for n in range(1, lives + 1):
        st = compute_stats(stat_defs, perks, levels)
        life = simulate_life(st, sim)
        bank += life["scars"]
        bank, bought = shop(perks, levels, flags, bank, strategy)
        streak = 0 if bought else streak + 1
        history.append({"life": n, **life, "bought": bought, "bank_after": bank})
        if life["capped"]:
            rep.warn(f"życie {n}: osiągnięto limit {sim['life_cap_s']} s – dochód ≥ odpływ, piasek się nie kończy")
        if streak > targets.get("max_lives_without_purchase", 99):
            rep.warn(f"życie {n}: {streak} życia z rzędu bez zakupu (zastój)")
    # cele długości życia
    for key, life_n in (("life_1_s", 1), ("life_5_s", 5), ("life_10_s", 10)):
        if key in targets and len(history) >= life_n:
            lo, hi = targets[key]
            s = history[life_n - 1]["seconds"]
            if not lo <= s <= hi:
                rep.warn(f"życie {life_n} trwa {s} s, cel {lo}–{hi} s")
    ratio = targets.get("max_life_growth_ratio")
    if ratio:
        for a, b in zip(history, history[1:]):
            if a["seconds"] > 0 and b["seconds"] / a["seconds"] > ratio:
                rep.warn(f"skok mocy: życie {b['life']} trwa {b['seconds'] / a['seconds']:.1f}× dłużej niż {a['life']} (limit {ratio}×) po zakupach: {', '.join(a['bought'])}")
    fp = targets.get("first_purchase_after_life")
    if fp and len(history) >= fp and not any(h["bought"] for h in history[:fp]):
        rep.warn(f"po {fp}. życiu nie da się kupić żadnego perka")

    # siła pojedynczych perków (poziom 1, bez wymagań) względem bazy
    base = simulate_life(compute_stats(stat_defs, perks, {}), sim)
    base_life, base_scars = base["seconds"], base["scars_raw"]
    impact = []
    for pid, p in perks.items():
        types = {e.get("type") for e in p.get("effects_per_level", [])}
        stats_touched = {e.get("stat") for e in p.get("effects_per_level", []) if e.get("stat")}
        if not (stats_touched & MODELLED_STATS):
            impact.append({"perk": pid, "delta_pct": None, "note": "nie modelowany (" + ", ".join(sorted(t for t in types if t)) + ")"})
            continue
        res1 = simulate_life(compute_stats(stat_defs, perks, {pid: 1}), sim)
        d = (res1["seconds"] - base_life) / base_life * 100 if base_life else 0
        ds = (res1["scars_raw"] - base_scars) / base_scars * 100 if base_scars else 0
        impact.append({"perk": pid, "delta_pct": round(d, 1), "scars_pct": round(ds, 1), "cost_l1": cost_of(p, 1)})
        if d > 60:
            rep.warn(f"perk '{pid}' na poziomie 1 wydłuża życie o {d:.0f}% – bardzo mocny jak na koszt {cost_of(p, 1)}")
        if d < 0:
            rep.warn(f"perk '{pid}' na poziomie 1 skraca życie ({d:.0f}%) – sprawdź, czy to zamierzony kompromis")
        if d == 0 and ds == 0:
            rep.warn(f"perk '{pid}' na poziomie 1 nic nie zmienia w modelu – wąskie gardło jest gdzie indziej (np. tempo ofiar)?")
    result = {"history": history, "impact": impact, "base_life_s": base_life, "final_levels": levels}
    return rep, result


def render(result: dict) -> str:
    lines = [f"Życie bazowe (bez perków): {result['base_life_s']} s", "",
             "Życie | Czas  | Ofiary | Naprawy | Blizny | Zakupy"]
    for h in result["history"]:
        lines.append(f"{h['life']:>5} | {h['seconds'] // 60:>2}:{h['seconds'] % 60:02d} | {h['victims']:>6} | {h['repairs']:>7} | {h['scars']:>6} | {', '.join(h['bought']) or '—'}")
    lines += ["", "Siła perka (poziom 1 vs baza):"]
    for i in sorted(result["impact"], key=lambda x: -(x["delta_pct"] or -999)):
        if i["delta_pct"] is None:
            lines.append(f"  {i['perk']:<20} {i['note']}")
        else:
            lines.append(f"  {i['perk']:<20} życie {i['delta_pct']:+6.1f}%  Blizny {i['scars_pct']:+6.1f}%  (koszt {i['cost_l1']})")
    return "\n".join(lines)


if __name__ == "__main__":
    setup_stdout()
    ap = argparse.ArgumentParser()
    ap.add_argument("--lives", type=int, default=15)
    ap.add_argument("--strategy", default="cheapest")
    ap.add_argument("--json", action="store_true")
    a = ap.parse_args()
    r, res = run(a.lives, a.strategy)
    if a.json:
        print(json.dumps({"errors": r.errors, "warnings": r.warnings, **res}, ensure_ascii=False, indent=2))
    else:
        if res:
            print(render(res))
            print()
        print(r.render())
    sys.exit(0 if r.ok else 1)
