"""Część `grafika`: tokeny palety (25; liczba z tokens.json), assets/palette/palette.json, Pal (pal.gd), piksele PNG/WebP.

Użycie:
  python3 tools/harness/check_art.py            # całość
  python3 tools/harness/check_art.py plik.png   # jeden plik
Kod wyjścia 1, gdy są błędy.

Źródło prawdy: assets/palette/tokens.json (color.tokens; 25 wpisów od 25.12.2026). Dozwolone w PNG:
kolory kryjące z tokenów z alfą 0/255. Wyjątki (CLAUDE.md) – biała lista w harness_config.json:
`bulb_glow_globs` (piksele RGB bulb-glow z dowolną alfą) i `dimmed_globs` (przygaszone ikony perków).

Wygląd v3 (decyzja autora 09.11.2026, CLAUDE.md): ilustracje świata to tusz – dowolne kolory, alfa,
antyaliasing. Plik jest „ilustracją v3” wg jednej reguły `is_v3()` (konfiguracja `v3` w harness_config.json):
ścieżka pasuje do `v3.paths` albo jego wpis w data/assets.json
ma `filter` z `v3.filters` lub `source` z prefiksem z `v3.source_prefixes`. Dla ilustracji v3 sprawdzamy
tylko, czy plik się otwiera; tokeny palety i alfa pilnują reszty (UI, ramki, ikony pixel art).
"""
from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path
from typing import Dict, List, Optional, Set, Tuple

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import ROOT, Report, config, load_json, match_glob, rel, setup_stdout  # noqa: E402

TOKENS_PATH = "assets/palette/tokens.json"
PALETTE_PATH = "assets/palette/palette.json"
PAL_GD = "scripts/autoload/pal.gd"
# Liczba tokenów nie jest wpisana na sztywno: źródłem jest tools/sync_palette.py (lista EXPECTED – kolejność
# i komplet, zmiana tylko po decyzji autora). Brak narzędzia → tylko „co najmniej 17” (stara paleta).
MIN_TOKENS = 17
RGBA = Tuple[int, int, int, float]


def norm_name(name: str) -> str:
    return str(name).strip().lower().replace("-", "_").replace(" ", "_")


def expected_token_names() -> Optional[List[str]]:
    """Komplet tokenów z tools/sync_palette.py (EXPECTED), nazwy snake_case; None, gdy narzędzia brak."""
    p = ROOT / "tools/sync_palette.py"
    try:
        m = re.search(r"^EXPECTED\s*=\s*\[(.*?)\]", p.read_text(encoding="utf-8"), re.S | re.M)
    except OSError:
        return None
    if not m:
        return None
    return [norm_name(x) for x in re.findall(r'"([^"]+)"', m.group(1))]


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
    expected = expected_token_names()
    if expected is not None:
        missing = sorted(set(expected) - set(out))
        extra = sorted(set(out) - set(expected))
        if missing:
            rep.error(f"{TOKENS_PATH}: brak tokenów z tools/sync_palette.py EXPECTED: {', '.join(missing)}")
        if extra:
            rep.error(f"{TOKENS_PATH}: tokeny spoza tools/sync_palette.py EXPECTED (nowy kolor = decyzja autora): "
                      + ", ".join(extra))
    elif len(out) < MIN_TOKENS:
        rep.error(f"{TOKENS_PATH}: {len(out)} tokenów, oczekiwane co najmniej {MIN_TOKENS}")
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
        rep.error(f"{PAL_GD}: stałe Color spoza tokenów palety: {', '.join(x.upper() for x in extra)}")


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
        rep.error(f"{r}: kolory spoza tokenów palety ({len(bad)} różnych): "
                  + ", ".join(f"#{a:02x}{b:02x}{c:02x}×{n}" for (a, b, c), n in top))


def png_files() -> List[Path]:
    cfg = config()
    found = set()
    exts = cfg.get("image_exts", ["png"])
    for d in cfg.get("png_dirs", ["assets/sprites", "assets/anim", "assets/theme", "assets/ui"]):
        base = ROOT / d
        if base.is_dir():
            for ext in exts:
                found.update(p.resolve() for p in base.rglob(f"*.{ext}"))
    ignore = cfg.get("png_ignore_globs", [])
    return sorted(p for p in found if not match_glob(rel(p), ignore))


_V3_FILES: Optional[Set[str]] = None


def _v3_cfg() -> dict:
    return config().get("v3", {})


