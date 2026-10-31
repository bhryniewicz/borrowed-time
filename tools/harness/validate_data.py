"""Część `dane`: JSON-y w data/, rejestry, manifest grafik, teksty, .tres przez Godota.

Użycie: python3 tools/harness/validate_data.py [--no-godot]
Kod wyjścia 1, gdy są błędy.
"""
from __future__ import annotations

import csv
import json
import sys
from pathlib import Path
from typing import Dict, List, Optional, Tuple

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import ROOT, Report, config, godot_preflight, godot_script_errors, rel, run_cmd, setup_stdout  # noqa: E402

REGISTRIES = {"data/stats.json": "stats", "data/effects_catalog.json": "effects"}
ASSET_STATUSES = ("ok", "placeholder", "missing")
EFFECT_STATUSES = ("planned", "implemented")
STRINGS_CSV = "locale/strings.csv"


def _parse_all_json(rep: Report) -> Dict[str, object]:
    parsed: Dict[str, object] = {}
    data = ROOT / "data"
    if not data.is_dir():
        rep.error("brak katalogu data/ (powstaje w M0 – Mechanik)")
        return parsed
    for p in sorted(data.rglob("*.json")):
        try:
            parsed[rel(p)] = json.loads(p.read_text(encoding="utf-8"))
        except Exception as exc:
            rep.error(f"{rel(p)}: błędny JSON ({exc})")
    rep.info(f"plików JSON w data/: {len(parsed)}")
    return parsed


def _schema_fields(schema) -> Tuple[List[str], Dict[str, List[str]]]:
    """Ze schematu wpisu: (pola wymagane, {pole: dozwolone wartości}).

    Słownik pole→typ: wymagane są pola o wartości różnej od null; wartość tekstowa "a|b|c"
    (bez spacji) to enum. Lista nazw: wszystkie wymagane. `_required`/`_optional` nadpisują.
    """
    required: List[str] = []
    enums: Dict[str, List[str]] = {}
    if isinstance(schema, list):
        return [str(x) for x in schema if not str(x).startswith("_")], enums
    if not isinstance(schema, dict):
        return required, enums
    optional = set(schema.get("_optional", []) or [])
    for k, v in schema.items():
        if k.startswith("_"):
            continue
        if isinstance(v, str) and "|" in v and " " not in v:
            enums[k] = v.split("|")
        if v is not None and k not in optional:
            required.append(k)
    if isinstance(schema.get("_required"), list):
        required = [str(x) for x in schema["_required"]]
    return required, enums


def _check_registry(rep: Report, path: str, key: str, doc) -> None:
    if doc is None:
        rep.error(f"brak {path} (powstaje w M0 – Projektant perków)")
        return
    if not isinstance(doc, dict):
        rep.error(f"{path}: oczekiwany obiekt JSON z '_schema' i '{key}'")
        return
    if "_schema" not in doc:
        rep.error(f"{path}: brak '_schema' (schemat wpisu)")
    if not isinstance(doc.get(key), list):
        rep.error(f"{path}: brak listy '{key}'")
        return
    required, enums = _schema_fields(doc.get("_schema"))
    if key == "effects":
        enums["status"] = list(EFFECT_STATUSES)
    seen: Dict[str, int] = {}
    for i, e in enumerate(doc[key]):
        where = f"{path}: {key}[{i}]"
        if not isinstance(e, dict):
            rep.error(f"{where}: wpis nie jest obiektem")
            continue
        eid = e.get("id")
        if eid:
            where = f"{path}: '{eid}'"
            if eid in seen:
                rep.error(f"{where}: zdublowane id (też {key}[{seen[eid]}])")
            seen[eid] = i
        missing = [f for f in required if f not in e]
        if missing:
            rep.error(f"{where}: brak pól ze schematu: {', '.join(missing)}")
        for f, allowed in enums.items():
            if f in e and e[f] is not None and str(e[f]) not in allowed:
                rep.error(f"{where}: {f}='{e[f]}' spoza {'|'.join(allowed)}")
    rep.info(f"{path}: {len(doc[key])} wpisów")


def _check_balance(rep: Report, doc) -> None:
    if doc is None:
        rep.error("brak data/balance.json (powstaje w M0 – Mechanik)")
        return
    ts = doc.get("time", {}).get("tick_seconds") if isinstance(doc, dict) and isinstance(doc.get("time"), dict) else None
    if not isinstance(ts, (int, float)) or isinstance(ts, bool) or ts <= 0:
        rep.error("data/balance.json: brak liczby > 0 w 'time.tick_seconds'")


