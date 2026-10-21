"""Wspólne narzędzia harnessu: ścieżki projektu, wczytywanie JSON, raport."""
from __future__ import annotations

import json
import os
import sys
from pathlib import Path

ROOT = Path(os.environ.get("CLAUDE_PROJECT_DIR") or Path(__file__).resolve().parents[2])


def rel(path: Path | str) -> str:
    try:
        return str(Path(path).resolve().relative_to(ROOT.resolve())).replace("\\", "/")
    except ValueError:
        return str(path)


def load_json(path: Path | str):
    p = Path(path)
    if not p.is_absolute():
        p = ROOT / p
    with open(p, encoding="utf-8") as f:
        return json.load(f)


class Report:
    """Zbiera błędy (blokują), ostrzeżenia i informacje."""

    def __init__(self, name: str):
        self.name = name
        self.errors: list[str] = []
        self.warnings: list[str] = []
        self.infos: list[str] = []

    def error(self, msg: str):
        self.errors.append(msg)

    def warn(self, msg: str):
        self.warnings.append(msg)

    def info(self, msg: str):
        self.infos.append(msg)

    @property
    def ok(self) -> bool:
        return not self.errors

    def render(self, verbose: bool = True) -> str:
        status = "OK" if self.ok else "BŁĘDY"
        lines = [f"== {self.name}: {status} ({len(self.errors)} błędów, {len(self.warnings)} ostrzeżeń)"]
        for e in self.errors:
            lines.append(f"  [BŁĄD] {e}")
        for w in self.warnings:
            lines.append(f"  [UWAGA] {w}")
        if verbose:
            for i in self.infos:
                lines.append(f"  [info] {i}")
        return "\n".join(lines)


def setup_stdout():
    """Windows: wymuś UTF-8, żeby polskie znaki nie psuły wyjścia."""
    for stream in (sys.stdout, sys.stderr):
        try:
            stream.reconfigure(encoding="utf-8")
        except Exception:
            pass
