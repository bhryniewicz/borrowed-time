"""Wspólne narzędzia harnessu: ścieżki projektu, konfiguracja, raport, uruchamianie Godota.

Python 3.9 – bez `match` i bez `X | Y` poza adnotacjami (tu i tak `from __future__ import annotations`).
"""
from __future__ import annotations

import fnmatch
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path
from typing import List, Optional, Tuple

# Korzeń projektu: HARNESS_ROOT (np. katalog tymczasowy w test_harness.py) > CLAUDE_PROJECT_DIR > repo.
ROOT = Path(os.environ.get("HARNESS_ROOT") or os.environ.get("CLAUDE_PROJECT_DIR")
            or Path(__file__).resolve().parents[2]).resolve()
HERE = Path(__file__).resolve().parent
ANSI_RE = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]")


def rel(path) -> str:
    try:
        return str(Path(path).resolve().relative_to(ROOT)).replace("\\", "/")
    except ValueError:
        return str(path)


def load_json(path):
    p = Path(path)
    if not p.is_absolute():
        p = ROOT / p
    with open(p, encoding="utf-8") as f:
        return json.load(f)


_CONFIG = None


def config() -> dict:
    global _CONFIG
    if _CONFIG is None:
        try:
            _CONFIG = load_json(HERE / "harness_config.json")
        except Exception:
            _CONFIG = {}
    return _CONFIG


def match_glob(relpath: str, patterns) -> bool:
    """fnmatch z obsługą '**/' (zero lub więcej katalogów)."""
    for pat in patterns or []:
        if fnmatch.fnmatch(relpath, pat):
            return True
        if "**/" in pat and fnmatch.fnmatch(relpath, pat.replace("**/", "")):
            return True
    return False


class Report:
    """Zbiera błędy (blokują), ostrzeżenia i informacje."""

    def __init__(self, name: str):
        self.name = name
        self.errors: List[str] = []
        self.warnings: List[str] = []
        self.infos: List[str] = []
        self.summary = ""

    def error(self, msg: str):
        self.errors.append(msg)

    def warn(self, msg: str):
        self.warnings.append(msg)

    def info(self, msg: str):
        self.infos.append(msg)

    def merge(self, other: "Report"):
        self.errors += other.errors
        self.warnings += other.warnings
        self.infos += other.infos

    @property
    def ok(self) -> bool:
        return not self.errors

    def render(self, verbose: bool = True) -> str:
        status = "OK" if self.ok else "BŁĘDY"
        head = f"== {self.name}: {status} ({len(self.errors)} błędów, {len(self.warnings)} ostrzeżeń)"
        if self.summary:
            head += f" – {self.summary}"
        lines = [head]
        for e in self.errors:
            lines.append(f"  [BŁĄD] {e}")
        for w in self.warnings:
            lines.append(f"  [UWAGA] {w}")
        if verbose:
            for i in self.infos:
                lines.append(f"  [info] {i}")
        return "\n".join(lines)


def setup_stdout():
    """Wymuś UTF-8, żeby polskie znaki nie psuły wyjścia."""
    for stream in (sys.stdout, sys.stderr):
        try:
            stream.reconfigure(encoding="utf-8")
        except Exception:
            pass


def find_godot() -> Optional[str]:
    env = os.environ.get("GODOT_BIN")
    if env and Path(env).exists():
        return env
    for name in ("godot", "godot4", "Godot"):
        p = shutil.which(name)
        if p:
            return p
    mac = Path("/Applications/Godot.app/Contents/MacOS/Godot")
    return str(mac) if mac.exists() else None


def strip_ansi(text: str) -> str:
    return ANSI_RE.sub("", text or "")


def run_cmd(cmd: List[str], timeout: int, cwd: Optional[Path] = None) -> Tuple[Optional[int], str, str]:
    """Zwraca (kod, stdout, stderr). Kod None = timeout albo brak programu (opis w stderr)."""
    try:
        proc = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace",
                              timeout=timeout, cwd=str(cwd or ROOT))
    except subprocess.TimeoutExpired as exc:
        out = exc.stdout.decode("utf-8", "replace") if isinstance(exc.stdout, bytes) else (exc.stdout or "")
        return None, strip_ansi(out), f"przekroczono limit czasu {timeout} s"
    except FileNotFoundError as exc:
        return None, "", f"nie można uruchomić {cmd[0]}: {exc}"
    return proc.returncode, strip_ansi(proc.stdout), strip_ansi(proc.stderr)


def godot_preflight(rep: Report, need_script: Optional[str] = None) -> Optional[str]:
    """Sprawdza project.godot, Godota i (opcjonalnie) skrypt. Zwraca ścieżkę Godota albo None (błąd w raporcie)."""
    if not (ROOT / "project.godot").exists():
        rep.error("brak project.godot (powstaje w M0 – Mechanik)")
        return None
    if need_script and not (ROOT / need_script).exists():
        rep.error(f"brak {need_script} (powstaje w M0)")
        return None
    godot = find_godot()
    if not godot:
        rep.error("nie znaleziono Godota – ustaw GODOT_BIN albo dodaj 'godot' do PATH")
        return None
    if not (ROOT / ".godot").exists():
        # pierwszy start: bez importu klasy z class_name i zasoby mogą się nie wczytać
        t = int(config().get("timeouts_s", {}).get("import", 300))
        code, _out, err = run_cmd([godot, "--headless", "--path", str(ROOT), "--import"], t)
        if code is None:
            rep.warn(f"import projektu (godot --import) nie zakończył się: {err}")
    return godot


def godot_script_errors(text: str) -> List[str]:
    """Wyciąga z wyjścia Godota linie błędów skryptów (parse/runtime)."""
    out = []
    lines = text.splitlines()
    for i, line in enumerate(lines):
        s = line.strip()
        if s.startswith(("SCRIPT ERROR", "Parse Error", "ERROR: Failed to load script", "ERROR: Parse Error")):
            nxt = lines[i + 1].strip() if i + 1 < len(lines) else ""
            out.append(s + (f" ({nxt})" if nxt.startswith("at:") else ""))
    return out
