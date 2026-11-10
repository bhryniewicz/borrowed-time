#!/usr/bin/env python3
"""Uruchamianie scenariuszy Analityka na prawdziwej logice gry (Godot headless).

    python3 tools/sim/sim_run.py sim/scenariusze/regresja/m0_pusty.yaml [--mode szybki|dokladny]
        [--jobs N] [--estimate] [--godot PATH] [--no-compare] [--zachowaj-dzienniki]
    python3 tools/sim/sim_run.py --stan [--zapisz]   # odcisk gry vs sim/stan_silnika.json

Python tylko buduje przebiegi, odpala `scripts/sim/headless_runner.gd` (Mechanik) i liczy metryki
z dziennika JSONL (tools/sim/metrics.py). Żadnego modelu zasad gry. Nadpisania tylko w pamięci
(`--override`, `--overrides`) – pliki `data/` nietknięte (sprawdzane hashami przed/po).

Wynik: sim/wyniki/<YYYY-MM-DD>-<nazwa>/ → scenariusz.yaml, wynik.json (agregaty metryk – do porównań),
podsumowanie.md. Do końca MVP (decyzja autora 2026-11-02) dzienniki i surowe wyniki są kasowane
po policzeniu metryk; `--zachowaj-dzienniki` zostawia też dane.csv, sesje.csv, zdarzenia/*.jsonl, meta/.
Python 3.9 (bez `match`).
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
import statistics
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
    "proba": "trial",  # bot kontrolny M2 (wszystko do Próby) – nie styl gracza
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
BOT_PARAM_PREFIX = "bot."  # nadpisanie `bot.<param>` → BT_BOT_PARAMS (bot_strategy.gd), nie --override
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
            m = re.match(r"^\| `([a-z_0-9]+)`", line)  # także „`debug_end_life` (M0: `end_life`)”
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
    # Klucz z '/' (`kat/id.pole`) = definicja .tres → runner przekazuje do DB.try_override_def
    # (M1, Q-019a; ścisłe – nieznana kategoria/id/pole = kod 2 = alarm).
    if sc.get("warianty"):
        # jawna lista wariantów (bez iloczynu) – np. brzegi kilku dźwigni naraz; {} = baza
        return [dict(v or {}) for v in sc["warianty"]]
    ov = sc.get("nadpisania") or {}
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
    """Etykieta wariantu; `_etykieta` (M4) w wariancie z `warianty` = nazwa zamiast listy nadpisań (np. polityki
    `bot.economy` jako słowniki). Klucze z `_` nie trafiają do runnera."""
    if ov.get("_etykieta"):
        return str(ov["_etykieta"])
    ov = {k: v for k, v in ov.items() if not k.startswith("_")}
    return "baza" if not ov else ",".join("%s=%s" % (k, v) for k, v in sorted(ov.items()))


def meta_variants(sc, meta_label, meta_path, meta_dir):
    """`perki: [[id…], …]` (M3) – warianty profilu meta z innym `perks_owned` (A/B perków na tych samych
    seedach). Każdy wariant → plik `<wynik>/meta/<etykieta>.json` (profil bazowy + `perks_owned`, `perks_paid` {}).
    Kolejność listy = kolejność nakładania (EffectSystem.apply_life_start). Brak pola → jeden wariant (profil)."""
    lists = sc.get("perki")
    if not lists:
        return [(None, meta_label, meta_path)]
    with open(meta_path, encoding="utf-8") as fh:
        base = json.load(fh)
    base = base.get("meta", base)
    out = []
    os.makedirs(meta_dir, exist_ok=True)
    for lst in lists:
        lst = [str(x) for x in (lst or [])]
        tag = "+".join(lst) if lst else "-"
        d = dict(base, perks_owned=lst, perks_paid={})
        # skrót + hash (2026-11-04: długie listy perków ucięte do 120 znaków dawały ten sam plik dla różnych wariantów)
        path = os.path.join(meta_dir, "%s_%s.json" % (re.sub(r"[^A-Za-z0-9_.+-]+", "_", meta_label + "__" + tag)[:80],
                                                      hashlib.sha1(tag.encode("utf-8")).hexdigest()[:10]))
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(d, fh, indent=1)
        out.append(("perki=" + tag, "%s+perki" % meta_label, path))
    return out


def resolve_metas(sc):
    """M5: `meta: {profil: [nowe, konto-srednie, …]}` – kilka profili w jednym scenariuszu (oś wariantu `meta=<x>`).
    Jeden profil → [(None, etykieta, ścieżka)] (etykieta wariantu bez zmian – zgodność z wcześniejszymi wynikami)."""
    meta = sc.get("meta") or {"profil": "nowe"}
    if isinstance(meta, dict) and isinstance(meta.get("profil"), list):
        out = []
        for prof in meta["profil"]:
            label, path = resolve_meta(dict(sc, meta={"profil": prof}))
            out.append(("meta=" + label, label, path))
        return out
    label, path = resolve_meta(sc)
    return [(None, label, path)]


def build_runs(sc, mode, meta_dir=None):
    metas = []
    for mtag, meta_label, meta_path in resolve_metas(sc):
        for mv, m_label, m_path in meta_variants(sc, meta_label, meta_path,
                                                 meta_dir or os.path.join(RESULTS, ".meta")):
            if mtag:
                mv = mtag if not mv else "%s,%s" % (mtag, mv)
            metas.append((mv, m_label, m_path))
    chars = sc.get("postacie") or ["condemned"]
    bots = sc.get("boty") or ["losowy"]
    lives = sc.get("zycia_na_sesje", 1)
    if not isinstance(lives, int):
        raise SystemExit("zycia_na_sesje=%r: kampanie `do_finalu` od M9" % lives)
    repeat = bool(sc.get("determinizm", False))
    runs = []
    for (mv, m_label, m_path), ov, char, bot in itertools.product(metas, override_variants(sc), chars, bots):
        if bot not in BOT_IDS:
            raise SystemExit("nieznany bot `%s` (tools/sim/bots.md)" % bot)
        label = variant_label(ov)
        if ov.get("_meta"):  # M9: wariant z własnym profilem meta (np. `zycie-d7` = konto-srednie w scenariuszu konta późnego)
            m_label, m_path = resolve_meta(dict(sc, meta={"profil": str(ov["_meta"])}))
        if mv:
            label = mv if not ov else "%s,%s" % (mv, label)
        for seed in seeds_for(sc, mode):
            for rep in ([0, 1] if repeat else [0]):
                runs.append({
                    # M7: `nadpisania_stale` – nadpisania gry dla każdego przebiegu, poza etykietą wariantu (izolacja
                    # starszych regresji od reguł nowego kamienia bez zmiany etykiet i porównań, np. Piec 0 s w m2–m6)
                    "variant": label, "overrides": dict(dict(sc.get("nadpisania_stale") or {}), **ov),
                    "character": char, "bot": bot,
                    # M9 (Q-175): `krag` 0 (domyślnie) = Krąg z Meta.circle_unlocked (po wygranej – następny); n > 0 – jawny
                    "seed": seed, "rep": rep, "lives": lives, "circle": int(ov.get("_krag", sc.get("krag", 0))),  # M11: `_krag` w wariancie
                    "meta_label": m_label, "meta_path": m_path,
                    "max_ticks": sc.get("max_ticks"),
                    "allow_debug": bool(sc.get("pozwol_debug", False)),
                    # M11: `pozwol_zablokowane` → --allow-locked (domyślnie: tak, gdy postać ≠ condemned – macierz postać × bot;
                    # kampania odblokowań gra Skazańcem bez flagi, więc zablokowana postać = kod 2)
                    "allow_locked": bool(sc.get("pozwol_zablokowane", char != "condemned")),
                    # M4: parametry botów strategii dla całego scenariusza (BT_BOT_PARAMS), bez wpływu na etykietę –
                    # np. `parametry_bota: {economy: {}}` = bot bez Lady (regresje M2–M3 izolują swoje systemy)
                    "bot_params": dict(sc.get("parametry_bota") or {}),
                })
    return runs


def run_tag(r):
    safe = re.sub(r"[^A-Za-z0-9_.=-]+", "_", r["variant"])
    if len(safe) > 120:  # 2026-11-04: nazwa pliku > 255 znaków (długie listy perków) → kod 3 runnera
        safe = "%s_%s" % (safe[:100], hashlib.sha1(r["variant"].encode("utf-8")).hexdigest()[:10])
    return "%s__%s__%s__s%d%s" % (safe, r["character"], r["bot"], r["seed"], "_rep" if r["rep"] else "")


def run_one(r, godot, ev_dir):
    log_path = os.path.join(ev_dir, run_tag(r) + ".jsonl")
    cmd = [godot, "--headless", "--path", ROOT, "-s", RUNNER, "--", "--sim",
           "--seed=%d" % r["seed"], "--lives=%d" % r["lives"], "--bot=%s" % BOT_IDS[r["bot"]],
           "--log-events=%s" % log_path, "--meta=%s" % r["meta_path"],
           "--character=%s" % r["character"], "--circle=%d" % r["circle"]]
    if r.get("allow_debug"):
        cmd.append("--allow-debug")
    if r.get("allow_locked"):
        cmd.append("--allow-locked")
    if r.get("max_ticks"):
        cmd.append("--max-ticks=%d" % int(r["max_ticks"]))
    bot_params = dict(r.get("bot_params") or {})
    for k, v in sorted(r["overrides"].items()):
        if k.startswith("_"):  # metadane wariantu (`_etykieta`)
            continue
        if k.startswith(BOT_PARAM_PREFIX):  # parametr zachowania bota (sim/boty/<profil>.json), nie gry
            bot_params[k[len(BOT_PARAM_PREFIX):]] = v
            continue
        cmd.append("--override=%s=%s" % (k, json.dumps(v)))
    env = dict(os.environ)
    env.pop("BT_BOT_PARAMS", None)
    if bot_params:
        env["BT_BOT_PARAMS"] = json.dumps(bot_params)
    t0 = time.time()
    proc = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, env=env)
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


def analyse(results, wanted, seed_alarm=True, by_life=False, known_rejects=None):
    """Per sesja i per życie: metryki + alarmy M0 (od M2: seed bez wpływu na grę = alarm)."""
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
            srow.update(metrics.expand(name, fn(events, res["summary"], info)))  # M11: słownikowe → `nazwa.klucz`
        sess_rows.append(srow)
        tag = run_tag(res)
        if res["exit_code"] != 0:
            alarms.append("KOD %d (%s): %s – %s" % (res["exit_code"], EXIT_NAMES.get(res["exit_code"], "?"),
                                                    tag, res["stderr"].splitlines()[-1:] or ""))
        if not events:
            alarms.append("PUSTY DZIENNIK: %s" % tag)
        clamped = res["summary"].get("clamped") or {}
        if clamped and not res["rep"]:
            alarms.append("PRZYCIĘTE NADPISANIE (stat min/max, sweep płaski): %s – %s" % (
                tag, ", ".join("%s: żądane %s → użyte %s" % (k, v[0], v[1]) for k, v in sorted(clamped.items()))))
        if srow.get("lives_ok") == 0.0 and res["exit_code"] == 0:
            alarms.append("NIEPEŁNE ŻYCIA (start/settled/summary ≠ --lives): %s" % tag)
        if res["rep"]:
            continue  # powtórka służy tylko do kontroli determinizmu
        by_life = metrics.split_by_life(events)
        for i, ls in enumerate(res["summary"].get("lives", [])):
            life_no = int(ls.get("life", i + 1))
            lrow = {k: res[k] for k in ("variant", "character", "bot", "seed")}
            lrow.update({"life": life_no, "life_seed": ls.get("seed"), "reason": ls.get("reason"),
                         "_ov": tuple(sorted(res["overrides"].items()))})
            for name, fn in metrics.LIFE_METRICS.items():
                lrow.update(metrics.expand(name, fn(by_life.get(life_no, []), ls)))
            life_rows.append(lrow)
            if lrow.get("actions_rejected"):
                # M7: `odrzucenia_znane: {bot: {max: n, q: "Q-…"}}` – znany błąd bota (prośba w KOLEJKA) → uwaga, nie alarm
                kr = (known_rejects or {}).get(res["bot"]) or {}
                if kr and lrow["actions_rejected"] <= float(kr.get("max", 0)):
                    notes.append("odrzucone akcje bota (%d) – znany błąd %s: %s życie %d" % (
                        lrow["actions_rejected"], kr.get("q", "?"), tag, life_no))
                else:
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
                if seed_alarm:
                    alarms.append("SEED NIE ZMIENIA GRY: %s – seedy %s: dziennik identyczny po usunięciu pól `seed` "
                                  "(od M2 Zsyp i Próba losują)" % (glabel, seeds))
                    continue
                notes.append("%s – seedy %s: dziennik identyczny po usunięciu pól `seed` "
                             "(seed nie zmienia przebiegu gry; w M0 oczekiwane – gra jeszcze nie losuje)"
                             % (glabel, seeds))
    checks = {"determinism_pairs": det_checked, "seed_groups": len(groups),
              "seed_raw_duplicates": seed_raw_dupes, "seed_content_duplicates": seed_content_dupes}

    # agregaty per wariant × postać × bot
    aggs = {}
    # metryki słownikowe: brak klucza (np. źródło piasku, którego w tym życiu nie było) = 0
    dict_cols = sorted({c for r in life_rows for c in r
                        if "." in c and c.split(".", 1)[0] in metrics.LIFE_METRICS})
    for r in life_rows:
        for c in dict_cols:
            r.setdefault(c, 0.0)
    id_cols = ("variant", "character", "bot", "seed", "life", "life_seed", "reason", "_ov")
    for lrow in life_rows:
        g = "%s | %s | %s" % (lrow["variant"], lrow["character"], lrow["bot"])
        if by_life:  # kampania (M3): krzywa po numerze życia – osobna grupa na każde życie
            g += " | L%02d" % int(lrow["life"])
        aggs.setdefault(g, {})
        for col, v in lrow.items():
            if col not in id_cols:
                aggs[g].setdefault(col, []).append(v)
    for srow in sess_rows:
        if srow["rep"]:
            continue
        g = "%s | %s | %s" % (srow["variant"], srow["character"], srow["bot"])
        if by_life:
            g += " | sesja"
        aggs.setdefault(g, {})
        for col, v in srow.items():
            if col.split(".", 1)[0] in metrics.SESSION_METRICS:
                aggs[g].setdefault(col, []).append(v)
    agg_out = {g: {m: metrics.aggregate(v) for m, v in ms.items()} for g, ms in aggs.items()}
    return life_rows, sess_rows, alarms, notes, checks, agg_out


# Cele D7 (skill `balans`; od M13 sim/cele.yaml): numer życia → zakres life_length_s. Tylko logowane.
CELE_D7_LIFE = {1: ("life_1_s", 180, 240), 5: ("life_5_s", 360, 480), 10: ("life_10_s", 600, 900)}


def expand_wanted(wanted, aggs):
    """Nazwy metryk ze scenariusza → kolumny (metryka słownikowa → wszystkie `nazwa.klucz`)."""
    present = []
    for ms in aggs.values():
        for c in ms:
            if c not in present:
                present.append(c)
    out = []
    for m in wanted:
        cols = [c for c in present if c == m or c.startswith(m + ".")]
        cols = sorted(cols, key=lambda c: (c != m, not c.endswith(".total"), c))
        out += [c for c in (cols or [m]) if c not in out]
    return out


def _fit(xs, ys):
    """Najmniejsze kwadraty y = a·x + b; zwraca (a, b, r2)."""
    n = len(xs)
    mx, my = sum(xs) / n, sum(ys) / n
    sxx = sum((x - mx) ** 2 for x in xs)
    sxy = sum((x - mx) * (y - my) for x, y in zip(xs, ys))
    syy = sum((y - my) ** 2 for y in ys)
    a = sxy / sxx if sxx else 0.0
    b = my - a * mx
    r2 = (sxy * sxy / (sxx * syy)) if sxx and syy else 1.0
    return a, b, r2


def character_deltas(sc, life_rows):
    """M11 (H4): `delta_postaci: {metryka: life_length_s, odniesienie: condemned, prog: 0.10, zycie: n|null,
    alarm: false}` – dla każdej grupy wariant × bot (× numer życia): mediana metryki postaci / odniesienia − 1 oraz
    mediana ilorazów par (ten sam seed i życie – szum seedów ±30–60% się znosi). Poza progiem → uwaga „H4”
    (z `alarm: true` – alarm). Wynik: wynik.json → `delta_postaci`."""
    cfg = sc.get("delta_postaci")
    if not cfg:
        return {}, [], []
    m = cfg.get("metryka", "life_length_s")
    ref = cfg.get("odniesienie", "condemned")
    thr = float(cfg.get("prog", 0.10))
    life_f = cfg.get("zycie")
    cells = {}
    for r in life_rows:
        if life_f is not None and int(r.get("life", 0)) != int(life_f):
            continue
        v = r.get(m)
        if v is None:
            continue
        g = (r["variant"], r["bot"])
        cells.setdefault(g, {}).setdefault(r["character"], {})[(r["seed"], int(r.get("life", 0)))] = float(v)
    out, alarms, notes = {}, [], []
    for (var, bot), chars in sorted(cells.items()):
        base = chars.get(ref)
        if not base:
            continue
        bmed = statistics.median(base.values())
        row = {}
        for c, vals in sorted(chars.items()):
            pairs = [vals[k] / base[k] for k in vals if k in base and base[k] > 0]
            med = statistics.median(vals.values())
            pr = statistics.median(pairs) - 1.0 if pairs else None
            d = {"median": round(med, 1), "ref_median": round(bmed, 1), "n": len(vals),
                 "delta_median_pct": round(med / bmed - 1.0, 4) if bmed else None,
                 "delta_pairs_pct": round(pr, 4) if pr is not None else None,
                 "pairs_q1": round(statistics.quantiles(pairs, n=4, method="inclusive")[0] - 1.0, 4) if len(pairs) > 1 else None,
                 "pairs_q3": round(statistics.quantiles(pairs, n=4, method="inclusive")[2] - 1.0, 4) if len(pairs) > 1 else None}
            row[c] = d
            if c != ref and pr is not None and abs(pr) > thr:
                msg = "H4 %s | %s | %s: %s par %+.1f%% (mediany %s vs %s s, n %d) poza ±%d%%" % (
                    var, bot, c, m, 100 * pr, metrics.fmt_num(round(med)), metrics.fmt_num(round(bmed)), len(pairs),
                    round(100 * thr))
                (alarms if cfg.get("alarm") else notes).append(msg)
        out["%s | %s" % (var, bot)] = row
    return out, alarms, notes


def scenario_checks(sc, life_rows, sess_rows=None):
    """Kontrole ze scenariusza (sim/KATALOG.md): `kontrole` (zakres metryki na każde życie → alarm; metryka sesji
    z `metrics.SESSION_METRICS` → na każdą sesję, M12/Q-249), `liniowosc` (metryka vs wartość nadpisania → alarm),
    `cele` (D7 – tylko uwaga)."""
    alarms, notes, info = [], [], []
    sess_rows = [dict(r, life="sesja") for r in (sess_rows or []) if not r.get("rep")]
    def match(r, k):
        bots = k.get("bot")
        if bots is not None and r["bot"] not in (bots if isinstance(bots, list) else [bots]):
            return False
        chars = k.get("postac")  # M11: kontrola tylko dla postaci (id albo lista)
        if chars is not None and r["character"] not in (chars if isinstance(chars, list) else [chars]):
            return False
        life = k.get("zycie")  # M3: kontrola tylko na danym numerze życia (int albo lista)
        if life is not None and int(r.get("life", 0)) not in (life if isinstance(life, list) else [life]):
            return False
        part = k.get("wariant_zawiera")  # M3: podciąg etykiety wariantu (np. jedna oś iloczynu nadpisań)
        if part is not None and part not in r["variant"]:
            return False
        var = k.get("wariant")
        return var is None or r["variant"] == var

    for k in sc.get("kontrole") or []:
        m, lo, hi = k["metryka"], k["zakres"][0], k["zakres"][1]
        bad, n, none = [], 0, 0
        rows = sess_rows if m.split(".", 1)[0] in metrics.SESSION_METRICS and k.get("zycie") is None else life_rows
        for r in rows:
            if m not in r or not match(r, k):
                continue
            v = r[m]
            if v is None:
                none += 1
                if k.get("wymagana", True):
                    bad.append((r, None))
                continue
            n += 1
            if not (lo <= v <= hi):
                bad.append((r, v))
        if n == 0 and none == 0:
            alarms.append("KONTROLA %s: brak metryki w danych" % m)
            continue
        info.append("%s%s%s%s ∈ [%s, %s]: %d/%d " % (m, (" (%s)" % k["bot"]) if k.get("bot") else "",
                                                    (" [%s]" % k["wariant_zawiera"]) if k.get("wariant_zawiera") else "",
                                                    (" życie %s" % k["zycie"]) if k.get("zycie") is not None else "", lo, hi,
                                                    n + none - len(bad), n + none) + ("sesji OK" if rows is sess_rows else "żyć OK"))
        for r, v in bad[:5]:
            alarms.append("%s: %s = %s poza [%s, %s] (%s, seed %s, życie %s)%s" % (
                k.get("nazwa", "KONTROLA"), m, "brak" if v is None else metrics.fmt_num(v), lo, hi,
                r["variant"], r["seed"], r["life"], " – " + k["opis"] if k.get("opis") else ""))
        if len(bad) > 5:
            alarms.append("… i %d kolejnych naruszeń %s" % (len(bad) - 5, m))
    # pule: Σ licznik / Σ mianownik (opcjonalnie − Σ odjemna / Σ mianownik) na grupę wariant × bot – dla
    # rzadkich zdarzeń (Próba, rozkład Ciężarów), gdzie pojedyncze życie to szum
    # `grupuj: wariant` – jedna pula na wariant (wszystkie boty z filtra razem); `sigma: N` – zakres ± N·σ
    # wokół 0 (częstość − szansa; σ = sqrt(p̄(1−p̄)/n)) zamiast stałego `zakres` – regresja na małych n
    for k in sc.get("pule") or []:
        lo, hi = k.get("zakres", [float("-inf"), float("inf")])
        groups = {}
        for r in life_rows:
            if match(r, k):
                botlab = "+".join(k["bot"]) if isinstance(k.get("bot"), list) else (k.get("bot") or "wszystkie")
                # M8: `grupuj: wszystko` – jedna pula na cały scenariusz (próg „% żyć” przy małym n na wariant)
                gk = ("wszystkie warianty", botlab) if k.get("grupuj") == "wszystko" else \
                    (r["variant"], botlab) if k.get("grupuj") == "wariant" else (r["variant"], r["bot"])
                groups.setdefault(gk, []).append(r)
        if not groups:
            alarms.append("PULA %s: brak danych" % k.get("nazwa", "?"))
        for (var, bot), rows in sorted(groups.items()):
            den = sum(float(r.get(k["mianownik"]) or 0) for r in rows)
            num = sum(float(r.get(k["licznik"]) or 0) for r in rows)
            sub = sum(float(r.get(k["odjemna"]) or 0) for r in rows) if k.get("odjemna") else 0.0
            if den < k.get("min_mianownik", 1):
                alarms.append("PULA %s · %s · %s: za mało danych (%s = %d < %d)" % (
                    k.get("nazwa", "?"), var, bot, k["mianownik"], den, k.get("min_mianownik", 1)))
                continue
            v = (num - sub) / den
            se = ""
            if k.get("odjemna"):  # częstość vs szansa: błąd standardowy ≈ sqrt(p(1−p)/n)
                pbar = sub / den
                sig = (pbar * (1 - pbar) / den) ** 0.5
                se = ", 1σ ≈ %.4f" % sig
                if k.get("sigma"):
                    lo, hi = -float(k["sigma"]) * sig, float(k["sigma"]) * sig
            info.append("pula %s · %s · %s: %.4f ∈ [%.4g, %.4g] (n = %d%s)" % (
                k.get("nazwa", "?"), var, bot, v, lo, hi, den, se))
            if not lo <= v <= hi:
                alarms.append("%s: %.4f poza [%.4g, %.4g] (%s, %s, n = %d)" % (
                    k.get("nazwa", "PULA"), v, lo, hi, var, bot, den))
    lin = sc.get("liniowosc")
    if lin:
        key, m = lin["nadpisanie"], lin["metryka"]
        pts = [(float(dict(r["_ov"])[key]), float(r[m])) for r in life_rows
               if r.get(m) is not None and key in dict(r["_ov"])]
        if len(pts) < 2:
            alarms.append("LINIOWOŚĆ %s: za mało punktów" % m)
        else:
            a, b, r2 = _fit([p[0] for p in pts], [p[1] for p in pts])
            lo, hi = lin.get("nachylenie", [0.0, float("inf")])
            info.append("liniowość %s vs %s: nachylenie %.4f, wyraz wolny %.2f, R² %.5f (%d punktów)" % (
                m, key, a, b, r2, len(pts)))
            if not (lo <= a <= hi) or r2 < lin.get("r2_min", 0.0):
                alarms.append("LINIOWOŚĆ %s vs %s: nachylenie %.4f (cel %s–%s), R² %.5f (min %s)" % (
                    m, key, a, lo, hi, r2, lin.get("r2_min", 0.0)))
    if "life_length_s" in (sc.get("cele") or []):
        groups = sorted({(r["variant"], r["bot"]) for r in life_rows})
        for life_no, (cel, lo, hi) in sorted(CELE_D7_LIFE.items()):
            for var, bot in groups:
                vals = sorted(r["life_length_s"] for r in life_rows if r["life"] == life_no
                              and (r["variant"], r["bot"]) == (var, bot) and r.get("life_length_s") is not None)
                if not vals:
                    continue
                out = sum(1 for v in vals if not lo <= v <= hi)
                notes.append("cel D7 %s [%d–%d] s · %s · %s: mediana %s, poza celem %d/%d (tylko logowane)" % (
                    cel, lo, hi, var, bot, metrics.fmt_num(metrics.aggregate(vals)["median"]), out, len(vals)))
    return alarms, notes, info


def previous_result(name, current_dir):
    if not os.path.isdir(RESULTS):
        return None, None
    pat = re.compile(r"^(\d{4}-\d{2}-\d{2})(?:-(\d+))?-" + re.escape(name) + "$")
    cands = sorted((d for d in os.listdir(RESULTS)
                    if pat.match(d) and os.path.join(RESULTS, d) != current_dir),
                   key=lambda d: (pat.match(d).group(1), int(pat.match(d).group(2) or 1)))
    for d in reversed(cands):
        p = os.path.join(RESULTS, d, "wynik.json")
        if os.path.exists(p):
            with open(p, encoding="utf-8") as fh:
                return d, json.load(fh)
    return None, None


KEEP_FILES = ("podsumowanie.md", "wynik.json", "scenariusz.yaml")


def purge_raw(out_dir):
    """Do końca MVP (decyzja autora 2026-11-02): w wyniku zostają podsumowanie.md, wynik.json
    (agregaty do porównań) i scenariusz.yaml; dzienniki JSONL, meta/ i surowe CSV – kasowane."""
    for name in os.listdir(out_dir):
        if name in KEEP_FILES:
            continue
        path = os.path.join(out_dir, name)
        if os.path.isdir(path):
            shutil.rmtree(path)
        else:
            os.remove(path)


def write_csv(path, rows):
    if not rows:
        open(path, "w").close()
        return
    cols = []
    for r in rows:  # unia kolumn (metryki słownikowe mają różne klucze w różnych życiach)
        for k in r:
            if k not in cols:
                cols.append(k)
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
    ap.add_argument("--nadpisz", action="store_true", help="nadpisz dzisiejszy wynik tej nazwy zamiast <data>-<n>-")
    ap.add_argument("--stan", action="store_true", help="porównaj grę z sim/stan_silnika.json")
    ap.add_argument("--zapisz", action="store_true", help="z --stan: zapisz bieżący odcisk")
    ap.add_argument("--zachowaj-dzienniki", action="store_true",
                    help="zostaw dane.csv, sesje.csv, zdarzenia/*.jsonl i meta/ (domyślnie kasowane po metrykach)")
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
    stamp = datetime.date.today().isoformat()
    out_dir = os.path.join(RESULTS, "%s-%s" % (stamp, sc["nazwa"]))
    if not a.estimate and not a.nadpisz:
        n = 2  # starych wyników nie kasujemy: kolejny przebieg tego dnia → <data>-<n>-<nazwa>
        while os.path.isdir(out_dir):
            out_dir = os.path.join(RESULTS, "%s-%d-%s" % (stamp, n, sc["nazwa"]))
            n += 1
    ev_dir = os.path.join(out_dir, "zdarzenia")
    if a.estimate:
        ev_dir = os.path.join(out_dir + "-szacunek", "zdarzenia")
    if os.path.isdir(os.path.dirname(ev_dir)):
        shutil.rmtree(os.path.dirname(ev_dir))
    os.makedirs(ev_dir)
    runs = build_runs(sc, mode, os.path.join(os.path.dirname(ev_dir), "meta"))
    jobs = max(1, min(10, a.jobs or max(1, (os.cpu_count() or 2) - 1), len(runs)))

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

    life_rows, sess_rows, alarms, notes, checks, aggs = analyse(
        results, wanted, seed_alarm=bool(sc.get("seed_zmienia_gre", True)),
        by_life=bool(sc.get("grupuj_po_zyciu", False)), known_rejects=sc.get("odrzucenia_znane"))
    sc_alarms, sc_notes, sc_info = scenario_checks(sc, life_rows, sess_rows)
    alarms += sc_alarms
    notes += sc_notes
    wanted = expand_wanted(wanted, aggs)
    # M8: `sumy: [metryka, …]` – Σ kolumn metryki (także słownikowych `metryka.klucz`) na grupę wariant × postać × bot
    # (stres 10 000 Kopert: rozkład vs wagi, martwe karty – wynik.json bez dzienników, D76)
    sums = {}
    for m in sc.get("sumy") or []:
        for r in life_rows:
            g = "%s | %s | %s" % (r["variant"], r["character"], r["bot"])
            for col, v in r.items():
                if (col == m or col.startswith(m + ".")) and isinstance(v, (int, float)):
                    sums.setdefault(g, {})
                    sums[g][col] = sums[g].get(col, 0.0) + float(v)
    # M8: `wiersze: [metryka, …]` – wartości per życie (wariant, bot, seed, życie) w wynik.json – pary A/B na tych samych
    # seedach bez dane.csv (D76: zostają tylko scenariusz, wynik, podsumowanie)
    rows_out = []
    if sc.get("wiersze"):
        for r in life_rows:
            row = {k: r.get(k) for k in ("variant", "character", "bot", "seed", "life")}  # M11: + postać
            for m in sc["wiersze"]:
                for col, v in r.items():
                    if col == m or col.startswith(m + "."):
                        row[col] = v
            rows_out.append(row)
    deltas, d_alarms, d_notes = character_deltas(sc, life_rows)
    alarms += d_alarms
    notes += d_notes
    for r in life_rows:
        r.pop("_ov", None)
    if data_hashes() != hashes_before:
        alarms.append("PLIKI data/ ZMIENIŁY SIĘ W TRAKCIE SYMULACJI (nadpisania mają być tylko w pamięci)")

    shutil.copy(a.scenario, os.path.join(out_dir, "scenariusz.yaml"))
    if a.zachowaj_dzienniki:
        write_csv(os.path.join(out_dir, "dane.csv"), life_rows)
        write_csv(os.path.join(out_dir, "sesje.csv"), sess_rows)
    fp = fingerprint()
    wynik = {"nazwa": sc["nazwa"], "data": stamp, "tryb": mode, "commit": fp["commit"],
             "dirty": fp["dirty"], "przebiegi": len(runs), "procesy": jobs,
             "czas_s": round(elapsed, 2), "seedy": sorted({r["seed"] for r in runs}),
             "wall_s_sesja": metrics.aggregate([r["wall_s"] for r in sess_rows]),  # wydajność bez sesje.csv
             "agregaty": aggs, "sumy": sums, "wiersze": rows_out, "delta_postaci": deltas, "kontrole": checks, "kontrole_scenariusza": sc_info,
             "alarmy": alarms, "uwagi": notes,
             "werdykt": "PRZECHODZI" if not alarms else "ALARM"}
    with open(os.path.join(out_dir, "wynik.json"), "w", encoding="utf-8") as fh:
        json.dump(wynik, fh, indent=2, ensure_ascii=False)
        fh.write("\n")

    prev_name, prev = (None, None) if a.no_compare else previous_result(sc["nazwa"], out_dir)
    md = render_summary(sc, wynik, wanted, prev_name, prev)
    with open(os.path.join(out_dir, "podsumowanie.md"), "w", encoding="utf-8") as fh:
        fh.write(md)
    if not a.zachowaj_dzienniki:
        purge_raw(out_dir)
    print(render_console(sc, wynik, wanted, prev_name, prev))
    print("→ %s%s" % (os.path.relpath(out_dir, ROOT),
                      "" if a.zachowaj_dzienniki else "  (dzienniki skasowane; pełny zapis: --zachowaj-dzienniki)"))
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
    lines += ["kontrola: " + x for x in w.get("kontrole_scenariusza", [])]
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
           "- Czas procesu na sesję: %s s" % metrics.fmt_agg(w.get("wall_s_sesja") or {}),
           "- Gra: commit `%s`%s · profil meta `%s` · Krąg %s" % (
               w["commit"], " + niezacommitowane zmiany w data/scripts/scenes" if w["dirty"] else "",
               (sc.get("meta") or {"profil": "nowe"}), sc.get("krag", 1)),
           "", "## Metryki (mediana ± IQR [min–max])", "", _table(w, wanted, prev), "",
           "## Kontrole", ""]
    k = w["kontrole"]
    out += ["- Determinizm (ten sam seed dwa razy → identyczny dziennik bajt w bajt): %d par sprawdzonych" % k["determinism_pairs"],
            "- Różne seedy → różne dzienniki (surowo): %d grup, duplikatów %d" % (k["seed_groups"], k["seed_raw_duplicates"]),
            "- Różne seedy → różny przebieg (bez pól `seed`): duplikatów %d" % k["seed_content_duplicates"]]
    out += ["- " + x for x in w.get("kontrole_scenariusza", [])]
    if w.get("delta_postaci"):
        cfg = sc.get("delta_postaci") or {}
        out += ["", "## H4 – postać vs %s (%s, mediana par tego samego seeda; ±%d%%)" % (
            cfg.get("odniesienie", "condemned"), cfg.get("metryka", "life_length_s"), round(100 * float(cfg.get("prog", 0.1)))), "",
                "| wariant · bot | postać | mediana | odniesienie | Δ median | Δ par [Q1–Q3] | n |", "| --- | --- | --- | --- | --- | --- | --- |"]
        pct = lambda x: "–" if x is None else ("%+.1f%%" % (100 * x)).replace(".", ",")  # noqa: E731
        for g, row in sorted(w["delta_postaci"].items()):
            for c, d in sorted(row.items()):
                out.append("| %s | %s | %s | %s | %s | %s [%s – %s] | %d |" % (
                    g, c, metrics.fmt_num(d["median"]), metrics.fmt_num(d["ref_median"]), pct(d["delta_median_pct"]),
                    pct(d["delta_pairs_pct"]), pct(d["pairs_q1"]), pct(d["pairs_q3"]), d["n"]))
    out += ["", "## Alarmy", ""]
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
