#!/usr/bin/env python3
"""Uruchamianie scenariuszy Analityka na prawdziwej logice gry (Godot headless).

    python3 tools/sim/sim_run.py sim/scenariusze/regresja/m0_pusty.yaml [--mode szybki|dokladny]
        [--jobs N] [--estimate] [--godot PATH] [--no-compare]
    python3 tools/sim/sim_run.py --stan [--zapisz]   # odcisk gry vs sim/stan_silnika.json

Python tylko buduje przebiegi, odpala `scripts/sim/headless_runner.gd` (Mechanik) i liczy metryki
z dziennika JSONL (tools/sim/metrics.py). Żadnego modelu zasad gry. Nadpisania tylko w pamięci
(`--override`, `--overrides`) – pliki `data/` nietknięte (sprawdzane hashami przed/po).

Wynik: sim/wyniki/<YYYY-MM-DD>-<nazwa>/ → scenariusz.yaml, dane.csv, sesje.csv, wynik.json,
zdarzenia/*.jsonl, podsumowanie.md. Python 3.9 (bez `match`).
"""

import argparse
import concurrent.futures
import csv
import datetime
import hashlib
import itertools
import json
import os
import re
import shutil
import subprocess
import sys
import time

import yaml

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import metrics  # noqa: E402

RUNNER = "scripts/sim/headless_runner.gd"
RESULTS = os.path.join(ROOT, "sim", "wyniki")
PROFILES = os.path.join(ROOT, "sim", "profile_meta")
STATE_FILE = os.path.join(ROOT, "sim", "stan_silnika.json")
API_MD = os.path.join(ROOT, "docs", "mechaniki", "API.md")

# Profil bota (PL, tools/sim/bots.md) → nazwa w runnerze (--bot=<id>, plik bot_<id>.gd).
BOT_IDS = {
    "losowy": "random",
    "bezczynny": "idle",
    "krwawy": "bloody",
    "duszny": "soulful",
    "pol-na-pol": "balanced",
    "automation": "automation",
    "hazardzista": "gambler",
    "chciwy": "greedy",
    "ostrozny": "cautious",
    "nowicjusz": "novice",
    "optymalizator": "optimizer",
}

IGNORED_DATA = ("assets.json",)  # manifest grafik – zmiana nie wymaga regresji
MODE_SESSIONS = {"szybki": 30, "dokladny": 200}
AUTO_SEED_BASE = 1000
EXIT_NAMES = {0: "OK", 1: "błąd skryptu", 2: "złe argumenty", 3: "błąd pliku"}


# ================================================================ odcisk gry (stan silnika)

