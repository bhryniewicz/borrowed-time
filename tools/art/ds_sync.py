"""Pilnuje, czy wygląd gry jest zsynchronizowany z systemem designu „Borrowed Time”.

Porównuje pliki wyglądu (paleta, sprite'y, grafiki, animacje, motywy, sceny UI, manifest grafik)
z punktem odniesienia z ostatniej synchronizacji: docs/grafika/ds_snapshot.json.
Wykrywa też zmiany zrobione poza Claude (np. eksport z Aseprite).

Dwa zakresy:
  domyślny (grafik)        – wszystko poza animacjami
  --scope anim (animator)  – tylko art/anim_v3/ (opisy animacji v3) i assets/anim/

Użycie:
  python3 tools/art/ds_sync.py status [--scope anim]                 # co zmieniło się od ostatniej synchronizacji
  python3 tools/art/ds_sync.py snapshot [--scope anim] --note "…"    # po publikacji: punkt odniesienia + wpis w dzienniku
  python3 tools/art/ds_sync.py snapshot <ścieżki> --note "bez zmian w systemie: …"   # tylko wybrane pliki
  python3 tools/art/ds_sync.py palette [tokens.json]                 # art/palette.json vs tokeny (domyślnie docs/grafika/tokens.json)
  python3 tools/art/ds_sync.py hook-stop [--scope anim]              # hook Stop agenta (JSON ze stdin)
"""
from __future__ import annotations

import datetime as dt
import fnmatch
import hashlib
import json
import os
import sys
from pathlib import Path

ROOT = Path(os.environ.get("CLAUDE_PROJECT_DIR") or Path(__file__).resolve().parents[2])
SNAPSHOT = ROOT / "docs/grafika/ds_snapshot.json"
REGISTER = ROOT / "docs/grafika/DESIGN_SYSTEM.md"

WATCH = [
    "art/palette.json",
    "art/src/**/*.json",
    "art/anim_v3/**/*",
    "art/aseprite/**/*",
    "assets/**/*.png", "assets/**/*.svg", "assets/**/*.aseprite", "assets/**/*.gif",
    "assets/**/*.ttf", "assets/**/*.otf", "assets/**/*.woff2", "assets/**/*.tres",
    "scenes/**/*.tscn",
    "shaders/**/*",
    "data/assets.json",
]
IGNORE = ["art/previews/**", "**/*.import", ".godot/**", "**/.gitkeep", "**/*.uid"]

PATH_CATEGORY = [  # kolejność ma znaczenie; nazwy = kategorie systemu designu (docs/grafika/DESIGN_SYSTEM.md)
    ("/anim/", "Animacje"),
    ("art/anim_v3/", "Animacje"),
    ("art/palette.json", "Fundamenty"),
    ("assets/palette/", "Fundamenty"),
    ("assets/theme/main_theme", "Fundamenty"),
    ("assets/fonts/", "Fundamenty"),
    ("assets/theme/", "Interfejs"),
    ("art/src/theme_", "Interfejs"),
    ("data/assets.json", "manifest grafik"),
    ("scenes/cellar/", "Ekrany"),
    ("scenes/screens/", "Ekrany"),
    ("scenes/main/", "Ekrany"),
    ("tests/scenes/", "sceny testowe"),
    ("scenes/game/", "sceny testowe"),
    ("scenes/ui/", "Interfejs"),
    ("shaders/", "Interfejs"),
    ("assets/sprites/resources/", "Zasoby"),
    ("assets/sprites/machines/", "Maszyny"),
    ("assets/sprites/gore/", "Maszyny"),
    ("assets/sprites/victims/", "Postacie"),
    ("assets/sprites/helpers/", "Postacie"),
    ("assets/sprites/characters/", "Postacie"),
    ("assets/sprites/backgrounds/", "Postacie"),
    ("assets/sprites/backroom/", "Zaplecze"),
    ("assets/sprites/rooms/", "Zaplecze"),
    ("assets/sprites/trophies/", "Zaplecze"),
    ("assets/sprites/counter/", "Lada"),
    ("assets/cards/", "Koperty i karty"),
    ("assets/sprites/cards/", "Koperty i karty"),
    ("assets/sprites/ui/", "Interfejs"),
    ("stain", "Maszyny"),
    ("machine", "Maszyny"),
    ("victim", "Postacie"),
    ("demon", "Postacie"),
    ("card", "Koperty i karty"),
    ("envelope", "Koperty i karty"),
    ("perk", "Drzewka"),
    ("icon", "Interfejs"),
]
SCOPES = {
    "visual": {"who": "grafik", "skill": "system-designu", "flag": "", "label": "grafika"},
    "anim": {"who": "animator", "skill": "animacja-pixel", "flag": " --scope anim", "label": "animacje"},
}


