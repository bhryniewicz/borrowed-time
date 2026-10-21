"""Uruchamia testy GUT w Godocie bez okna.

Szuka Godota w zmiennej GODOT_BIN, potem w PATH (godot, godot4).
Gdy brak Godota albo GUT (addons/gut), zwraca POMINIĘTE zamiast błędu.

Użycie: python3 tools/harness/run_godot_tests.py [--dir res://tests]
"""
from __future__ import annotations

import os
import shutil
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import ROOT, Report, setup_stdout  # noqa: E402


def find_godot() -> str | None:
    env = os.environ.get("GODOT_BIN")
    if env and Path(env).exists():
        return env
    for name in ("godot", "godot4", "Godot", "godot.exe"):
        p = shutil.which(name)
        if p:
            return p
    return None


def run(test_dir: str = "res://tests") -> Report:
    rep = Report("Testy Godota (GUT)")
    if not (ROOT / "project.godot").exists():
        rep.info("POMINIĘTE: brak project.godot (projekt Godota jeszcze nie istnieje)")
        return rep
    godot = find_godot()
    if not godot:
        rep.info("POMINIĘTE: nie znaleziono Godota – ustaw zmienną GODOT_BIN na ścieżkę do pliku wykonywalnego")
        return rep
    if not (ROOT / "addons/gut/gut_cmdln.gd").exists():
        rep.info("POMINIĘTE: brak GUT w addons/gut (zainstaluj z AssetLib wersję zgodną z Twoim Godotem)")
        return rep
    cmd = [godot, "--headless", "--path", str(ROOT), "-s", "addons/gut/gut_cmdln.gd",
           f"-gdir={test_dir}", "-ginclude_subdirs", "-gexit"]
    try:
        proc = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=600)
    except subprocess.TimeoutExpired:
        rep.error("testy przekroczyły 10 minut")
        return rep
    out = (proc.stdout or "") + (proc.stderr or "")
    tail = "\n".join(out.strip().splitlines()[-40:])
    if proc.returncode != 0:
        rep.error("testy nie przeszły (kod %d). Ostatnie linie:\n%s" % (proc.returncode, tail))
    else:
        rep.info("testy przeszły. Ostatnie linie:\n" + "\n".join(out.strip().splitlines()[-8:]))
    for line in out.splitlines():
        if "SCRIPT ERROR" in line or "Parse Error" in line:
            rep.error(line.strip())
    return rep


if __name__ == "__main__":
    setup_stdout()
    d = "res://tests"
    if "--dir" in sys.argv:
        d = sys.argv[sys.argv.index("--dir") + 1]
    r = run(d)
    print(r.render())
    sys.exit(0 if r.ok else 1)
