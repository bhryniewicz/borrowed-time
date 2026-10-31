"""Część `grafika`: 17 tokenów palety, art/palette.json, Pal (pal.gd), piksele PNG.

Użycie:
  python3 tools/harness/check_art.py            # całość
  python3 tools/harness/check_art.py plik.png   # jeden plik
Kod wyjścia 1, gdy są błędy.

Źródło prawdy: docs/grafika/tokens.json (color.tokens, 17 wpisów). Dozwolone w PNG: 16 kolorów
nieprzezroczystych z alfą 0/255. Wyjątki (CLAUDE.md) – biała lista w harness_config.json:
`bulb_glow_globs` (piksele RGB bulb-glow z dowolną alfą) i `dimmed_globs` (przygaszone ikony perków).
"""
from __future__ import annotations

import re
import sys
from pathlib import Path
from typing import Dict, List, Optional, Set, Tuple

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import ROOT, Report, config, load_json, match_glob, rel, setup_stdout  # noqa: E402

TOKENS_PATH = "docs/grafika/tokens.json"
PALETTE_PATH = "art/palette.json"
PAL_GD = "scripts/autoload/pal.gd"
EXPECTED_TOKENS = 17
RGBA = Tuple[int, int, int, float]


def norm_name(name: str) -> str:
    return str(name).strip().lower().replace("-", "_").replace(" ", "_")


def parse_color(value) -> Optional[RGBA]:
    """'#rrggbb', '#rrggbbaa', 'rgba(r,g,b,a)', 'rgb(r,g,b)' → (r, g, b, alpha 0..1)."""
    if not isinstance(value, str):
        return None
    v = value.strip()
    m = re.fullmatch(r"#?([0-9a-fA-F]{6})([0-9a-fA-F]{2})?", v)
    if m:
        h = m.group(1)
        a = int(m.group(2), 16) / 255.0 if m.group(2) else 1.0
        return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a
    m = re.fullmatch(r"rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*(?:,\s*([0-9.]+)\s*)?\)", v)
    if m:
        return int(m.group(1)), int(m.group(2)), int(m.group(3)), float(m.group(4)) if m.group(4) else 1.0
    return None


def same_color(a: RGBA, b: RGBA) -> bool:
    return all(abs(a[i] - b[i]) <= 1 for i in range(3)) and abs(a[3] - b[3]) <= 0.01


def load_tokens(rep: Report) -> Dict[str, RGBA]:
    """Zwraca {nazwa_snake: rgba}; błędy do raportu."""
    try:
        doc = load_json(TOKENS_PATH)
    except FileNotFoundError:
        rep.error(f"brak {TOKENS_PATH}")
        return {}
    except Exception as exc:
        rep.error(f"{TOKENS_PATH}: błędny JSON ({exc})")
        return {}
    tokens = (doc.get("color") or {}).get("tokens") if isinstance(doc, dict) else None
    if not isinstance(tokens, list):
        rep.error(f"{TOKENS_PATH}: brak listy color.tokens")
        return {}
    out: Dict[str, RGBA] = {}
    for t in tokens:
        c = parse_color(t.get("value")) if isinstance(t, dict) else None
        if c is None:
            rep.error(f"{TOKENS_PATH}: nieczytelny token {t}")
            continue
        out[norm_name(t.get("name"))] = c
    if len(out) != EXPECTED_TOKENS:
        rep.error(f"{TOKENS_PATH}: {len(out)} tokenów, oczekiwane {EXPECTED_TOKENS}")
    return out