def setup_stdout() -> None:
    for s in (sys.stdout, sys.stderr):
        try:
            s.reconfigure(encoding="utf-8")
        except Exception:
            pass


def rel(p: Path) -> str:
    return p.resolve().relative_to(ROOT.resolve()).as_posix()


def matches(path: str, patterns: list[str]) -> bool:
    for pat in patterns:
        if fnmatch.fnmatch(path, pat):
            return True
        if "/**/" in pat and fnmatch.fnmatch(path, pat.replace("/**/", "/")):
            return True
    return False


def in_scope(path: str, scope: str) -> bool:
    is_anim = path.startswith(("art/anim/", "art/anim_v3/", "assets/anim/"))  # art/anim/ – stare wpisy migawki
    return is_anim if scope == "anim" else not is_anim


def scan() -> dict[str, str]:
    out: dict[str, str] = {}
    for top in {p.split("/")[0] for p in WATCH}:
        base = ROOT / top
        if base.is_file():
            cand = [base]
        elif base.is_dir():
            cand = [p for p in base.rglob("*") if p.is_file()]
        else:
            continue
        for f in cand:
            r = rel(f)
            if matches(r, WATCH) and not matches(r, IGNORE):
                out[r] = hashlib.sha256(f.read_bytes()).hexdigest()
    return out


def load_snapshot() -> dict | None:
    if not SNAPSHOT.exists():
        return None
    try:
        return json.loads(SNAPSHOT.read_text(encoding="utf-8"))
    except Exception:
        return None


def manifest_categories() -> dict[str, str]:
    """Kategorie z data/assets.json ({"assets": [{"id", "file", "source", "category", …}]})."""
    p = ROOT / "data/assets.json"
    if not p.exists():
        return {}
    try:
        assets = json.loads(p.read_text(encoding="utf-8")).get("assets", [])
    except Exception:
        return {}
    if isinstance(assets, dict):
        assets = list(assets.values())
    cats = {}
    for a in assets:
        if not isinstance(a, dict):
            continue
        for k in ("file", "path", "source"):
            if a.get(k) and a.get("category"):
                cats[str(a[k]).split(" ")[0]] = a["category"]
    return cats


def category(path: str, cats: dict[str, str]) -> str:
    if path in cats:
        return cats[path]
    low = path.lower()
    for key, cat in PATH_CATEGORY:
        if key in low:
            return cat
    return "do przypisania"


def diff(scope: str) -> tuple[dict | None, dict[str, list[str]]]:
    snap = load_snapshot()
    now = {p: h for p, h in scan().items() if in_scope(p, scope)}
    old = {p: h for p, h in (snap or {}).get("files", {}).items() if in_scope(p, scope)}
    changes = {
        "nowe": sorted(set(now) - set(old)),
        "zmienione": sorted(p for p in now if p in old and now[p] != old[p]),
        "usunięte": sorted(set(old) - set(now)),
    }
    return snap, changes


def count(changes: dict[str, list[str]]) -> int:
    return sum(len(v) for v in changes.values())


def render(changes: dict[str, list[str]]) -> str:
    cats = manifest_categories()
    by_cat: dict[str, list[str]] = {}
    for kind, paths in changes.items():
        for p in paths:
            by_cat.setdefault(category(p, cats), []).append(f"{kind}: {p}")
    lines = []
    for cat in sorted(by_cat):
        lines.append(f"- {cat}")
        lines += [f"    {x}" for x in by_cat[cat]]
    return "\n".join(lines)


