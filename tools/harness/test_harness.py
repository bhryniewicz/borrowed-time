"""Test regresyjny harnessu (Q-021): czy części `gd`, `grafika`, `dane` nadal wykrywają złamania zasad
(i czy `grafika` przepuszcza ilustracje v3, a dalej pilnuje UI pixel art).

Każdy przypadek buduje minimalny projekt w katalogu tymczasowym, uruchamia prawdziwy skrypt harnessu
z HARNESS_ROOT=<tmp> (common.py) i sprawdza konkretny komunikat – repo zostaje nietknięte.

Użycie: python3 tools/harness/test_harness.py   (albo: python3 tools/harness/harness.py selftest)
Kod wyjścia 1, gdy któryś przypadek nie przechodzi.
"""
from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import List, Tuple

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
sys.path.insert(0, str(HERE))
from common import Report, setup_stdout  # noqa: E402

VOID = (0x1B, 0x1A, 0x1D)  # token void (CLAUDE.md)
OFF_PALETTE = (0xFF, 0x00, 0xFF)

GD_HEAD = "extends RefCounted\n\n\n"
# (opis, ścieżka względna, ciało funkcji, oczekiwany fragment błędu albo None = brak błędów)
GD_CASES: List[Tuple[str, str, str, object]] = [
    ("randi() w scripts/systems/ → błąd", "scripts/systems/x.gd",
     "func roll() -> int:\n\treturn randi()\n", "globalna losowość 'randi('"),
    ("Run.foo = 1 w scripts/ui/ → błąd", "scripts/ui/x.gd",
     "func poke() -> void:\n\tRun.foo = 1\n", "UI zapisuje stan Run"),
    ("rng.randf() w scripts/systems/ → OK", "scripts/systems/x.gd",
     "func roll(rng: RandomNumberGenerator) -> float:\n\treturn rng.randf()\n", None),
]


def _run(script: str, root: Path, args: List[str]) -> Tuple[int, str]:
    env = dict(os.environ, HARNESS_ROOT=str(root))
    proc = subprocess.run([sys.executable, str(HERE / script)] + args, capture_output=True, text=True,
                          encoding="utf-8", errors="replace", env=env, cwd=str(root), timeout=120)
    return proc.returncode, proc.stdout + proc.stderr


def _errors(out: str) -> List[str]:
    return [line.strip() for line in out.splitlines() if "[BŁĄD]" in line]


def _png(path: Path, color) -> None:
    from PIL import Image
    path.parent.mkdir(parents=True, exist_ok=True)
    img = Image.new("RGBA", (4, 4), (0, 0, 0, 0))
    for x in range(4):
        img.putpixel((x, 1), VOID + (255,))
    img.putpixel((2, 2), tuple(color) + (255,))
    img.save(path)


def _copy(root: Path, relpath: str) -> None:
    src = REPO / relpath
    if src.exists():
        (root / relpath).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, root / relpath)


def case_gd(root: Path, relpath: str, body: str, expect) -> str:
    f = root / relpath
    f.parent.mkdir(parents=True, exist_ok=True)
    f.write_text(GD_HEAD + body, encoding="utf-8")
    code, out = _run("check_gd.py", root, [str(f)])
    errs = _errors(out)
    if expect is None:
        return "" if code == 0 and not errs else f"oczekiwano OK, są błędy: {errs or out.strip()[-300:]}"
    if code == 0 or not any(expect in e for e in errs):
        return f"oczekiwano błędu „{expect}”, wynik (kod {code}): {errs or out.strip()[-300:]}"
    return ""


def case_art(root: Path) -> str:
    for p in ("assets/palette/tokens.json", "assets/palette/palette.json", "scripts/autoload/pal.gd"):
        _copy(root, p)
    _png(root / "assets/sprites/ok.png", VOID)
    code, out = _run("check_art.py", root, [])
    if code != 0:
        return f"bazowo (PNG w palecie) oczekiwano OK: {_errors(out) or out.strip()[-300:]}"
    _png(root / "assets/sprites/zly.png", OFF_PALETTE)
    code, out = _run("check_art.py", root, [])
    errs = _errors(out)
    if code == 0 or not any("assets/sprites/zly.png" in e and "spoza tokenów palety" in e for e in errs):
        return f"oczekiwano błędu koloru spoza palety w zly.png, wynik (kod {code}): {errs}"
    if any("ok.png" in e for e in errs):
        return f"fałszywy alarm dla ok.png: {errs}"
    return ""


def case_art_v3(root: Path) -> str:
    """Wygląd v3: ilustracje (assets/sprites/v3/**, wpis z filter linear / source "v3:") bez tokenów palety i alfy."""
    for p in ("assets/palette/tokens.json", "assets/palette/palette.json", "scripts/autoload/pal.gd"):
        _copy(root, p)
    _png(root / "assets/sprites/v3/ilustracja.png", OFF_PALETTE)
    _png(root / "assets/sprites/x/nakladka.png", OFF_PALETTE)
    _png(root / "assets/sprites/ui/ramka.png", OFF_PALETTE)
    (root / "data").mkdir(parents=True, exist_ok=True)
    (root / "data/assets.json").write_text(
        '{"assets": [{"id": "n", "file": "assets/sprites/x/nakladka.png", "source": "v3: test"}]}\n',
        encoding="utf-8")
    code, out = _run("check_art.py", root, [])
    errs = _errors(out)
    if any("ilustracja.png" in e or "nakladka.png" in e for e in errs):
        return f"ilustracja v3 nie powinna mieć błędów palety: {errs}"
    if code == 0 or not any("assets/sprites/ui/ramka.png" in e and "spoza tokenów palety" in e for e in errs):
        return f"oczekiwano błędu palety w ui/ramka.png (pixel art), wynik (kod {code}): {errs}"
    return ""


def case_data(root: Path) -> str:
    (root / "data").mkdir(parents=True, exist_ok=True)
    (root / "data/ok.json").write_text('{"a": 1}\n', encoding="utf-8")
    (root / "data/zly.json").write_text('{"a": 1,,}\n', encoding="utf-8")
    code, out = _run("validate_data.py", root, ["--no-godot"])
    errs = _errors(out)
    if code == 0 or not any("data/zly.json: błędny JSON" in e for e in errs):
        return f"oczekiwano błędu „data/zly.json: błędny JSON”, wynik (kod {code}): {errs}"
    if any("data/ok.json: błędny JSON" in e for e in errs):
        return f"fałszywy alarm dla data/ok.json: {errs}"
    return ""


def run() -> Report:
    rep = Report("selftest")
    cases = [(d, (lambda r, p=p, b=b, e=e: case_gd(r, p, b, e))) for d, p, b, e in GD_CASES]
    cases += [("PNG z kolorem spoza palety → grafika błąd", case_art),
              ("ilustracja v3 spoza palety → OK, UI pixel art dalej błąd", case_art_v3),
              ("zły JSON w data/ → dane błąd", case_data)]
    for desc, fn in cases:
        with tempfile.TemporaryDirectory(prefix="bt_harness_") as tmp:
            try:
                msg = fn(Path(tmp).resolve())
            except Exception as exc:
                msg = f"awaria testu: {type(exc).__name__}: {exc}"
        if msg:
            rep.error(f"{desc}: {msg}")
        else:
            rep.info(f"OK: {desc}")
    rep.summary = f"{len(cases)} przypadków"
    return rep


if __name__ == "__main__":
    setup_stdout()
    r = run()
    print(r.render())
    sys.exit(0 if r.ok else 1)
