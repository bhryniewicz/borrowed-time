"""Hook PostToolUse dla Claude Code: szybkie sprawdzenie pliku po edycji (bez uruchamiania Godota).

Czyta JSON z stdin (tool_input.file_path). Sprawdza:
  - *.json w projekcie: parsuje się; data/stats.json, data/effects_catalog.json, data/balance.json,
    data/assets.json – dodatkowo reguły z części `dane`;
  - locale/strings.csv: nagłówek key,en,pl i unikalne klucze;
  - *.gd (poza addons/): gdlint + zakazane wywołania (jak część `gd`); pal.gd także zgodność z tokenami palety;
  - *.png w assets/: tylko kolory palety; assets/palette/palette.json: zgodność z tokenami.
Pliki spoza projektu i z docs/ – nic. Błąd → kod 2 + opis na stderr (Claude Code pokaże go agentowi).
Własna awaria hooka nigdy nie blokuje (kod 0).
"""
from __future__ import annotations

import io
import json
import sys
from contextlib import redirect_stdout
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

SKIP_PREFIXES = ("docs/", ".godot/", "addons/", ".git/", ".claude/agent-memory/")


def check(path: Path):
    """Zwraca Report albo None (nic do sprawdzenia)."""
    from common import ROOT, Report, rel

    try:
        r = str(path.resolve().relative_to(ROOT)).replace("\\", "/")
    except ValueError:
        return None  # spoza projektu
    if r.startswith(SKIP_PREFIXES) or not path.exists():
        return None
    if r.endswith(".json"):
        rep = Report(f"on_edit: {r}")
        try:
            doc = json.loads(path.read_text(encoding="utf-8"))
        except Exception as exc:
            rep.error(f"{r}: błędny JSON ({exc})")
            return rep
        import validate_data as vd
        if r in vd.REGISTRIES:
            vd._check_registry(rep, r, vd.REGISTRIES[r], doc)
        elif r == "data/balance.json":
            vd._check_balance(rep, doc)
        elif r == "data/assets.json":
            vd._check_assets(rep, doc)
        elif r == "assets/palette/palette.json":
            import check_art
            tokens = check_art.load_tokens(rep)
            if tokens:
                check_art.check_palette_json(rep, tokens)
        return rep
    if r == "locale/strings.csv":
        import validate_data as vd
        rep = Report(f"on_edit: {r}")
        vd._check_strings(rep)
        return rep
    if r.endswith(".gd"):
        import check_gd
        rep = check_gd.run([path])
        if r == "scripts/autoload/pal.gd":
            import check_art
            tokens = check_art.load_tokens(rep)
            if tokens:
                check_art.check_pal_gd(rep, tokens)
        rep.warnings = []  # literały balansu tylko w pełnym harnessie – hook nie zaśmieca
        return rep
    if r.endswith(".png") and r.startswith("assets/"):
        import check_art
        return check_art.run_file(path)
    return None


def main() -> int:
    try:
        payload = json.load(sys.stdin)
    except Exception:
        return 0
    tool_input = payload.get("tool_input") or {}
    fp = tool_input.get("file_path") or tool_input.get("path") or ""
    if not fp:
        return 0
    from common import ROOT

    path = Path(fp)
    if not path.is_absolute():
        path = ROOT / path
    try:
        with redirect_stdout(io.StringIO()):
            report = check(path)
    except Exception as exc:  # hook nie może psuć pracy
        print(f"[harness] pominięto sprawdzenie {fp}: {exc}", file=sys.stderr)
        return 0
    if report is None or report.ok:
        return 0
    sys.stderr.write(f"Harness znalazł błędy po edycji {fp}. Napraw je przed dalszą pracą:\n")
    sys.stderr.write(report.render(verbose=False) + "\n")
    return 2


if __name__ == "__main__":
    try:
        sys.stderr.reconfigure(encoding="utf-8")
    except Exception:
        pass
    sys.exit(main())
