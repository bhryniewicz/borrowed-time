"""Jedno wejście do wszystkich sprawdzeń „Borrowed Time” (kanon: docs/DECYZJE.md, plan M0 §5).

Użycie: python3 tools/harness/harness.py [all|dane|grafika|gd|testy|sym|selftest] [-q]
  all      – wszystko (domyślnie)
  dane     – data/**/*.json, stats/effects_catalog/balance/assets, locale/strings.csv, .tres + DB.validate()
  grafika  – tokeny palety (assets/palette/tokens.json, 21), assets/palette/palette.json, scripts/autoload/pal.gd, piksele PNG/WebP
             UI pixel art; ilustracje v3 (harness_config.json „v3”: assets/sprites/v3/**, assets/anim/**,
             filter linear / source "v3:" w data/assets.json) – tylko czy się otwierają;
             opcjonalnie tools/art/anim_v3.py check, gdy istnieje
  gd       – gdlint (gdtoolkit, tools/harness/gdlintrc) + zakazane wywołania + literały balansu (ostrzeżenia)
  testy    – GUT: godot --headless --path . -s tests/run.gd
  sym      – headless życie: scripts/sim/headless_runner.gd -- --sim --seed=1 --lives=1 --bot=random
  selftest – test regresyjny harnessu (tools/harness/test_harness.py, katalog tymczasowy, < 1 s): czy gd/grafika/dane
             nadal wykrywają randi() w systemie, zapis Run w UI, kolor spoza palety, zły JSON (Q-021),
             ilustracja v3 przepuszczona przy UI pixel art nadal pilnowanym
  -q       – bez linii [info]
Kod wyjścia 1, gdy którakolwiek część ma błędy; 2 przy złym argumencie.
"""
from __future__ import annotations

import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import Report, setup_stdout  # noqa: E402

PARTS = ("selftest", "dane", "grafika", "gd", "testy", "sym")


def _run_part(name: str) -> Report:
    try:
        if name == "selftest":
            import test_harness
            return test_harness.run()
        if name == "dane":
            import validate_data
            return validate_data.run()
        if name == "grafika":
            import check_art
            return check_art.run_all()
        if name == "gd":
            import check_gd
            return check_gd.run()
        import run_godot_tests
        return run_godot_tests.run_tests() if name == "testy" else run_godot_tests.run_sim()
    except Exception as exc:  # awaria narzędzia = błąd części, nie traceback
        rep = Report(name)
        rep.error(f"awaria harnessu: {type(exc).__name__}: {exc}")
        return rep


def run_gd(paths=None) -> Report:
    """Zgodność wsteczna (stary hook)."""
    import check_gd
    return check_gd.run(paths)


def main() -> int:
    setup_stdout()
    args = [a for a in sys.argv[1:] if not a.startswith("-")]
    quiet = "-q" in sys.argv
    what = args[0] if args else "all"
    if what not in PARTS + ("all",):
        print(__doc__)
        return 2
    selected = PARTS if what == "all" else (what,)
    reports = []
    for name in selected:
        t0 = time.time()
        rep = _run_part(name)
        rep.summary = (rep.summary + ", " if rep.summary else "") + f"{time.time() - t0:.1f} s"
        print(rep.render(verbose=not quiet), flush=True)
        reports.append(rep)
    print()
    print("PODSUMOWANIE:")
    for r in reports:
        print(f"  {r.name:8} {'OK' if r.ok else 'BŁĘDY'}  ({len(r.errors)} błędów, {len(r.warnings)} ostrzeżeń)")
    failed = [r.name for r in reports if not r.ok]
    print("WYNIK: " + ("OK" if not failed else "BŁĘDY w: " + ", ".join(failed)))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