def _palette_entries(doc) -> Dict[str, object]:
    """Tolerancyjnie: {"colors": {..}}, {"tokens": [..]}, {"color": {"tokens": [..]}}, lista albo płaski słownik."""
    if isinstance(doc, dict):
        if isinstance(doc.get("color"), dict) and isinstance(doc["color"].get("tokens"), list):
            doc = doc["color"]["tokens"]
        elif isinstance(doc.get("tokens"), (list, dict)):
            doc = doc["tokens"]
        elif isinstance(doc.get("colors"), dict):
            merged = dict(doc["colors"])
            for extra_key in ("alpha", "extended"):  # sync_palette.py: 16 kryjących + bulb-glow w "alpha"
                if isinstance(doc.get(extra_key), dict):
                    merged.update(doc[extra_key])
            doc = merged
        elif isinstance(doc.get("colors"), list):
            doc = doc["colors"]
    if isinstance(doc, list):
        return {norm_name(e.get("name") or e.get("id")): e.get("value") or e.get("hex") or e.get("color")
                for e in doc if isinstance(e, dict)}
    if isinstance(doc, dict):
        res: Dict[str, object] = {}
        for k, v in doc.items():
            if k.startswith("_") or k in ("version", "name", "meta", "rules", "note"):
                continue
            res[norm_name(k)] = v.get("value") if isinstance(v, dict) else v
        return res
    return {}


def check_palette_json(rep: Report, tokens: Dict[str, RGBA]) -> None:
    p = ROOT / PALETTE_PATH
    if not p.exists():
        rep.error(f"brak {PALETTE_PATH} (generuje tools/sync_palette.py – Grafik, M0)")
        return
    try:
        entries = _palette_entries(load_json(p))
    except Exception as exc:
        rep.error(f"{PALETTE_PATH}: błędny JSON ({exc})")
        return
    problems = []
    for name, tc in tokens.items():
        c = parse_color(entries.get(name))
        if c is None:
            problems.append(f"brak '{name}'")
        elif not same_color(c, tc):
            problems.append(f"'{name}' ma {entries.get(name)}")
    extra = sorted(set(entries) - set(tokens))
    if extra:
        problems.append("nadmiarowe: " + ", ".join(extra))
    if problems:
        rep.error(f"{PALETTE_PATH} niezgodny z {TOKENS_PATH} (uruchom tools/sync_palette.py): "
                  + "; ".join(problems[:8]) + (" …" if len(problems) > 8 else ""))


_CONST_COLOR = re.compile(r"^const\s+([A-Z][A-Z0-9_]*)\s*(?::\s*Color\s*)?:?=\s*Color(?:\.html)?\s*\((.*?)\)\s*(?:#.*)?$")


def _gd_color(args: str) -> Optional[RGBA]:
    args = args.strip()
    m = re.fullmatch(r"[\"']([^\"']+)[\"']\s*(?:,\s*([0-9.]+))?", args)
    if m:
        c = parse_color(m.group(1))
        if c and m.group(2):
            c = (c[0], c[1], c[2], float(m.group(2)))
        return c
    nums = [x.strip() for x in args.split(",")]
    try:
        f = [float(x) for x in nums]
    except ValueError:
        return None
    if len(f) in (3, 4):
        return round(f[0] * 255), round(f[1] * 255), round(f[2] * 255), f[3] if len(f) == 4 else 1.0
    return None


def check_pal_gd(rep: Report, tokens: Dict[str, RGBA]) -> None:
    p = ROOT / PAL_GD
    if not p.exists():
        rep.error(f"brak {PAL_GD} (generuje tools/sync_palette.py – Grafik, M0)")
        return
    consts: Dict[str, RGBA] = {}
    for n, line in enumerate(p.read_text(encoding="utf-8").splitlines(), start=1):
        m = _CONST_COLOR.match(line.strip())
        if not m:
            continue
        c = _gd_color(m.group(2))
        if c is None:
            rep.error(f"{PAL_GD}:{n}: nieczytelny kolor {m.group(2)}")
            continue
        consts[norm_name(m.group(1))] = c
    for name, tc in tokens.items():
        if name not in consts:
            rep.error(f"{PAL_GD}: brak stałej {name.upper()}")
        elif not same_color(consts[name], tc):
            rep.error(f"{PAL_GD}: {name.upper()} różni się od tokenu ({consts[name]} ≠ {tc})")
    extra = sorted(set(consts) - set(tokens))
    if extra:
        rep.error(f"{PAL_GD}: stałe Color spoza 17 tokenów: {', '.join(x.upper() for x in extra)}")