def _check_assets(rep: Report, doc) -> None:
    if doc is None:
        rep.error("brak data/assets.json (powstaje w M0 – Grafik)")
        return
    assets = doc.get("assets") if isinstance(doc, dict) else None
    if not isinstance(assets, list):
        rep.error("data/assets.json: brak listy 'assets'")
        return
    seen = set()
    counts = {s: 0 for s in ASSET_STATUSES}
    for i, a in enumerate(assets):
        if not isinstance(a, dict):
            rep.error(f"data/assets.json: assets[{i}] nie jest obiektem")
            continue
        aid = a.get("id")
        where = f"data/assets.json: '{aid}'" if aid else f"data/assets.json: assets[{i}]"
        if not aid:
            rep.error(f"{where}: brak 'id'")
        elif aid in seen:
            rep.error(f"{where}: zdublowane id")
        seen.add(aid)
        st = a.get("status")
        if st not in ASSET_STATUSES:
            rep.error(f"{where}: status '{st}' spoza {'|'.join(ASSET_STATUSES)}")
            continue
        counts[st] += 1
        f = a.get("file") or a.get("path")
        if st in ("ok", "placeholder"):
            if not f:
                rep.error(f"{where}: status '{st}' bez pola 'file'")
            elif not (ROOT / f).exists():
                rep.error(f"{where}: status '{st}', ale brak pliku {f}")
    rep.info("assets.json: " + ", ".join(f"{counts[s]} {s}" for s in ASSET_STATUSES))


def _check_strings(rep: Report) -> None:
    p = ROOT / STRINGS_CSV
    if not p.exists():
        rep.error(f"brak {STRINGS_CSV} (powstaje w M0 – Mechanik)")
        return
    try:
        with open(p, encoding="utf-8", newline="") as f:
            rows = list(csv.reader(f))
    except Exception as exc:
        rep.error(f"{STRINGS_CSV}: nie da się przeczytać ({exc})")
        return
    if not rows or [c.strip().lstrip("﻿") for c in rows[0]] != ["key", "en", "pl"]:
        rep.error(f"{STRINGS_CSV}: nagłówek musi być dokładnie 'key,en,pl' (jest: {','.join(rows[0]) if rows else 'pusto'})")
    seen: Dict[str, int] = {}
    for n, row in enumerate(rows[1:], start=2):
        if not row or not row[0].strip():
            continue
        if len(row) != 3:
            rep.error(f"{STRINGS_CSV}:{n}: {len(row)} kolumn zamiast 3 (przecinek w tekście? użyj cudzysłowu)")
        k = row[0]
        if k in seen:
            rep.error(f"{STRINGS_CSV}:{n}: zdublowany klucz '{k}' (też linia {seen[k]})")
        seen[k] = n
    rep.info(f"{STRINGS_CSV}: {len(seen)} kluczy")


def _check_tres(rep: Report) -> None:
    godot = godot_preflight(rep)
    if not godot:
        return
    t = int(config().get("timeouts_s", {}).get("validate_data", 120))
    code, out, err = run_cmd([godot, "--headless", "--path", str(ROOT), "-s", "res://tools/harness/validate_data.gd"], t)
    if code is None:
        rep.error(f"validate_data.gd: {err}")
        return
    seen_lines = 0
    for line in out.splitlines():
        if not line.startswith("HARNESS|"):
            continue
        seen_lines += 1
        parts = line.split("|", 2)
        level, msg = (parts[1], parts[2]) if len(parts) == 3 else ("INFO", line)
        if level == "ERROR":
            rep.error(f".tres: {msg}")
        elif level == "WARN":
            rep.warn(f".tres: {msg}")
        else:
            rep.info(f".tres: {msg}")
    for e in godot_script_errors(out + "\n" + err):
        rep.error(f"Godot: {e}")
    if seen_lines == 0:
        tail = " | ".join((out + err).strip().splitlines()[-5:])
        rep.error(f"validate_data.gd nic nie wypisał (kod {code}): {tail}")
    elif code != 0 and rep.ok:
        rep.error(f"validate_data.gd zakończył się kodem {code}")


def run(use_godot: bool = True) -> Report:
    rep = Report("dane")
    parsed = _parse_all_json(rep)

    def doc(p: str) -> Optional[object]:
        return parsed.get(p) if p in parsed else None

    for path, key in REGISTRIES.items():
        if (ROOT / path).exists() and path not in parsed:
            continue  # błąd parsowania już zgłoszony
        _check_registry(rep, path, key, doc(path))
    if not ((ROOT / "data/balance.json").exists() and "data/balance.json" not in parsed):
        _check_balance(rep, doc("data/balance.json"))
    if not ((ROOT / "data/assets.json").exists() and "data/assets.json" not in parsed):
        _check_assets(rep, doc("data/assets.json"))
    _check_strings(rep)
    if use_godot:
        _check_tres(rep)
    rep.summary = f"{len(parsed)} JSON"
    return rep


if __name__ == "__main__":
    setup_stdout()
    r = run(use_godot="--no-godot" not in sys.argv)
    print(r.render())
    sys.exit(0 if r.ok else 1)
