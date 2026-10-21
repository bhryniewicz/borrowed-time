"""Hook PostToolUse dla Claude Code: szybkie sprawdzenie pliku po edycji.

Czyta JSON z stdin (pole tool_input.file_path). Przy błędach kończy się kodem 2,
a opis błędu trafia do stderr – Claude Code pokazuje go agentowi, który ma to naprawić.
Nigdy nie blokuje z powodu własnej awarii (wtedy kod 0).
"""
from __future__ import annotations

import io
import json
import sys
from contextlib import redirect_stdout
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))


def main() -> int:
    try:
        payload = json.load(sys.stdin)
    except Exception:
        return 0
    tool_input = payload.get("tool_input") or {}
    fp = tool_input.get("file_path") or tool_input.get("path") or ""
    if not fp:
        return 0
    from common import ROOT, rel

    path = Path(fp)
    if not path.is_absolute():
        path = ROOT / path
    r = rel(path)
    report = None
    try:
        if (r.startswith("data/") and r.endswith((".tres", ".json"))) or r == "localization/strings.csv":
            import validate_data
            report = validate_data.run()
        elif r.endswith(".png") and (r.startswith("assets/") or r.startswith("art/")):
            import check_art
            report = check_art.run_file(path)
        elif r.startswith("art/src/") and r.endswith(".json") or r == "art/palette.json":
            import check_art
            report = check_art.run_all()
        elif r.endswith(".gd") and not r.startswith("addons/"):
            import harness
            with redirect_stdout(io.StringIO()):
                report = harness.run_gd([path])
    except Exception as exc:  # hook nie może psuć pracy
        print(f"[harness] pominięto sprawdzenie {r}: {exc}", file=sys.stderr)
        return 0
    if report is None or report.ok:
        return 0
    sys.stderr.write(f"Harness znalazł błędy po edycji {r}. Napraw je przed dalszą pracą:\n")
    sys.stderr.write(report.render(verbose=False) + "\n")
    return 2


if __name__ == "__main__":
    try:
        sys.stderr.reconfigure(encoding="utf-8")
    except Exception:
        pass
    sys.exit(main())