def cmd_status(as_json: bool, scope: str) -> int:
    snap, changes = diff(scope)
    total = count(changes)
    other = "anim" if scope == "visual" else "visual"
    _, oc = diff(other)
    on = count(oc)
    tail = f"\n(Poza tym {on} zmian w zakresie: {SCOPES[other]['label']} – {SCOPES[other]['who']}.)" if on else ""
    if as_json:
        print(json.dumps({"scope": scope, "snapshot": bool(snap), "synced_at": (snap or {}).get("synced_at"), **changes},
                         ensure_ascii=False, indent=2))
        return 0
    flag = SCOPES[scope]["flag"]
    if snap is None:
        print("Brak punktu odniesienia (docs/grafika/ds_snapshot.json) – potrzebna PIERWSZA synchronizacja:")
        print("porównaj grę z systemem designu, uzupełnij system, potem:")
        print(f'  python3 tools/art/ds_sync.py snapshot{flag} --note "pierwsza synchronizacja"')
        print(f"Plików w zakresie '{SCOPES[scope]['label']}': {total}" + tail)
        return 0
    if total == 0:
        print(f"Zakres '{SCOPES[scope]['label']}' zsynchronizowany z systemem designu (ostatnio: {snap.get('synced_at')})." + tail)
        return 0
    print(f"Zmiany ({SCOPES[scope]['label']}) od ostatniej synchronizacji ({snap.get('synced_at')}): {total}")
    print(render(changes) + tail)
    return 0


def append_log(note: str, n: int, who: str) -> None:
    if not REGISTER.exists():
        return
    text = REGISTER.read_text(encoding="utf-8")
    head = "## Dziennik synchronizacji"
    if head not in text:
        text = text.rstrip() + f"\n\n{head}\n\n| Data | Co zsynchronizowano | Kto |\n| --- | --- | --- |\n"
    i = text.find(head)
    nxt = text.find("\n## ", i + len(head))
    section = text[i: nxt if nxt >= 0 else len(text)]
    row = f"| {dt.date.today().isoformat()} | {note} ({n} plików) | {who} |\n"
    new_section = section.rstrip("\n") + "\n" + row
    text = text[:i] + new_section + (("\n" + text[nxt:].lstrip("\n")) if nxt >= 0 else "")
    REGISTER.write_text(text, encoding="utf-8")


def cmd_snapshot(paths: list[str], note: str, scope: str) -> int:
    if not note:
        print('Podaj --note "co zsynchronizowano" (trafi do dziennika).', file=sys.stderr)
        return 2
    now = scan()
    snap = load_snapshot() or {"files": {}}
    files = dict(snap.get("files", {}))
    if paths:
        targets = [Path(p).as_posix().lstrip("./") for p in paths]
        for t in targets:
            if t in now:
                files[t] = now[t]
            else:
                files.pop(t, None)
        n = len(targets)
    else:
        now_s = {p: h for p, h in now.items() if in_scope(p, scope)}
        old_s = {p: h for p, h in files.items() if in_scope(p, scope)}
        n = sum(1 for p in now_s if old_s.get(p) != now_s[p]) + len(set(old_s) - set(now_s))
        files = {p: h for p, h in files.items() if not in_scope(p, scope)}
        files.update(now_s)
    snap.update({"synced_at": dt.datetime.now().isoformat(timespec="seconds"), "note": note, "files": files})
    SNAPSHOT.parent.mkdir(parents=True, exist_ok=True)
    SNAPSHOT.write_text(json.dumps(snap, ensure_ascii=False, indent=1, sort_keys=True) + "\n", encoding="utf-8")
    append_log(note, n, SCOPES[scope]["who"])
    print(f"Zapisano punkt odniesienia ({SCOPES[scope]['label']}: {n} zmienionych plików) i wpis w dzienniku.")
    return 0