def _git(*args):
    try:
        return subprocess.run(["git"] + list(args), cwd=ROOT, capture_output=True,
                              text=True, check=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return ""


def data_hashes():
    """sha256 (12 znaków) każdego pliku w data/ – bez .import/.uid i bez manifestu grafik (nie wpływa na logikę)."""
    out = {}
    base = os.path.join(ROOT, "data")
    for dirpath, _dirs, files in os.walk(base):
        for name in sorted(files):
            if name.endswith((".import", ".uid")) or name in IGNORED_DATA:
                continue
            path = os.path.join(dirpath, name)
            with open(path, "rb") as fh:
                out[os.path.relpath(path, ROOT)] = hashlib.sha256(fh.read()).hexdigest()[:12]
    return dict(sorted(out.items()))


def api_contract():
    """Akcje (§2) i zdarzenia (§3) z docs/mechaniki/API.md – pierwsza kolumna tabel w backtickach."""
    actions, events, section = [], [], None
    if not os.path.exists(API_MD):
        return actions, events
    with open(API_MD, encoding="utf-8") as fh:
        for line in fh:
            if line.startswith("## "):
                section = line[3:5]
                continue
            m = re.match(r"^\| `([a-z_0-9]+)` \|", line)
            if not m:
                continue
            if section == "2." and m.group(1) not in actions:
                actions.append(m.group(1))
            elif section == "3." and m.group(1) not in events:
                events.append(m.group(1))
    return actions, events


def fingerprint():
    actions, events = api_contract()
    return {
        "commit": _git("rev-parse", "--short", "HEAD"),
        "dirty": bool(_git("status", "--porcelain", "--", "data", "scripts", "scenes")),
        "data_hashes": data_hashes(),
        "actions_known": actions,
        "events_known": events,
    }


def cmd_stan(save):
    now = fingerprint()
    old = {}
    if os.path.exists(STATE_FILE):
        with open(STATE_FILE, encoding="utf-8") as fh:
            old = json.load(fh)
    diffs = []
    for key in ("actions_known", "events_known"):
        add = [x for x in now[key] if x not in old.get(key, [])]
        rem = [x for x in old.get(key, []) if x not in now[key]]
        if add or rem:
            diffs.append("%s: +%s −%s" % (key, add, rem))
    oh, nh = old.get("data_hashes", {}), now["data_hashes"]
    changed = sorted(k for k in set(oh) | set(nh) if oh.get(k) != nh.get(k))
    if changed:
        diffs.append("data: %d plików zmienionych/nowych/usuniętych: %s" % (len(changed), ", ".join(changed)))
    if old.get("commit") != now["commit"]:
        diffs.append("commit: %s → %s" % (old.get("commit"), now["commit"]))
    print("== stan silnika vs gra ==")
    print("\n".join(diffs) if diffs else "bez zmian – regresja niepotrzebna")
    if save:
        old.update(now)
        old["updated"] = datetime.date.today().isoformat()
        with open(STATE_FILE, "w", encoding="utf-8") as fh:
            json.dump(old, fh, indent=2, ensure_ascii=False)
            fh.write("\n")
        print("zapisano", os.path.relpath(STATE_FILE, ROOT))
    return 1 if diffs else 0


# ================================================================ scenariusz → przebiegi

def load_scenario(path):
    with open(path, encoding="utf-8") as fh:
        sc = yaml.safe_load(fh)
    if not isinstance(sc, dict) or not sc.get("nazwa"):
        raise SystemExit("scenariusz %s: brak pola `nazwa`" % path)
    return sc


def resolve_meta(sc):
    meta = sc.get("meta") or {"profil": "nowe"}
    if isinstance(meta, str):
        meta = {"profil": meta}
    if "z-pliku" in meta:
        path = os.path.join(ROOT, meta["z-pliku"])
        label = os.path.splitext(os.path.basename(path))[0]
    else:
        label = meta.get("profil", "nowe")
        path = os.path.join(PROFILES, label + ".json")
    if not os.path.exists(path):
        raise SystemExit("profil meta nie istnieje: %s" % os.path.relpath(path, ROOT))
    return label, path


def override_variants(sc):
    """Iloczyn kartezjański nadpisań: {ścieżka: [wartości]} → lista słowników."""
    ov = sc.get("nadpisania") or {}
    for key in ov:
        if "/" in key:
            # Runner M0 nie ma CLI dla DB.override_def – prośba Q-019 do Mechanika.
            raise SystemExit("nadpisanie definicji `%s` nie jest jeszcze możliwe z CLI runnera "
                             "(KOLEJKA Q-019) – element nie do zmierzenia" % key)
    keys = sorted(ov)
    lists = [ov[k] if isinstance(ov[k], list) else [ov[k]] for k in keys]
    return [dict(zip(keys, combo)) for combo in itertools.product(*lists)] if keys else [{}]


def seeds_for(sc, mode):
    seeds = sc.get("seedy", "auto")
    if seeds == "auto":
        return list(range(AUTO_SEED_BASE, AUTO_SEED_BASE + MODE_SESSIONS[mode]))
    out = []
    for s in seeds:
        if int(s) not in out:
            out.append(int(s))
    return out


def variant_label(ov):
    return "baza" if not ov else ",".join("%s=%s" % (k, v) for k, v in sorted(ov.items()))


def build_runs(sc, mode):
    meta_label, meta_path = resolve_meta(sc)
    chars = sc.get("postacie") or ["condemned"]
    bots = sc.get("boty") or ["losowy"]
    lives = sc.get("zycia_na_sesje", 1)
    if not isinstance(lives, int):
        raise SystemExit("zycia_na_sesje=%r: kampanie `do_finalu` od M9" % lives)
    repeat = bool(sc.get("determinizm", False))
    runs = []
    for ov, char, bot in itertools.product(override_variants(sc), chars, bots):
        if bot not in BOT_IDS:
            raise SystemExit("nieznany bot `%s` (tools/sim/bots.md)" % bot)
        for seed in seeds_for(sc, mode):
            for rep in ([0, 1] if repeat else [0]):
                runs.append({
                    "variant": variant_label(ov), "overrides": ov, "character": char, "bot": bot,
                    "seed": seed, "rep": rep, "lives": lives, "circle": int(sc.get("krag", 1)),
                    "meta_label": meta_label, "meta_path": meta_path,
                    "max_ticks": sc.get("max_ticks"),
                })
    return runs


def run_tag(r):
    safe = re.sub(r"[^A-Za-z0-9_.=-]+", "_", r["variant"])
    return "%s__%s__%s__s%d%s" % (safe, r["character"], r["bot"], r["seed"], "_rep" if r["rep"] else "")


def run_one(r, godot, ev_dir):
    log_path = os.path.join(ev_dir, run_tag(r) + ".jsonl")
    cmd = [godot, "--headless", "--path", ROOT, "-s", RUNNER, "--", "--sim",
           "--seed=%d" % r["seed"], "--lives=%d" % r["lives"], "--bot=%s" % BOT_IDS[r["bot"]],
           "--log-events=%s" % log_path, "--meta=%s" % r["meta_path"],
           "--character=%s" % r["character"], "--circle=%d" % r["circle"]]
    if r.get("max_ticks"):
        cmd.append("--max-ticks=%d" % int(r["max_ticks"]))
    for k, v in sorted(r["overrides"].items()):
        cmd.append("--override=%s=%s" % (k, json.dumps(v)))
    t0 = time.time()
    proc = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    wall = time.time() - t0
    summary = {}
    lines = [ln for ln in proc.stdout.strip().splitlines() if ln.strip()]
    if lines:
        try:
            summary = json.loads(lines[-1])
        except ValueError:
            summary = {}
    return dict(r, exit_code=proc.returncode, wall_s=wall, summary=summary, log=log_path,
                stderr=proc.stderr.strip()[-2000:])


# ================================================================ analiza

def file_digest(path):
    if not os.path.exists(path):
        return ""
    with open(path, "rb") as fh:
        return hashlib.sha256(fh.read()).hexdigest()


def content_digest(events):
    """Hash dziennika bez pól seed (globalnego i w payloadach) – czy seed zmienia przebieg gry."""
    def strip(x):
        if isinstance(x, dict):
            return {k: strip(v) for k, v in x.items() if k != "seed"}
        if isinstance(x, list):
            return [strip(v) for v in x]
        return x
    blob = json.dumps([strip(e) for e in events], sort_keys=True)
    return hashlib.sha256(blob.encode()).hexdigest()


def analyse(results, wanted):
    """Per sesja i per życie: metryki + alarmy M0."""
    life_rows, sess_rows, alarms, notes = [], [], [], []
    for res in results:
        events = metrics.read_log(res["log"]) if os.path.exists(res["log"]) else []
        res["events_n"] = len(events)
        res["digest"] = file_digest(res["log"])
        res["content_digest"] = content_digest(events)
        info = {"exit_code": res["exit_code"], "lives_requested": res["lives"]}
        srow = {k: res[k] for k in ("variant", "character", "bot", "seed", "rep", "exit_code")}
        srow["wall_s"] = round(res["wall_s"], 3)
        srow["events"] = len(events)
        for name, fn in metrics.SESSION_METRICS.items():
            srow[name] = fn(events, res["summary"], info)
        sess_rows.append(srow)
        tag = run_tag(res)
        if res["exit_code"] != 0:
            alarms.append("KOD %d (%s): %s – %s" % (res["exit_code"], EXIT_NAMES.get(res["exit_code"], "?"),
                                                    tag, res["stderr"].splitlines()[-1:] or ""))
        if not events:
            alarms.append("PUSTY DZIENNIK: %s" % tag)
        if srow.get("lives_ok") == 0.0 and res["exit_code"] == 0:
            alarms.append("NIEPEŁNE ŻYCIA (start/settled/summary ≠ --lives): %s" % tag)
        if res["rep"]:
            continue  # powtórka służy tylko do kontroli determinizmu
        by_life = metrics.split_by_life(events)
        for i, ls in enumerate(res["summary"].get("lives", [])):
            life_no = int(ls.get("life", i + 1))
            lrow = {k: res[k] for k in ("variant", "character", "bot", "seed")}
            lrow.update({"life": life_no, "life_seed": ls.get("seed"), "reason": ls.get("reason")})
            for name, fn in metrics.LIFE_METRICS.items():
                lrow[name] = fn(by_life.get(life_no, []), ls)
            life_rows.append(lrow)
            if lrow.get("actions_rejected"):
                alarms.append("ODRZUCONE AKCJE BOTA (%d): %s życie %d" % (lrow["actions_rejected"], tag, life_no))

    # determinizm: ten sam seed (powtórka) = bajt w bajt ten sam dziennik
    key = lambda r: (r["variant"], r["character"], r["bot"], r["seed"])  # noqa: E731
    first = {key(r): r for r in results if not r["rep"]}
    det_checked = 0
    for r in results:
        if r["rep"] and key(r) in first:
            det_checked += 1
            if r["digest"] != first[key(r)]["digest"]:
                alarms.append("NIEDETERMINIZM: seed %d daje różne dzienniki (%s)" % (r["seed"], run_tag(r)))
    # różne seedy w tej samej grupie ≠ identyczny dziennik
    groups = {}
    for r in first.values():
        groups.setdefault((r["variant"], r["character"], r["bot"]), []).append(r)
    seed_raw_dupes = seed_content_dupes = 0
    for grp in groups.values():
        raw = {}
        content = {}
        for r in grp:
            raw.setdefault(r["digest"], []).append(r["seed"])
            content.setdefault(r["content_digest"], []).append(r["seed"])
        glabel = "%s | %s | %s" % (grp[0]["variant"], grp[0]["character"], grp[0]["bot"])
        for seeds in raw.values():
            if len(seeds) > 1:
                seed_raw_dupes += 1
                alarms.append("SEED NIE DZIAŁA: %s – seedy %s dają identyczny dziennik" % (glabel, seeds))
        for seeds in content.values():
            if len(seeds) > 1:
                seed_content_dupes += 1
                notes.append("%s – seedy %s: dziennik identyczny po usunięciu pól `seed` "
                             "(seed nie zmienia przebiegu gry; w M0 oczekiwane – gra jeszcze nie losuje)"
                             % (glabel, seeds))
    checks = {"determinism_pairs": det_checked, "seed_groups": len(groups),
              "seed_raw_duplicates": seed_raw_dupes, "seed_content_duplicates": seed_content_dupes}

    # agregaty per wariant × postać × bot
    aggs = {}
    for lrow in life_rows:
        g = "%s | %s | %s" % (lrow["variant"], lrow["character"], lrow["bot"])
        aggs.setdefault(g, {})
        for name in metrics.LIFE_METRICS:
            aggs[g].setdefault(name, []).append(lrow[name])
    for srow in sess_rows:
        if srow["rep"]:
            continue
        g = "%s | %s | %s" % (srow["variant"], srow["character"], srow["bot"])
        aggs.setdefault(g, {})
        for name in metrics.SESSION_METRICS:
            aggs[g].setdefault(name, []).append(srow[name])
    agg_out = {g: {m: metrics.aggregate(v) for m, v in ms.items()} for g, ms in aggs.items()}
    return life_rows, sess_rows, alarms, notes, checks, agg_out


def previous_result(name, current_dir):
    if not os.path.isdir(RESULTS):
        return None, None
    cands = sorted(d for d in os.listdir(RESULTS)
                   if re.match(r"^\d{4}-\d{2}-\d{2}(-\d+)?-" + re.escape(name) + "$", d)
                   and os.path.join(RESULTS, d) != current_dir)
    for d in reversed(cands):
        p = os.path.join(RESULTS, d, "wynik.json")
        if os.path.exists(p):
            with open(p, encoding="utf-8") as fh:
                return d, json.load(fh)
    return None, None


def write_csv(path, rows):
    if not rows:
        open(path, "w").close()
        return
    cols = list(rows[0].keys())
    with open(path, "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, fieldnames=cols)
        w.writeheader()
        for r in rows:
            w.writerow({k: ("" if r.get(k) is None else r.get(k)) for k in cols})


# ================================================================ główny przebieg

def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("scenario", nargs="?")
    ap.add_argument("--mode", choices=sorted(MODE_SESSIONS), default=None)
    ap.add_argument("--jobs", type=int, default=None)
    ap.add_argument("--estimate", action="store_true", help="zmierz 3 sesje i podaj szacunek czasu")
    ap.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    ap.add_argument("--no-compare", action="store_true")
    ap.add_argument("--stan", action="store_true", help="porównaj grę z sim/stan_silnika.json")
    ap.add_argument("--zapisz", action="store_true", help="z --stan: zapisz bieżący odcisk")
    a = ap.parse_args(argv)
    if a.stan:
        return cmd_stan(a.zapisz)
    if not a.scenario:
        ap.error("podaj scenariusz YAML albo --stan")

    sc = load_scenario(a.scenario)
    mode = a.mode or sc.get("tryb", "szybki")
    wanted = sc.get("metryki") or list(metrics.LIFE_METRICS)
    unknown = [m for m in wanted if not metrics.known(m)]
    if unknown:
        raise SystemExit("nieznane metryki %s (tools/sim/metrics.py)" % unknown)
    runs = build_runs(sc, mode)
    jobs = max(1, min(10, a.jobs or max(1, (os.cpu_count() or 2) - 1), len(runs)))

    stamp = datetime.date.today().isoformat()
    out_dir = os.path.join(RESULTS, "%s-%s" % (stamp, sc["nazwa"]))
    ev_dir = os.path.join(out_dir, "zdarzenia")
    if a.estimate:
        ev_dir = os.path.join(out_dir + "-szacunek", "zdarzenia")
    if os.path.isdir(os.path.dirname(ev_dir)):
        shutil.rmtree(os.path.dirname(ev_dir))
    os.makedirs(ev_dir)

    hashes_before = data_hashes()
    t_start = time.time()
    if a.estimate:
        probe = runs[:min(3, len(runs))]
        res = [run_one(r, a.godot, ev_dir) for r in probe]
        per = sum(x["wall_s"] for x in res) / len(res)
        total = per * len(runs) / jobs
        print("szacunek: %d przebiegów × %.2f s / %d procesów ≈ %.0f s%s" % (
            len(runs), per, jobs, total, "  ⚠ > 10 min – zmniejsz sesje" if total > 600 else ""))
        shutil.rmtree(os.path.dirname(ev_dir))
        return 0

    results = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=jobs) as pool:
        futs = [pool.submit(run_one, r, a.godot, ev_dir) for r in runs]
        for i, f in enumerate(concurrent.futures.as_completed(futs), 1):
            results.append(f.result())
            el = time.time() - t_start
            eta = el / i * (len(runs) - i)
            sys.stderr.write("\r[%d/%d] %.1f s, ETA %.0f s   " % (i, len(runs), el, eta))
    sys.stderr.write("\n")
    results.sort(key=lambda r: (r["variant"], r["character"], r["bot"], r["seed"], r["rep"]))
    elapsed = time.time() - t_start

    life_rows, sess_rows, alarms, notes, checks, aggs = analyse(results, wanted)
    if data_hashes() != hashes_before:
        alarms.append("PLIKI data/ ZMIENIŁY SIĘ W TRAKCIE SYMULACJI (nadpisania mają być tylko w pamięci)")

    shutil.copy(a.scenario, os.path.join(out_dir, "scenariusz.yaml"))
    write_csv(os.path.join(out_dir, "dane.csv"), life_rows)
    write_csv(os.path.join(out_dir, "sesje.csv"), sess_rows)
    fp = fingerprint()
    wynik = {"nazwa": sc["nazwa"], "data": stamp, "tryb": mode, "commit": fp["commit"],
             "dirty": fp["dirty"], "przebiegi": len(runs), "procesy": jobs,
             "czas_s": round(elapsed, 2), "seedy": sorted({r["seed"] for r in runs}),
             "agregaty": aggs, "kontrole": checks, "alarmy": alarms, "uwagi": notes,
             "werdykt": "PRZECHODZI" if not alarms else "ALARM"}
    with open(os.path.join(out_dir, "wynik.json"), "w", encoding="utf-8") as fh:
        json.dump(wynik, fh, indent=2, ensure_ascii=False)
        fh.write("\n")

    prev_name, prev = (None, None) if a.no_compare else previous_result(sc["nazwa"], out_dir)
    md = render_summary(sc, wynik, wanted, prev_name, prev)
    with open(os.path.join(out_dir, "podsumowanie.md"), "w", encoding="utf-8") as fh:
        fh.write(md)
    print(render_console(sc, wynik, wanted, prev_name, prev))
    print("→ %s" % os.path.relpath(out_dir, ROOT))
    return 0 if not alarms else 1


def _table(wynik, wanted, prev):
    rows = ["| grupa (wariant · postać · bot) | " + " | ".join(wanted) + " |",
            "| --- |" + " --- |" * len(wanted)]
    for g, ms in sorted(wynik["agregaty"].items()):
        cells = []
        for m in wanted:
            cur = metrics.fmt_agg(ms.get(m, {}))
            if prev:
                old = prev.get("agregaty", {}).get(g, {}).get(m)
                if old and old.get("median") != ms.get(m, {}).get("median"):
                    cur += " (było %s)" % metrics.fmt_num(old.get("median"))
            cells.append(cur)
        rows.append("| %s | %s |" % (g, " | ".join(cells)))
    return "\n".join(rows)


def render_console(sc, w, wanted, prev_name, prev):
    head = "== %s · %s · %d przebiegów · seedy %s · commit %s%s · %.1f s ==" % (
        sc["nazwa"], w["tryb"], w["przebiegi"], _seed_span(w["seedy"]), w["commit"],
        "+zmiany" if w["dirty"] else "", w["czas_s"])
    lines = [head, "[sim]  metryki: mediana ± IQR [min–max]"]
    for g, ms in sorted(w["agregaty"].items()):
        lines.append("  %s: %s" % (g, "; ".join("%s %s" % (m, metrics.fmt_agg(ms.get(m, {}))) for m in wanted)))
    k = w["kontrole"]
    lines.append("kontrole: determinizm %d par, grupy seedów %d, duplikaty surowe %d, duplikaty treści %d" % (
        k["determinism_pairs"], k["seed_groups"], k["seed_raw_duplicates"], k["seed_content_duplicates"]))
    lines += ["ALARM " + x for x in w["alarmy"]] or ["alarmy: –"]
    lines += ["uwaga: " + x for x in w["uwagi"]]
    lines.append("porównanie: %s" % (prev_name or "brak poprzedniego wyniku"))
    lines.append("Werdykt: %s" % w["werdykt"])
    return "\n".join(lines)


def _seed_span(seeds):
    if not seeds:
        return "–"
    if seeds == list(range(seeds[0], seeds[-1] + 1)) and len(seeds) > 2:
        return "%d–%d" % (seeds[0], seeds[-1])
    return ",".join(str(s) for s in seeds)


def render_summary(sc, w, wanted, prev_name, prev):
    out = ["# %s · [sim] · %s" % (sc["nazwa"], w["data"]), "",
           "- Hipoteza: %s" % sc.get("hipoteza", "–"),
           "- Kryterium: %s" % sc.get("kryterium", "–"),
           "- Typ: %s · tryb %s · %d przebiegów (%d procesów, %.1f s) · seedy %s" % (
               sc.get("typ", "–"), w["tryb"], w["przebiegi"], w["procesy"], w["czas_s"], _seed_span(w["seedy"])),
           "- Gra: commit `%s`%s · profil meta `%s` · Krąg %s" % (
               w["commit"], " + niezacommitowane zmiany w data/scripts/scenes" if w["dirty"] else "",
               (sc.get("meta") or {"profil": "nowe"}), sc.get("krag", 1)),
           "", "## Metryki (mediana ± IQR [min–max])", "", _table(w, wanted, prev), "",
           "## Kontrole", ""]
    k = w["kontrole"]
    out += ["- Determinizm (ten sam seed dwa razy → identyczny dziennik bajt w bajt): %d par sprawdzonych" % k["determinism_pairs"],
            "- Różne seedy → różne dzienniki (surowo): %d grup, duplikatów %d" % (k["seed_groups"], k["seed_raw_duplicates"]),
            "- Różne seedy → różny przebieg (bez pól `seed`): duplikatów %d" % k["seed_content_duplicates"],
            "", "## Alarmy", ""]
    out += ["- " + x for x in w["alarmy"]] or ["- brak"]
    if w["uwagi"]:
        out += ["", "## Uwagi", ""] + ["- " + x for x in w["uwagi"]]
    out += ["", "## Porównanie z poprzednim wynikiem", "",
            "- %s" % (("`%s` – różnice w tabeli jako „(było …)”" % prev_name) if prev_name else "brak poprzedniego wyniku tej nazwy"),
            "", "## Werdykt", "", "**%s**" % w["werdykt"], "",
            "Czego symulacja nie pokazuje: czy gra jest zabawna, czytelności UI, odczucia napięcia.", ""]
    return "\n".join(out)


if __name__ == "__main__":
    sys.exit(main())
