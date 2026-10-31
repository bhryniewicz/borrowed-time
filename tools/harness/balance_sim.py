"""Symulator balansu: kolejne życia, zakupy perków za Blizny, siła pojedynczych perków.

Model jest celowo prosty (Wyrok w każdym Gnieździe, ofiary co `victim_interval_s`,
Dusza od razu oddana demonowi). Służy do porównań „przed/po zmianie”, nie do
przewidywania dokładnych czasów w grze. Gdy mechanika w grze się zmieni, Mechanik
aktualizuje ten model razem z kodem.

Użycie:
  python3 tools/harness/balance_sim.py [--lives 15] [--json] [--strategy cheapest|branch:<gałąź>] [--scenario base|helpers]
  --scenario helpers (M6): od startu życia 1 Spowiednik – utrzymanie piaskiem i Próby prowadzone bez pauzy
  (D-051: czas decyzji gracza zjada piasek). Domyślnie (harness) base – bez pomocników.
Kod wyjścia 1 tylko przy złych danych; złamane cele z tools/harness/sim_targets.json to ostrzeżenia.

Wejście: eksport danych .tres, który robi validate_data (.godot/harness/data.json).
Adapter `load_inputs` tłumaczy klasy zasobów na model symulatora (M5). Bez PerkDef w data/perks
używa perków z tests/fixtures/perks (sprawdzenie adaptera). Adapter i model utrzymuje Mechanik (P-008,
zatwierdzone 2026-10-24) razem z kodem mechaniki, której dotyczą.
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
# M6: staty modelowane opcjonalnie (perki na nie są „modelowane”, ale brak nie jest błędem adaptera)
M6_STATS = {"auto_repair", "repair_parts_ratio", "repair_sand_ratio", "chute_interval_s", "chute_parts", "helper_upkeep_mult"}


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
    # M6: zsyp demona dokłada części (w ekwiwalencie przebudów), naprawa (etap 4) zamiast przebudowy
    chute_every = st.get("chute_interval_s", 0.0)
    chute_builds = st.get("chute_parts", 0.0) * sim.get("chute_useful", 0.0) / max(sim.get("rebuild_net_parts", 1.0), 1.0)
    next_chute = chute_every if chute_every > 0 else float("inf")
    auto_repair = st.get("auto_repair", 0.0) >= 1.0
    repair_builds = sim.get("repair_parts", 0.0) / max(sim.get("rebuild_net_parts", 1.0), 1.0)
    repair_sand = repair * st.get("repair_sand_ratio", 1.0)
    # scenariusz helpers: utrzymanie Spowiednika (s piasku / s) i czas decyzji Prób bez pauzy (D-051)
    helper_drain = sim.get("confessor_upkeep_per_min", 0.0) * st.get("helper_upkeep_mult", 1.0) / 60.0
    trial_cost = sim.get("trial_share", 0.0) * sim.get("trial_decision_s", 0.0)
    t = 0.0
    queue = 0
    next_arrival = interval
    # M5 (P-008): budowy ograniczone częściami (start_parts + zwrot przy rozbiórce); brak limitu = stary model
    builds_left = float(sim.get("build_budget", 10 ** 9))
    traps = []
    for _ in range(slots):
        if builds_left <= 0:
            break
        builds_left -= 1
        traps.append({"free_at": 0.0, "uses": durability})
    pending: list[float] = []
    victims = 0
    repairs = 0
    while sand > 0 and t < cap:
        t += tick
        sand -= st["sand_drain_per_sec"] * tick + helper_drain * tick
        while t >= next_chute:
            builds_left += chute_builds
            next_chute += chute_every
        while t >= next_arrival:
            if queue < qmax:
                queue += 1
            next_arrival += interval
        done = [p for p in pending if p <= t]
        if done:
            sand += (reward - trial_cost) * len(done)
            victims += len(done)
            pending = [p for p in pending if p > t]
        for trap in traps:
            if queue > 0 and t >= trap["free_at"]:
                if trap["uses"] <= 0:
                    if auto_repair and builds_left >= repair_builds:
                        builds_left -= repair_builds
                        sand -= repair_sand
                    elif builds_left >= 1:
                        builds_left -= 1
                        sand -= repair
                    else:
                        continue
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


BALANCE_GD = ROOT / "scripts/resources/balance.gd"
FIXTURE_PERKS = ROOT / "tests/fixtures/perks"
BRANCHES = ["HOURGLASS", "TRAPS", "VICTIMS", "HELPERS", "ENVELOPES", "GAMBLE", "KEYS", "AUTOMATION"]


def balance_ranges() -> dict[str, tuple[float, float]]:
    """Zakresy @export_range z klasy Balance (rejestr statów)."""
    import re
    out = {}
    rx = re.compile(r"@export_range\(\s*([-0-9.]+)\s*,\s*([-0-9.]+)[^)]*\)\s*var\s+(\w+)")
    for line in BALANCE_GD.read_text(encoding="utf-8").splitlines():
        m = rx.search(line)
        if m:
            out[m.group(3)] = (float(m.group(1)), float(m.group(2)))
    return out


def parse_perk_tres(path: Path) -> dict | None:
    """Minimalny parser tekstowego .tres PerkDef (tylko pola potrzebne modelowi)."""
    d: dict = {"_path": str(path.relative_to(ROOT)), "modifiers": {}, "coming_soon": False, "branch": 0, "tier": 1,
               "requires_perk": "", "grants_keys": []}
    for line in path.read_text(encoding="utf-8").splitlines():
        if " = " not in line or line.startswith("["):
            continue
        k, v = line.split(" = ", 1)
        v = v.strip()
        if k == "id":
            d["id"] = v.lstrip("&").strip('"')
        elif k in ("branch", "tier", "cost_scars"):
            d[k] = int(v)
        elif k == "coming_soon":
            d[k] = v == "true"
        elif k == "requires_perk":
            d[k] = v.lstrip("&").strip('"')
        elif k == "grants_keys":
            body = v[v.index("[") + 1:v.rindex("]")] if "[" in v else ""
            d[k] = [x.strip().lstrip("&").strip('"') for x in body.split(",") if x.strip()]
        elif k == "modifiers":
            body = v[v.index("(") + 1:v.rindex(")")] if "(" in v else v
            d[k] = json.loads(body.replace('&"', '"'))
    return d if "id" in d else None


def _branch_name(b) -> str:
    return BRANCHES[b] if isinstance(b, int) and 0 <= b < len(BRANCHES) else str(b)


def build_budget(start_parts: dict, need: dict, refund_ratio: float, cap: int = 1000) -> int:
    """Ile razy da się zbudować startowy Wyrok z części startowych, gdy zepsuta pułapka idzie do rozbiórki
    (zwrot ceil(ilość × refund_ratio), P-020). Części z Kopert poza modelem."""
    parts = {k: int(v) for k, v in start_parts.items()}
    need = {k: int(v) for k, v in need.items() if int(v) > 0}
    if not need:
        return cap
    n = 0
    while n < cap and all(parts.get(k, 0) >= v for k, v in need.items()):
        for k, v in need.items():
            parts[k] -= v
        n += 1
        # zepsuta pułapka idzie do rozbiórki przed kolejną budową
        for k, v in need.items():
            parts[k] = parts.get(k, 0) + math.ceil(v * refund_ratio)
    return n


def load_inputs(scenario: str = "base") -> tuple[dict, dict, dict, dict] | str:
    """Zwraca (stat_defs, sim, targets, perks) albo powód pominięcia. Adapter P-008 (Mechanik, M5).

    Balance → staty modelu (nazwy modelu ≠ nazwy Balance, patrz STAT_MAP); TrapDef/SchematicDef startowego
    Wyroku → cykl i trwałość; PerkDef → perki 1-poziomowe, wymaganie = poprzedni tier w gałęzi.
    Brak PerkDef w data/perks → perki z tests/fixtures/perks (tylko do sprawdzenia adaptera).
    """
    if not EXPORT_PATH.exists():
        import validate_data
        validate_data.run()
    if not EXPORT_PATH.exists():
        return "brak eksportu danych (.godot/harness/data.json) – czy Godot jest dostępny?"
    export = load_json(EXPORT_PATH)
    if "Balance" not in export:
        return "brak zasobu Balance w data/ – symulator czeka na dane"
    bal = export["Balance"][0]
    ranges = balance_ranges()
    starters = [s for s in export.get("SchematicDef", []) if s.get("starter") and (s.get("trap") or {}).get("kind", 0) == 0]
    if not starters:
        return "brak startowego schematu Wyroku (SchematicDef.starter) – model nie ma pułapki"
    starter = sorted(starters, key=lambda s: s["id"])[0]
    trap = starter["trap"]

    def rng(field: str, lo: float = 0.0, hi: float = 1e9) -> tuple[float, float]:
        return ranges.get(field, (lo, hi))

    soul_base = float(bal["soul_sand_value"]) or 1.0
    spm_base = float(bal["scars_per_minute"]) or 1.0
    dur_base = int(trap.get("base_durability", 1)) + int(starter.get("durability_bonus", 0))
    stat_defs = {
        "sand_start_seconds": {"default": bal["start_sand"], "min": rng("start_sand")[0], "max": rng("start_sand")[1]},
        "sand_drain_per_sec": {"default": bal["sand_rate"], "min": rng("sand_rate")[0], "max": rng("sand_rate")[1]},
        "trap_slots": {"default": bal["start_nests"], "min": rng("start_nests")[0], "max": bal["nest_slots"]},
        "trap_durability": {"default": dur_base + bal["trap_durability_bonus"], "min": 1, "max": dur_base + rng("trap_durability_bonus")[1]},
        "repair_cost_mult": {"default": bal["build_cost_mult"], "min": rng("build_cost_mult")[0], "max": rng("build_cost_mult")[1]},
        "victim_queue": {"default": bal["queue_size"], "min": rng("queue_size")[0], "max": rng("queue_size")[1]},
        "victim_interval_s": {"default": bal["victim_interval_s"], "min": rng("victim_interval_s")[0], "max": rng("victim_interval_s")[1]},
        "sand_per_victim_mult": {"default": 1.0, "min": 0.0, "max": 10.0},
        "soul_value_mult": {"default": 1.0, "min": 0.0, "max": rng("soul_sand_value")[1] / soul_base},
        "scars_mult": {"default": bal["scar_mult"], "min": rng("scar_mult")[0], "max": rng("scar_mult")[1] * rng("scars_per_minute")[1] / spm_base},
    }
    # M6 (D-039): naprawa, zsyp, utrzymanie – nazwy jak w Balance
    for field, model in (("automation_repair", "auto_repair"), ("repair_parts_ratio", "repair_parts_ratio"),
                         ("repair_sand_ratio", "repair_sand_ratio"), ("chute_interval_s", "chute_interval_s"),
                         ("chute_parts", "chute_parts"), ("helper_upkeep_mult", "helper_upkeep_mult")):
        if field in bal:
            stat_defs[model] = {"default": float(bal[field]), "min": rng(field)[0], "max": rng(field)[1]}
    # stat Balance -> (stat modelu, dzielnik dla "add")
    stat_map = {
        "start_sand": ("sand_start_seconds", 1.0), "sand_rate": ("sand_drain_per_sec", 1.0),
        "start_nests": ("trap_slots", 1.0), "trap_durability_bonus": ("trap_durability", 1.0),
        "build_cost_mult": ("repair_cost_mult", 1.0), "queue_size": ("victim_queue", 1.0),
        "victim_interval_s": ("victim_interval_s", 1.0), "soul_sand_value": ("soul_value_mult", soul_base),
        "scar_mult": ("scars_mult", 1.0), "scars_per_minute": ("scars_mult", spm_base / max(float(bal["scar_mult"]), 1e-9)),
        "automation_repair": ("auto_repair", 1.0), "repair_parts_ratio": ("repair_parts_ratio", 1.0),
        "repair_sand_ratio": ("repair_sand_ratio", 1.0), "chute_interval_s": ("chute_interval_s", 1.0),
        "chute_parts": ("chute_parts", 1.0), "helper_upkeep_mult": ("helper_upkeep_mult", 1.0),
    }
    sim = {
        "tick_s": 0.5,
        "life_cap_s": 3600,
        # cykl: odnowienie pułapki (operate_time) – wprowadzenie ofiary i decyzja gracza poza modelem
        "trap_cycle_s": max(float(trap.get("operate_time", 1.0)), 0.5),
        "sand_per_victim": float(trap.get("sand_yield", 0.0)),
        "soul_sand_value": float(bal["soul_sand_value"]) * int(trap.get("soul_yield", 1)),
        # zepsuta pułapka = budowa od nowa (sand_cost startowego schematu)
        "repair_cost_sand": float(starter.get("sand_cost", 0.0)),
        "scars_per_minute": float(bal["scars_per_minute"]),
        "scars_min_per_life": int(bal["scars_min_per_life"]),
    }
    sim["build_budget"] = build_budget(bal.get("start_parts") or {}, starter.get("parts") or {}, float(bal["refund_ratio"]))
    # M6: części na przebudowę netto (po zwrocie z rozbiórki) i na naprawę; użyteczna część zsypu (wagi części schematu)
    need = {k: int(v) for k, v in (starter.get("parts") or {}).items() if int(v) > 0}
    sim["rebuild_net_parts"] = float(sum(v - math.ceil(v * float(bal["refund_ratio"])) for v in need.values()))
    sim["repair_parts"] = float(sum(math.floor(v * float(bal.get("repair_parts_ratio", 1.0))) for v in need.values()))
    weights = {p["id"]: float(p.get("chute_weight", 0.0)) for p in export.get("PartDef", [])}
    total_w = sum(weights.values())
    sim["chute_useful"] = (sum(w for k, w in weights.items() if k in need) / total_w) if total_w > 0 else 0.0
    if scenario == "helpers":
        conf = next((h for h in export.get("HelperDef", []) if h.get("id") == "confessor"), {})
        sim["confessor_upkeep_per_min"] = float(conf.get("upkeep_per_min", 0.0))
        # założenia modelu (nie dane gry): co 4. ofiara idzie na Próbę prowadzoną przez Spowiednika,
        # gracz decyduje 6 s, piasek leci (D-051); nagroda Próby jak Wyroku
        sim["trial_share"] = 0.25
        sim["trial_decision_s"] = 6.0
    sim["_scenario"] = scenario
    targets = load_json(TARGETS_PATH) if TARGETS_PATH.exists() else {}

    raw = export.get("PerkDef")
    source = "data/perks"
    if not raw:
        raw = [p for p in (parse_perk_tres(f) for f in sorted(FIXTURE_PERKS.glob("*.tres"))) if p] if FIXTURE_PERKS.exists() else []
        raw = [p for p in raw if p["id"] != "test_bad_perk"]
        source = "tests/fixtures/perks"
    if not raw:
        return "brak PerkDef w data/perks i w fixtures – symulator czeka na dane"
    # M8: odnogi (requires_perk) sa poza siatka galaz x tier – nie zajmuja slotu i wymagaja rodzica.
    by_slot = {(p.get("branch"), p.get("tier")): p["id"] for p in raw if not p.get("requires_perk")}
    perks = {}
    for p in raw:
        if p.get("coming_soon"):
            continue
        effects = []
        for stat, m in (p.get("modifiers") or {}).items():
            target = stat_map.get(stat)
            if target is None:
                effects.append({"type": "", "stat": stat, "value": 0})
                continue
            mstat, div = target
            if float(m.get("add", 0.0)):
                effects.append({"type": "stat_add", "stat": mstat, "value": float(m["add"]) / div})
            if float(m.get("mult", 1.0)) != 1.0:
                effects.append({"type": "stat_mult", "stat": mstat, "value": float(m["mult"])})
        # M8: klucze (grants_keys) – bez efektu w modelu, tylko flaga "key:<id>" (kolejnosc/dostepnosc).
        for key in p.get("grants_keys") or []:
            effects.append({"type": "unlock", "flag": f"key:{key}"})
        if p.get("requires_perk"):
            req = p["requires_perk"]
        else:
            req = by_slot.get((p.get("branch"), int(p.get("tier", 1)) - 1))
        perks[p["id"]] = {
            "branch": _branch_name(p.get("branch")),
            "max_level": 1,
            "cost": {"base": int(p.get("cost_scars", 1)), "growth": 1.0},
            "requires": [{"perk": req, "level": 1}] if req else [],
            "effects_per_level": effects,
        }
    sim["_perk_source"] = source
    return stat_defs, sim, targets, perks


def run(lives: int = 15, strategy: str = "cheapest", scenario: str = "base") -> tuple[Report, dict]:
    rep = Report("Symulator balansu")
    inputs = load_inputs(scenario)
    if isinstance(inputs, str):
        rep.info("POMINIĘTE: " + inputs)
        return rep, {}
    stat_defs, sim, targets, perks = inputs
    if sim.get("_perk_source") != "data/perks":
        rep.info(f"PerkDef z {sim.get('_perk_source')} (brak data/perks) – pełny przebieg czeka na dane Projektanta perków")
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
        if not (stats_touched & (MODELLED_STATS | M6_STATS)):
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
    ap.add_argument("--scenario", default="base", choices=["base", "helpers"])
    a = ap.parse_args()
    r, res = run(a.lives, a.strategy, a.scenario)
    if a.json:
        print(json.dumps({"errors": r.errors, "warnings": r.warnings, **res}, ensure_ascii=False, indent=2))
    else:
        if res:
            print(render(res))
            print()
        print(r.render())
    sys.exit(0 if r.ok else 1)
