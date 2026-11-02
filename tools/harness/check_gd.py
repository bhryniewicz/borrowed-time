"""Część `gd`: gdlint (gdtoolkit) + zakazane wywołania + składnia Godota 3 + literały balansu.

Użycie: python3 tools/harness/check_gd.py [plik.gd ...]
Kod wyjścia 1, gdy są błędy.

Zakazy (docs/kamienie_milowe/M0_szkielet_projektu.md §5, CLAUDE.md „gotowość do symulacji”):
  - scripts/systems/** i scripts/autoload/** (poza save/settings/db/rng): get_node, get_tree, await, Timer,
    Tween, własny RandomNumberGenerator.new() – systemy to RefCounted w stałym ticku;
  - wszędzie (scripts/, tests/) poza scripts/autoload/rng.gd i botami scripts/sim/bot*: globalne
    randi/randf/randomize/randi_range/randf_range/randfn/seed( ), arr.shuffle(), arr.pick_random()
    (metody na obiekcie RandomNumberGenerator, np. rng.randf(), oraz Rng.randf()/Rng.shuffle() są OK);
  - scripts/ui/**: Run.systems, *_system. (UI nie woła systemów), zapis Run.x = … (UI tylko czyta stan);
  - ostrzeżenie: literały liczbowe ≥ 2 poza `const` w scripts/systems/ (liczby balansu → data/balance.json).
Wyłączenie jednej linii: komentarz `# harness: ok` (tylko z uzasadnieniem obok).
"""
from __future__ import annotations

import re
import sys
from pathlib import Path
from typing import List, Optional, Tuple

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import HERE, ROOT, Report, config, match_glob, rel, setup_stdout  # noqa: E402

GODOT3 = [
    (re.compile(r"^\s*export\s*(\(|var)"), "Godot 3: 'export var' → '@export var'"),
    (re.compile(r"^\s*onready\s+var"), "Godot 3: 'onready var' → '@onready var'"),
    (re.compile(r"\byield\s*\("), "Godot 3: 'yield' → 'await'"),
    (re.compile(r"\.connect\(\s*\"[a-z_]+\"\s*,\s*self"), "Godot 3: connect ze stringiem → 'sygnał.connect(metoda)'"),
    (re.compile(r"^\s*tool\s*$"), "Godot 3: 'tool' → '@tool'"),
    (re.compile(r"\bKinematicBody2D\b|\bPoolStringArray\b|\bfuncref\("), "klasa/funkcja z Godota 3"),
]

GLOBAL_RANDOM = [
    (re.compile(r"(?<![\w.])(randi|randf|randomize|randi_range|randf_range|randfn|seed)\s*\("),
     "globalna losowość '{0}(' – użyj Rng (strumień per system)"),
    (re.compile(r"(?<!Rng)\.shuffle\s*\("), "'.shuffle()' używa globalnego RNG – użyj Rng.shuffle(stream, arr)"),
    (re.compile(r"\.pick_random\s*\("), "'.pick_random()' używa globalnego RNG – użyj Rng"),
]

SYSTEM_FORBIDDEN = [
    (re.compile(r"\bget_node(_or_null)?\s*\(|(?<![\w\"'])\$[A-Za-z_\"]"), "get_node/$ w systemie/autoloadzie (systemy bez węzłów)"),
    (re.compile(r"\bget_tree\s*\("), "get_tree() w systemie/autoloadzie"),
    (re.compile(r"\bawait\s"), "await w systemie/autoloadzie (stały krok TICK, bez czekania)"),
    (re.compile(r"\bTimer\b"), "Timer w systemie/autoloadzie (czas tylko przez tick)"),
    (re.compile(r"\bTween\b|\bcreate_tween\s*\("), "Tween w systemie/autoloadzie"),
    (re.compile(r"\bRandomNumberGenerator\.new\s*\("), "własny RandomNumberGenerator – tylko Rng.stream(name)"),
]

UI_FORBIDDEN = [
    (re.compile(r"\bRun\.systems\b"), "UI sięga do Run.systems – tylko odczyt stanu i GameAPI.decide()"),
    (re.compile(r"\w_system\."), "UI woła system bezpośrednio – tylko GameAPI.decide()"),
    (re.compile(r"\bRun\.[a-z_][a-z0-9_.]*\s*([-+*/]?=)(?!=)"), "UI zapisuje stan Run – tylko GameAPI.decide()"),
    (re.compile(r"\bRandomNumberGenerator\.new\s*\("),
     "własny RandomNumberGenerator w UI – kosmetyka deterministycznie z hash(id) (recenzja M2)"),
]

NUMBER = re.compile(r"(?<![\w.])(\d+(?:\.\d+)?)(?![\w.])")
SUPPRESS = "# harness: ok"


def strip_code(line: str) -> str:
    """Zamienia zawartość napisów na spacje i ucina komentarz '#'. Przybliżenie (bez wielolinijkowych)."""
    out = []
    quote = ""
    i = 0
    while i < len(line):
        ch = line[i]
        if quote:
            if ch == "\\":
                out.append("  ")
                i += 2
                continue
            if ch == quote:
                quote = ""
                out.append(ch)
            else:
                out.append(" ")
        elif ch in "\"'":
            quote = ch
            out.append(ch)
        elif ch == "#":
            break
        else:
            out.append(ch)
        i += 1
    return "".join(out)


def _in(relpath: str, prefix: str) -> bool:
    return relpath == prefix or relpath.startswith(prefix.rstrip("/") + "/")


