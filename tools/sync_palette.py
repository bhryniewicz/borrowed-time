"""Paleta gry z tokenów systemu designu „Borrowed Time” (27 tokenów; liczba = długość EXPECTED).

Czyta tokens.json (color.tokens[*].name/value) i generuje:
  scripts/autoload/pal.gd          autoload `Pal` (GENEROWANY – nie edytuj ręcznie)
  assets/palette/palette.json                 kopia dla narzędzi grafika (grid_to_png, harness, ds_sync)

Użycie:
  python3 tools/sync_palette.py [assets/palette/tokens.json]
  python3 tools/sync_palette.py [tokens.json] --check   # tylko sprawdza, czy wygenerowane pliki są aktualne

Python 3.9 (bez `match`).
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_TOKENS = ROOT / "assets/palette/tokens.json"
OUT_PAL = ROOT / "scripts/autoload/pal.gd"
OUT_JSON = ROOT / "assets/palette/palette.json"

# Kolejność i komplet tokenów – zmiana tylko po decyzji autora (DECYZJE.md), razem z tokens.json.
EXPECTED = [
    "void", "void-2", "panel", "wall-seam", "pause-stripe", "ash-light",
    "bone", "bone-shade", "flesh", "flesh-dark", "alarm", "blood", "scab",
    "grace", "grace-dark", "ink",
    # 15.11.2026 (decyzja autora, Q-320): kolory grafiki przycisków `assets/ui/buttons/`
    "void-deep", "iron-shadow", "scab-dark", "scab-deep",
    # 25.12.2026 (decyzja autora): stare złoto monet – waluta „Krew” staje się pieniędzmi
    "gold", "gold-dark",
    # 25.12.2026 (decyzja autora): niebieski wyładowań – rodzina pułapek Tesla
    "volt", "volt-dark",
    # 25.12.2026 (próba autora, cofnięcie: art/v3/three/roj_25_12/_stal/README.md): stal – jasny metal maszyn i pułapek
    "steel", "steel-dark",
    "bulb-glow",
]
# Litery siatek pikseli (art/src, bundle.js systemu designu). bulb-glow nie ma litery (alfa – tylko w scenie).
LETTERS = {
    "V": "void", "v": "void-2", "A": "panel", "W": "wall-seam", "P": "pause-stripe", "a": "ash-light",
    "B": "bone", "b": "bone-shade", "F": "flesh", "f": "flesh-dark", "R": "alarm", "r": "blood",
    "D": "scab", "G": "grace", "g": "grace-dark", "K": "ink",
    "X": "void-deep", "I": "iron-shadow", "S": "scab-dark", "s": "scab-deep",
    "O": "gold", "o": "gold-dark", "E": "volt", "e": "volt-dark",
    "M": "steel", "m": "steel-dark",
}
# Słowniki ról (M0 §5). Wartości = nazwy tokenów.
FAMILY_FRAME = [("verdict", "blood"), ("penance", "bone-shade"), ("trial", "flesh")]
RARITY_FRAME = [None, "ash-light", "flesh-dark", "flesh", "bone-shade", "blood", "alarm", "bone"]
CRYSTAL = [("quartz", "flesh-dark"), ("garnet", "flesh"), ("onyx", "blood"), ("opal", "alarm")]
BRANCH = [("hourglass", "flesh"), ("machines", "ash-light"), ("draftsman", "bone-shade"),
          ("victims", "blood"), ("helpers", "grace"), ("gamble", "bone")]

HEX_RE = re.compile(r"^#[0-9a-fA-F]{6}$")
RGBA_RE = re.compile(r"^rgba\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*,\s*([0-9.]+)\s*\)$")


def const_name(token: str) -> str:
    return token.upper().replace("-", "_")


def load_tokens(path: Path) -> list:
    data = json.loads(path.read_text(encoding="utf-8"))
    out = []
    for t in data.get("color", {}).get("tokens", []):
        v = t.get("value")
        if isinstance(v, dict):  # tokeny z motywami: bierzemy pierwszy (jedyny motyw „Piwnica”)
            v = next(iter(v.values()), None)
        out.append({"name": t["name"], "value": str(v).strip(), "usage": t.get("usage", "")})
    return out


def check_tokens(tokens: list) -> list:
    errs = []
    names = [t["name"] for t in tokens]
    if len(tokens) != len(EXPECTED):
        errs.append(f"oczekiwano {len(EXPECTED)} tokenów, jest {len(tokens)}")
    missing = [n for n in EXPECTED if n not in names]
    extra = [n for n in names if n not in EXPECTED]
    if missing:
        errs.append("brak tokenów: " + ", ".join(missing))
    if extra:
        errs.append("nieznane tokeny (nowy kolor = decyzja autora): " + ", ".join(extra))
    for t in tokens:
        if t["name"] == "bulb-glow":
            if not RGBA_RE.match(t["value"]):
                errs.append(f"bulb-glow: oczekiwano rgba(r, g, b, a), jest {t['value']}")
        elif not HEX_RE.match(t["value"]):
            errs.append(f"{t['name']}: oczekiwano #rrggbb, jest {t['value']}")
    return errs


def gd_color(t: dict) -> str:
    m = RGBA_RE.match(t["value"])
    if m:
        r, g, b, a = int(m.group(1)), int(m.group(2)), int(m.group(3)), float(m.group(4))
        return f'Color("#{r:02x}{g:02x}{b:02x}", {a:g})'
    return f'Color("{t["value"].lower()}")'


def gen_pal_gd(tokens: list, src: str) -> str:
    lines = [
        "# GENEROWANY przez tools/sync_palette.py z " + src + " – NIE EDYTUJ RĘCZNIE.",
        "# Zmiana palety = decyzja autora → tokens.json systemu designu → python3 tools/sync_palette.py.",
        "# Autoload `Pal` (bez class_name – M0 §14).",
        "extends Node",
        "",
    ]
    for t in tokens:
        lines.append(f"const {const_name(t['name'])} := {gd_color(t)}")
    lines.append("")
    lines.append("# Role (M0 §5, grafika/00_styl_i_zasady.md §2).")
    def dict_block(name: str, pairs: list) -> None:
        lines.append(f"const {name}: Dictionary = {{")
        for k, v in pairs:
            lines.append(f'\t&"{k}": {const_name(v)},')
        lines.append("}")

    def array_block(name: str, items: list) -> None:
        lines.append(f"const {name}: Array = [")
        for v in items:
            lines.append("\t" + ("null" if v is None else const_name(v)) + ",")
        lines.append("]")

    dict_block("FAMILY_FRAME", FAMILY_FRAME)
    array_block("RARITY_FRAME", RARITY_FRAME)
    dict_block("CRYSTAL", CRYSTAL)
    dict_block("BRANCH", BRANCH)
    lines.append("")
    return "\n".join(lines)


def gen_palette_json(tokens: list, src: str) -> str:
    colors = {t["name"]: t["value"].lower() for t in tokens if t["name"] != "bulb-glow"}
    alpha = {t["name"]: t["value"] for t in tokens if t["name"] == "bulb-glow"}
    data = {
        "version": 3,
        "_note": "GENEROWANY przez tools/sync_palette.py z " + src + " – nie edytuj ręcznie. " + str(len(tokens)) + " tokenów: "
                 + str(len(tokens) - 1) + " kryjących (colors) + bulb-glow (alpha, tylko w scenie, nigdy w PNG). Nazwy = tokeny systemu designu.",
        "colors": colors,
        "alpha": alpha,
        "letters": LETTERS,
        "rules": {"allow_transparent": True, "allow_semi_transparent": False},
    }
    return json.dumps(data, ensure_ascii=False, indent=2) + "\n"


def gen_gpl(tokens: list) -> str:
    out = ["GIMP Palette", "Name: Borrowed Time", "Columns: 8", "#"]
    for t in tokens:
        if t["name"] == "bulb-glow":
            continue
        h = t["value"].lstrip("#")
        r, g, b = int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)
        out.append(f"{r:3d} {g:3d} {b:3d}\t{t['name']} #{h.lower()}")
    return "\n".join(out) + "\n"


def gen_hex(tokens: list) -> str:
    return "\n".join(t["value"].lstrip("#").lower() for t in tokens if t["name"] != "bulb-glow") + "\n"


def main() -> int:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    check_only = "--check" in sys.argv[1:]
    src_path = Path(args[0]) if args else DEFAULT_TOKENS
    if not src_path.is_absolute():
        src_path = (Path.cwd() / src_path).resolve()
    tokens = load_tokens(src_path)
    errs = check_tokens(tokens)
    if errs:
        print("tokens.json niepoprawny:\n  " + "\n  ".join(errs), file=sys.stderr)
        return 1
    order = {n: i for i, n in enumerate(EXPECTED)}
    tokens.sort(key=lambda t: order[t["name"]])
    try:
        src = src_path.relative_to(ROOT).as_posix()
    except ValueError:
        src = src_path.name
    outputs = {
        OUT_PAL: gen_pal_gd(tokens, src),
        OUT_JSON: gen_palette_json(tokens, src),
    }
    stale = []
    for path, text in outputs.items():
        current = path.read_text(encoding="utf-8") if path.exists() else None
        if current != text:
            stale.append(path.relative_to(ROOT).as_posix())
            if not check_only:
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(text, encoding="utf-8")
    if check_only:
        if stale:
            print("Nieaktualne (uruchom tools/sync_palette.py): " + ", ".join(stale))
            return 1
        print(f"Paleta aktualna ({len(tokens)} tokenów).")
        return 0
    print(f"{len(tokens)} tokenów z {src}. Zapisano: " + (", ".join(stale) if stale else "nic (bez zmian)"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