def _entry_is_v3(entry: dict, cfg: dict) -> bool:
    if str(entry.get("filter", "")).strip().lower() in cfg.get("filters", ["linear"]):
        return True
    src = str(entry.get("source", "")).strip()
    return any(src.startswith(pre) for pre in cfg.get("source_prefixes", ["v3:"]))


def v3_manifest_files(rep: Optional[Report] = None) -> Set[str]:
    """Pliki (ścieżki względne) oznaczone jako v3 w data/assets.json (nakładki art/v3 scalone 09.11.2026)."""
    global _V3_FILES
    if _V3_FILES is not None:
        return _V3_FILES
    cfg = _v3_cfg()
    by_id: Dict[str, dict] = {}
    try:
        base = load_json(cfg.get("assets_manifest", "data/assets.json"))
        items = base.get("assets", []) if isinstance(base, dict) else base
        for e in items if isinstance(items, list) else []:
            if isinstance(e, dict):
                by_id[str(e.get("id"))] = dict(e)
    except FileNotFoundError:
        pass
    except Exception as exc:
        if rep:
            rep.warn(f"data/assets.json: nie da się wczytać do reguły v3 ({exc})")
    out: Set[str] = set()
    for e in by_id.values():
        f = e.get("file")
        if isinstance(f, str) and _entry_is_v3(e, cfg):
            out.add(f.strip().lstrip("./"))
    _V3_FILES = out
    return out


def is_v3(relpath: str) -> bool:
    """Jedyna reguła „ilustracja v3” (pomijamy tokeny palety i alfę)."""
    return match_glob(relpath, _v3_cfg().get("paths")) or relpath in v3_manifest_files()


def check_v3_image(rep: Report, path: Path) -> None:
    """Ilustracja v3: tylko czy plik się otwiera."""
    try:
        from PIL import Image
        with Image.open(path) as img:
            img.load()
    except ImportError:
        rep.error("brak Pillow (pip3 install pillow) – nie da się sprawdzić PNG")
    except Exception as exc:
        rep.error(f"{rel(path)}: nie da się otworzyć ({exc})")


def check_image(rep: Report, path: Path, opaque, glow_rgb) -> bool:
    """Zwraca True, gdy plik potraktowano jako ilustrację v3."""
    if is_v3(rel(path)):
        check_v3_image(rep, path)
        return True
    check_png(rep, path, opaque, glow_rgb)
    return False


def run_anim_v3_check(rep: Report) -> None:
    """Opcjonalnie: tools/art/anim_v3.py check (gdy narzędzie istnieje). Stary tools/art/anim.py – nie wołamy."""
    tool = ROOT / _v3_cfg().get("anim_check_tool", "tools/art/anim_v3.py")
    if not tool.exists():
        rep.info(f"brak {rel(tool)} – pomijam sprawdzenie animacji v3")
        return
    try:
        proc = subprocess.run([sys.executable, str(tool), "check"], capture_output=True, text=True,
                              encoding="utf-8", errors="replace", cwd=str(ROOT), timeout=300)
    except Exception as exc:
        rep.error(f"{rel(tool)} check: awaria ({type(exc).__name__}: {exc})")
        return
    if proc.returncode != 0:
        tail = (proc.stdout + proc.stderr).strip().splitlines()[-15:]
        rep.error(f"{rel(tool)} check: kod {proc.returncode}: " + " | ".join(tail))
    else:
        rep.info(f"{rel(tool)} check: OK")


def run_all() -> Report:
    rep = Report("grafika")
    tokens = load_tokens(rep)
    if not tokens:
        return rep
    check_palette_json(rep, tokens)
    check_pal_gd(rep, tokens)
    opaque, glow = allowed_sets(tokens)
    files = png_files()
    v3_manifest_files(rep)
    n_v3 = sum(1 for p in files if check_image(rep, p, opaque, glow))
    run_anim_v3_check(rep)
    rep.summary = f"{len(tokens)} tokenów, {len(files)} PNG/WebP (v3: {n_v3}, pixel art: {len(files) - n_v3})"
    if not files:
        rep.info("brak PNG w assets/sprites|anim|theme")
    return rep


def run_file(path: Path) -> Report:
    rep = Report(f"grafika: {rel(path)}")
    tokens = load_tokens(rep)
    if tokens:
        opaque, glow = allowed_sets(tokens)
        check_image(rep, path, opaque, glow)
    return rep


if __name__ == "__main__":
    setup_stdout()
    if len(sys.argv) > 1 and sys.argv[1].lower().endswith((".png", ".webp")):
        rr = run_file(Path(sys.argv[1]).resolve())
    else:
        rr = run_all()
    print(rr.render())
    sys.exit(0 if rr.ok else 1)