def cmd_palette(tokens_path: str) -> int:
    pal = json.loads((ROOT / "art/palette.json").read_text(encoding="utf-8"))
    game = {k: v.lower().replace(" ", "") for k, v in
            {**pal.get("colors", {}), **pal.get("extended", {}), **pal.get("alpha", {})}.items()}
    tok = json.loads(Path(tokens_path).read_text(encoding="utf-8"))
    ds = {}
    for t in tok.get("color", {}).get("tokens", []):
        v = t.get("value")
        if isinstance(v, dict):
            v = next(iter(v.values()), None)
        if isinstance(v, str) and (v.startswith("#") or v.startswith("rgba(")):
            ds[t["name"]] = v.lower().replace(" ", "")
    problems = []
    for k, v in game.items():
        if k not in ds:
            problems.append(f"w grze jest '{k}' {v}, w systemie designu brak tokenu")
        elif ds[k] != v:
            problems.append(f"'{k}': gra {v} ≠ system {ds[k]}")
    for k, v in ds.items():
        if k not in game:
            problems.append(f"w systemie jest token '{k}' {v}, w art/palette.json brak")
    if problems:
        print("Paleta NIE jest zgodna:\n  " + "\n  ".join(problems))
        return 1
    print(f"Paleta zgodna ({len(game)} kolorów).")
    return 0


def cmd_hook_stop(scope: str) -> int:
    try:
        payload = json.load(sys.stdin)
    except Exception:
        payload = {}
    if payload.get("stop_hook_active"):
        return 0  # już raz przypomniano w tej turze – nie zapętlaj
    try:
        snap, changes = diff(scope)
    except Exception as exc:
        print(f"[ds_sync] pominięto kontrolę: {exc}", file=sys.stderr)
        return 0
    total = count(changes)
    s = SCOPES[scope]
    if snap is None and (scope == "visual" or total):
        sys.stderr.write(
            f"System designu nie ma jeszcze punktu odniesienia dla zakresu '{s['label']}'. Jeśli w tej sesji zmieniałeś "
            f"cokolwiek w tym zakresie, zsynchronizuj system designu według skilla {s['skill']} i zakończ: "
            f'python tools/art/ds_sync.py snapshot{s["flag"]} --note "pierwsza synchronizacja". '
            "Jeśli autor tylko o coś pytał, powiedz mu, że pierwsza synchronizacja wciąż czeka.\n")
        return 2
    if total == 0:
        return 0
    sys.stderr.write(
        f"Zmiany ({s['label']}) od ostatniej synchronizacji z systemem designu ({total} plików):\n"
        + render(changes)
        + f"\n\nZanim skończysz: zaktualizuj te kategorie w systemie designu według skilla {s['skill']} "
        "(odczytaj system, zmień tylko te kategorie, opublikuj pod tym samym linkiem), potem "
        f'python tools/art/ds_sync.py snapshot{s["flag"]} --note "<co zsynchronizowano>". '
        "Pliki, które nie zmieniają nic w systemie, zatwierdź osobno: "
        'python tools/art/ds_sync.py snapshot <ścieżki> --note "bez zmian w systemie: <powód>". '
        "Jeśli autor wprost kazał odłożyć synchronizację, napisz to w raporcie i zakończ.\n")
    return 2


def main() -> int:
    setup_stdout()
    args = sys.argv[1:]
    if not args:
        print(__doc__)
        return 0
    cmd, rest = args[0], args[1:]
    scope = "visual"
    if "--scope" in rest:
        i = rest.index("--scope")
        scope = "anim" if rest[i + 1:i + 2] == ["anim"] else "visual"
        rest = rest[:i] + rest[i + 2:]
    note = ""
    if "--note" in rest:
        i = rest.index("--note")
        note = " ".join(rest[i + 1:i + 2])
        rest = rest[:i] + rest[i + 2:]
    if cmd == "status":
        return cmd_status("--json" in rest, scope)
    if cmd == "snapshot":
        return cmd_snapshot([r for r in rest if r not in ("--all", "--json")], note, scope)
    if cmd == "palette":
        return cmd_palette(rest[0] if rest else str(ROOT / "docs/grafika/tokens.json"))
    if cmd == "hook-stop":
        return cmd_hook_stop(scope)
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main())
