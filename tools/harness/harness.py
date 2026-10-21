"""Jedno wejście do wszystkich sprawdzeń.

Użycie: python3 tools/harness/harness.py [all|dane|grafika|sym|testy|gd] [-q]
  all      – wszystko (domyślnie)
  dane     – JSON-y, teksty, manifest
  grafika  – paleta, rozmiary, manifest, źródła siatek
  sym      – symulator balansu (ostrzeżenia nie blokują)
  testy    – testy GUT w Godocie (jeśli dostępne)
  gd       – lint GDScript (gdlint z gdtoolkit, jeśli zainstalowany) + wykrywanie składni Godota 3
Kod wyjścia 1, gdy którakolwiek część ma błędy.
"""
from __future__ import annotations

import re
import shutil
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import ROOT, Report, rel, setup_stdout  # noqa: E402

GODOT3_PATTERNS = [
    (re.compile(r"^\s*export\s*(\(|var)"), "Godot 3: 'export var' → użyj '@export var'"),
    (re.compile(r"^\s*onready\s+var"), "Godot 3: 'onready var' → użyj '@onready var'"),
    (re.compile(r"\byield\s*\("), "Godot 3: 'yield' → użyj 'await'"),
    (re.compile(r"\.connect\(\s*\"[a-z_]+\"\s*,\s*self"), "Godot 3: connect ze stringiem → użyj 'sygnał.connect(metoda)'"),
    (re.compile(r"emit_signal\(\s*\""), "Styl Godota 3: 'emit_signal(\"x\")' → użyj 'x.emit()'"),
    (re.compile(r"^\s*tool\s*$"), "Godot 3: 'tool' → użyj '@tool'"),
    (re.compile(r"\bKinematicBody2D\b|\bPoolStringArray\b|\bfuncref\("), "Klasa/funkcja z Godota 3"),
]


def gd_files(paths: list[Path] | None = None) -> list[Path]:
    if paths:
        return [p for p in paths if p.suffix == ".gd"]
    return [p for p in ROOT.rglob("*.gd") if "addons" not in p.parts and ".godot" not in p.parts]


def run_gd(paths: list[Path] | None = None) -> Report:
    rep = Report("GDScript")
    files = gd_files(paths)
    if not files:
        rep.info("brak plików .gd")
        return rep
    for f in files:
        try:
            lines = f.read_text(encoding="utf-8").splitlines()
        except Exception as exc:
            rep.error(f"{rel(f)}: nie da się przeczytać ({exc})")
            continue
        for n, line in enumerate(lines, start=1):
            for pat, msg in GODOT3_PATTERNS:
                if pat.search(line):
                    rep.error(f"{rel(f)}:{n}: {msg}")
    gdlint = shutil.which("gdlint")
    if gdlint:
        proc = subprocess.run([gdlint, *map(str, files)], capture_output=True, text=True, encoding="utf-8", errors="replace")
        if proc.returncode != 0:
            for line in (proc.stdout + proc.stderr).strip().splitlines()[:30]:
                rep.warn(line)
    else:
        rep.info("gdlint niezainstalowany (pip install gdtoolkit) – tylko kontrola składni Godota 3")
    return rep


def main() -> int:
    setup_stdout()
    args = [a for a in sys.argv[1:] if not a.startswith("-")]
    quiet = "-q" in sys.argv
    what = args[0] if args else "all"
    reports: list[Report] = []
    if what in ("all", "dane"):
        import validate_data
        reports.append(validate_data.run())
    if what in ("all", "grafika"):
        import check_art
        reports.append(check_art.run_all())
    if what in ("all", "gd"):
        reports.append(run_gd())
    if what in ("all", "sym"):
        import balance_sim
        rep, res = balance_sim.run()
        if res and not quiet:
            print(balance_sim.render(res))
            print()
        reports.append(rep)
    if what in ("all", "testy"):
        import run_godot_tests
        reports.append(run_godot_tests.run())
    if not reports:
        print(__doc__)
        return 2
    for r in reports:
        print(r.render(verbose=not quiet))
    failed = [r.name for r in reports if not r.ok]
    print()
    print("WYNIK: " + ("OK" if not failed else "BŁĘDY w: " + ", ".join(failed)))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