def allowed_sets(tokens: Dict[str, RGBA]) -> Tuple[Set[Tuple[int, int, int]], Optional[Tuple[int, int, int]]]:
    opaque = {c[:3] for c in tokens.values() if c[3] >= 0.999}
    glow = tokens.get("bulb_glow")
    return opaque, (glow[:3] if glow else None)


def check_png(rep: Report, path: Path, opaque: Set[Tuple[int, int, int]], glow_rgb) -> None:
    try:
        from PIL import Image
    except ImportError:
        rep.error("brak Pillow (pip3 install pillow) – nie da się sprawdzić PNG")
        return
    try:
        img = Image.open(path).convert("RGBA")
    except Exception as exc:
        rep.error(f"{rel(path)}: nie da się otworzyć ({exc})")
        return
    r = rel(path)
    semi_cfg = config().get("png_semi_alpha", {})
    glow_ok = match_glob(r, semi_cfg.get("bulb_glow_globs"))
    dim_ok = match_glob(r, semi_cfg.get("dimmed_globs"))
    colors = img.getcolors(maxcolors=img.width * img.height + 1) or []
    bad: Dict[Tuple[int, int, int], int] = {}
    semi = 0
    for count, (cr, cg, cb, a) in colors:
        if a == 0:
            continue
        rgb = (cr, cg, cb)
        if a != 255:
            if dim_ok and rgb in opaque:
                continue
            if glow_ok and glow_rgb is not None and rgb == glow_rgb:
                continue
            semi += count
            continue
        if rgb not in opaque:
            bad[rgb] = bad.get(rgb, 0) + count
    if semi:
        rep.error(f"{r}: {semi} pikseli półprzezroczystych (dozwolone alfa 0/255; wyjątki w harness_config.json)")
    if bad:
        top = sorted(bad.items(), key=lambda kv: -kv[1])[:5]
        rep.error(f"{r}: kolory spoza 17 tokenów ({len(bad)} różnych): "
                  + ", ".join(f"#{a:02x}{b:02x}{c:02x}×{n}" for (a, b, c), n in top))


def png_files() -> List[Path]:
    cfg = config()
    found = set()
    for d in cfg.get("png_dirs", ["assets/sprites", "assets/anim", "assets/theme"]):
        base = ROOT / d
        if base.is_dir():
            found.update(p.resolve() for p in base.rglob("*.png"))
    ignore = cfg.get("png_ignore_globs", [])
    return sorted(p for p in found if not match_glob(rel(p), ignore))


def run_all() -> Report:
    rep = Report("grafika")
    tokens = load_tokens(rep)
    if not tokens:
        return rep
    check_palette_json(rep, tokens)
    check_pal_gd(rep, tokens)
    opaque, glow = allowed_sets(tokens)
    files = png_files()
    for p in files:
        check_png(rep, p, opaque, glow)
    rep.summary = f"{len(tokens)} tokenów, {len(files)} PNG"
    if not files:
        rep.info("brak PNG w assets/sprites|anim|theme")
    return rep


def run_file(path: Path) -> Report:
    rep = Report(f"grafika: {rel(path)}")
    tokens = load_tokens(rep)
    if tokens:
        opaque, glow = allowed_sets(tokens)
        check_png(rep, path, opaque, glow)
    return rep


if __name__ == "__main__":
    setup_stdout()
    if len(sys.argv) > 1 and sys.argv[1].endswith(".png"):
        rr = run_file(Path(sys.argv[1]).resolve())
    else:
        rr = run_all()
    print(rr.render())
    sys.exit(0 if rr.ok else 1)
