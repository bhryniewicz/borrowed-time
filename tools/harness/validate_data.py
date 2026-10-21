"""Walidator danych gry: zasoby .tres w data/ (przez Godota) + teksty localization/strings.csv.

Dane gry są w .tres (decyzja D-005). Sprawdzenia ogólne i per klasa robi
tools/harness/validate_data.gd uruchamiany headless; tutaj: CSV, zakaz JSON w data/,
uruchomienie Godota i zebranie wyników. Przy okazji powstaje eksport danych dla symulatora:
.godot/harness/data.json.

Użycie: python3 tools/harness/validate_data.py [-q]
Kod wyjścia 1, gdy są błędy.
"""
from __future__ import annotations

import csv
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import ROOT, Report, setup_stdout  # noqa: E402

KEY_RE = re.compile(r"^[A-Z][A-Z0-9_]*$")
CSV_PATH = ROOT / "localization/strings.csv"
EXPORT_PATH = ROOT / ".godot/harness/data.json"


def check_locale(rep: Report) -> set[str]:
    keys: set[str] = set()
    if not CSV_PATH.exists():
        rep.error("brak localization/strings.csv")
        return keys
    with open(CSV_PATH, encoding="utf-8", newline="") as f:
        rows = list(csv.reader(f))
    if not rows or rows[0][:3] != ["keys", "pl", "en"]:
        rep.error("strings.csv: nagłówek musi być 'keys,pl,en'")
        return keys
    width = len(rows[0])
    for n, row in enumerate(rows[1:], start=2):
        if not row:
            continue
        if len(row) != width:
            rep.error(f"strings.csv linia {n}: {len(row)} kolumn zamiast {width} (przecinek w tekście? użyj cudzysłowu)")
            continue
        key = row[0]
        if not KEY_RE.match(key):
            rep.error(f"strings.csv linia {n}: klucz '{key}' musi być WIELKIMI_LITERAMI")
        if key in keys:
            rep.error(f"strings.csv: zdublowany klucz '{key}'")
        keys.add(key)
        for lang, text in zip(rows[0][1:], row[1:]):
            if not text.strip():
                (rep.error if lang == "pl" else rep.warn)(f"strings.csv: '{key}' bez tekstu '{lang}'")
    return keys


def check_no_json(rep: Report):
    data = ROOT / "data"
    for p in sorted(data.rglob("*.json")) if data.exists() else []:
        rep.error(f"{p.relative_to(ROOT)}: dane gry tylko jako .tres (D-005) – przenieś do zasobu")


def run_godot(rep: Report):
    from run_godot_tests import find_godot

    if not (ROOT / "project.godot").exists():
        rep.info("POMINIĘTE: brak project.godot")
        return
    godot = find_godot()
    if not godot:
        rep.warn("POMINIĘTE .tres: nie znaleziono Godota (ustaw GODOT_BIN)")
        return
    EXPORT_PATH.parent.mkdir(parents=True, exist_ok=True)
    cmd = [godot, "--headless", "--path", str(ROOT), "--script", "res://tools/harness/validate_data.gd",
           "--", "--export", str(EXPORT_PATH)]
    try:
        proc = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=300)
    except subprocess.TimeoutExpired:
        rep.error("walidator Godota przekroczył 5 minut")
        return
    for line in (proc.stdout + proc.stderr).splitlines():
        if line.startswith("HARNESS|"):
            _, level, msg = line.split("|", 2)
            {"ERROR": rep.error, "WARN": rep.warn}.get(level, rep.info)(msg)
        elif "SCRIPT ERROR" in line or "Parse Error" in line or line.startswith("ERROR:"):
            rep.error("Godot: " + line.strip())


def run(verbose: bool = True) -> Report:
    rep = Report("Dane")
    check_locale(rep)
    check_no_json(rep)
    run_godot(rep)
    return rep


if __name__ == "__main__":
    setup_stdout()
    r = run()
    print(r.render(verbose="-q" not in sys.argv))
    sys.exit(0 if r.ok else 1)