def _scope(relpath: str) -> Tuple[bool, bool, bool, bool]:
    """(system_rules, global_random_rules, ui_rules, literal_warnings)."""
    cfg = config()
    exempt_auto = set(cfg.get("forbidden_exempt_autoloads", ["save.gd", "settings.gd", "db.gd", "rng.gd"]))
    system = _in(relpath, "scripts/systems") or (
        _in(relpath, "scripts/autoload") and Path(relpath).name not in exempt_auto)
    grand = not match_glob(relpath, cfg.get("global_random_exempt_globs", ["scripts/autoload/rng.gd"]))
    ui = _in(relpath, "scripts/ui")
    lit = any(_in(relpath, d) for d in cfg.get("balance_literal_dirs", ["scripts/systems"])) and \
        not match_glob(relpath, cfg.get("balance_literal_whitelist_files", []))
    return system, grand, ui, lit


def scan_file(rep: Report, path: Path, literal_hits: List[str]) -> None:
    r = rel(path)
    try:
        lines = path.read_text(encoding="utf-8").splitlines()
    except Exception as exc:
        rep.error(f"{r}: nie da się przeczytać ({exc})")
        return
    system, grand, ui, lit = _scope(r)
    wl_values = {str(v) for v in config().get("balance_literal_whitelist_values", [])}
    for n, raw in enumerate(lines, start=1):
        if SUPPRESS in raw:
            continue
        code = strip_code(raw)
        if not code.strip():
            continue
        for pat, msg in GODOT3:
            if pat.search(raw):
                rep.error(f"{r}:{n}: {msg}")
        if grand:
            for pat, msg in GLOBAL_RANDOM:
                for m in pat.finditer(code):
                    if re.search(r"\bfunc\s+$", code[:m.start()]):
                        continue  # definicja metody o tej nazwie
                    rep.error(f"{r}:{n}: " + msg.format(m.group(1) if m.groups() else ""))
        if system:
            for pat, msg in SYSTEM_FORBIDDEN:
                if pat.search(code):
                    rep.error(f"{r}:{n}: {msg}")
        if ui:
            for pat, msg in UI_FORBIDDEN:
                if pat.search(code):
                    rep.error(f"{r}:{n}: {msg}")
        if lit:
            s = code.strip()
            if s.startswith(("const ", "enum ", "@export", "static const")):
                continue
            for m in NUMBER.finditer(code):
                v = m.group(1)
                if v in wl_values:
                    continue
                try:
                    if float(v) >= 2:
                        literal_hits.append(f"{r}:{n}: liczba {v} poza const (balans → data/balance.json?)")
                except ValueError:
                    pass


_LINT_CFG = None


def _lint_config():
    global _LINT_CFG
    if _LINT_CFG is None:
        import yaml  # zależność gdtoolkit
        from gdtoolkit.linter import DEFAULT_CONFIG
        cfg = dict(DEFAULT_CONFIG)
        rc = HERE / "gdlintrc"
        if rc.exists():
            loaded = yaml.load(rc.read_text(encoding="utf-8"), Loader=yaml.Loader) or {}
            cfg.update(loaded)
        _LINT_CFG = cfg
    return _LINT_CFG


def lint_files(rep: Report, files: List[Path]) -> None:
    try:
        from gdtoolkit.linter import lint_code
        cfg = _lint_config()
    except ImportError:
        rep.error("brak gdtoolkit (pip3 install 'gdtoolkit==4.*') – gdlint nie sprawdził plików")
        return
    for f in files:
        r = rel(f)
        try:
            problems = lint_code(f.read_text(encoding="utf-8"), cfg)
        except Exception as exc:  # lark: błąd składni (albo składnia, której gdtoolkit nie zna)
            first = str(exc).strip().splitlines()[0] if str(exc).strip() else type(exc).__name__
            rep.error(f"{r}: gdlint nie sparsował pliku: {first}")
            continue
        for p in problems:
            rep.error(f"{r}:{p.line}: gdlint {p.name}: {p.description}")


def gd_files() -> List[Path]:
    out: List[Path] = []
    for d in config().get("gd_lint_dirs", ["scripts", "tests"]):
        base = ROOT / d
        if base.is_dir():
            out += [p for p in base.rglob("*.gd") if "addons" not in p.parts and ".godot" not in p.parts]
    return sorted(out)


def run(paths: Optional[List[Path]] = None) -> Report:
    rep = Report("gd")
    files = [p for p in paths if p.suffix == ".gd"] if paths else gd_files()
    if not files:
        if paths is None:
            rep.error("brak plików .gd w scripts/ i tests/ (powstają w M0 – Mechanik)")
        return rep
    lint_files(rep, files)
    hits: List[str] = []
    for f in files:
        scan_file(rep, f, hits)
    if hits:
        mx = int(config().get("balance_literal_max_shown", 15))
        for h in hits[:mx]:
            rep.warn(h)
        if len(hits) > mx:
            rep.warn(f"… i {len(hits) - mx} kolejnych literałów (biała lista: tools/harness/harness_config.json)")
    rep.summary = f"{len(files)} plików .gd"
    return rep


if __name__ == "__main__":
    setup_stdout()
    args = [Path(a).resolve() for a in sys.argv[1:] if a.endswith(".gd")]
    rr = run(args or None)
    print(rr.render())
    sys.exit(0 if rr.ok else 1)
