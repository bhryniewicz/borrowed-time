"""Części `testy` (GUT przez tests/run.gd) i `sym` (headless życie seed 1).

Godot: zmienna GODOT_BIN, potem PATH (godot, godot4).
Użycie: python3 tools/harness/run_godot_tests.py [testy|sym]
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import ROOT, Report, config, godot_preflight, godot_script_errors, run_cmd, setup_stdout  # noqa: E402

TESTS_SCRIPT = "tests/run.gd"
SIM_SCRIPT = "scripts/sim/headless_runner.gd"
SIM_ARGS = ["--sim", "--seed=1", "--lives=1", "--bot=random"]
GUT_TOTAL = re.compile(r"^\s*(Scripts|Tests|Passing Tests|Failing Tests|Passing|Failing|Pending|Risky|Asserts|Errors)"
                       r"\s*:?\s+(\d+)\s*$", re.I)


def _tail(text: str, n: int) -> str:
    return "\n      ".join(text.strip().splitlines()[-n:])


def run_tests() -> Report:
    rep = Report("testy")
    godot = godot_preflight(rep, TESTS_SCRIPT)
    if not godot:
        return rep
    if not (ROOT / "addons/gut").is_dir():
        rep.error("brak addons/gut (GUT z AssetLib – M0)")
        return rep
    t = int(config().get("timeouts_s", {}).get("tests", 600))
    code, out, err = run_cmd([godot, "--headless", "--path", str(ROOT), "-s", TESTS_SCRIPT], t)
    if code is None:
        rep.error(f"{TESTS_SCRIPT}: {err}")
        return rep
    text = out + "\n" + err
    totals = {}
    for line in text.splitlines():
        m = GUT_TOTAL.match(line)
        if m:
            totals[m.group(1).lower()] = int(m.group(2))
    failing = totals.get("failing tests", totals.get("failing", 0))
    passing = totals.get("passing tests", totals.get("passing", 0))
    if totals:
        rep.summary = ", ".join(f"{k} {v}" for k, v in totals.items())
    failed_lines = [ln.strip()[:200] for ln in text.splitlines() if "[Failed]" in ln]
    for ln in failed_lines[:15]:
        rep.error(ln)
    for e in godot_script_errors(text)[:15]:
        rep.error(f"Godot: {e}")
    if code != 0:
        rep.error(f"{TESTS_SCRIPT} zakończył się kodem {code} (failing {failing}). Ostatnie linie:\n      {_tail(text, 15)}")
    elif failing:
        rep.error(f"{failing} testów nie przeszło")
    elif not totals:
        rep.warn("nie znaleziono podsumowania GUT w wyjściu – sprawdzam tylko kod wyjścia")
    elif passing == 0:
        rep.warn("0 przechodzących testów")
    return rep


def run_sim() -> Report:
    rep = Report("sym")
    godot = godot_preflight(rep, SIM_SCRIPT)
    if not godot:
        return rep
    t = int(config().get("timeouts_s", {}).get("sym", 300))
    cmd = [godot, "--headless", "--path", str(ROOT), "-s", SIM_SCRIPT, "--", *SIM_ARGS]
    code, out, err = run_cmd(cmd, t)
    if code is None:
        rep.error(f"{SIM_SCRIPT}: {err}")
        return rep
    for e in godot_script_errors(out + "\n" + err)[:15]:
        rep.error(f"Godot: {e}")
    if code != 0:
        rep.error(f"headless życie zakończyło się kodem {code}. Ostatnie linie:\n      {_tail(out + err, 12)}")
    lines = [ln for ln in out.splitlines() if ln.strip()]
    last = lines[-1].strip() if lines else ""
    try:
        summary = json.loads(last)
    except ValueError:
        rep.error(f"ostatnia linia stdout to nie JSON: {last[:200] or '(pusto)'}")
        return rep
    if not isinstance(summary, dict) or summary.get("ok") is not True:
        rep.error(f"podsumowanie bez ok:true: {last[:200]}")
        return rep
    lives = summary.get("lives")
    n = len(lives) if isinstance(lives, list) else "?"
    rep.summary = f"seed {summary.get('seed', '?')}, żyć {n}, ok:true"
    if isinstance(lives, list) and len(lives) != 1:
        rep.warn(f"oczekiwane 1 życie w podsumowaniu, jest {len(lives)}")
    return rep


def run() -> Report:  # zgodność wsteczna
    return run_tests()


if __name__ == "__main__":
    setup_stdout()
    what = sys.argv[1] if len(sys.argv) > 1 else "testy"
    r = run_sim() if what == "sym" else run_tests()
    print(r.render())
    sys.exit(0 if r.ok else 1)
