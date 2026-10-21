"""Kontrola grafik: paleta, przezroczystość, rozmiary klatek, zgodność z manifestem.

Użycie:
  python3 tools/harness/check_art.py            # cały manifest + osierocone pliki + źródła siatek
  python3 tools/harness/check_art.py plik.png   # jeden plik
Kod wyjścia 1, gdy są błędy.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from common import ROOT, Report, load_json, rel, setup_stdout  # noqa: E402


def palette_set() -> tuple[set, dict]:
    pal = load_json("art/palette.json")
    colors = {**pal.get("colors", {}), **pal.get("extended", {})}
    rgb = set()
    for h in colors.values():
        h = h.lstrip("#")
        rgb.add((int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)))
    return rgb, pal.get("rules", {})


def check_png(rep: Report, path: Path, allowed: set, rules: dict, expect_size=None, frames: int = 1):
    try:
        from PIL import Image
    except ImportError:
        rep.warn("brak Pillow (pip install pillow) – pomijam kontrolę pikseli")
        return
    try:
        img = Image.open(path).convert("RGBA")
    except Exception as exc:
        rep.error(f"{rel(path)}: nie da się otworzyć ({exc})")
        return
    if expect_size:
        ew, eh = expect_size[0] * frames, expect_size[1]
        if img.size != (ew, eh):
            rep.error(f"{rel(path)}: rozmiar {img.width}×{img.height}, manifest oczekuje {ew}×{eh} ({frames} klatek po {expect_size[0]}×{expect_size[1]})")
    bad_colors: dict = {}
    semi = 0
    pixels = img.get_flattened_data() if hasattr(img, "get_flattened_data") else img.getdata()
    for (r, g, b, a) in pixels:
        if a == 0:
            if not rules.get("allow_transparent", True):
                semi += 1
            continue
        if a != 255 and not rules.get("allow_semi_transparent", False):
            semi += 1
            continue
        if (r, g, b) not in allowed:
            bad_colors[(r, g, b)] = bad_colors.get((r, g, b), 0) + 1
    if semi:
        rep.error(f"{rel(path)}: {semi} pikseli półprzezroczystych (dozwolone tylko alfa 0 lub 255)")
    if bad_colors:
        top = sorted(bad_colors.items(), key=lambda kv: -kv[1])[:5]
        desc = ", ".join(f"#{r:02x}{g:02x}{b:02x}×{n}" for (r, g, b), n in top)
        rep.error(f"{rel(path)}: kolory spoza palety ({len(bad_colors)} różnych): {desc}")


def check_grid_sources(rep: Report):
    sys.path.insert(0, str(ROOT / "tools/art"))
    try:
        from grid_to_png import load_palette, validate  # type: ignore
    except Exception as exc:
        rep.warn(f"nie mogę wczytać tools/art/grid_to_png.py: {exc}")
        return
    palette = load_palette()
    for src in sorted((ROOT / "art/src").glob("*.json")) if (ROOT / "art/src").exists() else []:
        try:
            data = json.loads(src.read_text(encoding="utf-8"))
        except Exception as exc:
            rep.error(f"{rel(src)}: błędny JSON ({exc})")
            continue
        for e in validate(data, palette):
            rep.error(f"{rel(src)}: {e}")


def run_all() -> Report:
    rep = Report("Grafika")
    try:
        allowed, rules = palette_set()
        manifest = load_json("art/manifest.json").get("assets", {})
    except Exception as exc:
        rep.error(f"nie mogę wczytać palety lub manifestu: {exc}")
        return rep
    listed = set()
    counts = {"missing": 0, "placeholder": 0, "final": 0}
    for aid, a in manifest.items():
        p = ROOT / a.get("path", "")
        listed.add(p.resolve())
        st = a.get("status", "missing")
        counts[st] = counts.get(st, 0) + 1
        if st == "missing":
            if p.exists():
                rep.info(f"'{aid}': plik istnieje, a status to 'missing' – zmień na placeholder/final")
            continue
        if not p.exists():
            rep.error(f"'{aid}': status '{st}', ale brak pliku {a.get('path')}")
            continue
        check_png(rep, p, allowed, rules, a.get("size"), a.get("frames", 1))
    sprites = ROOT / "assets/sprites"
    if sprites.exists():
        for png in sprites.rglob("*.png"):
            if png.resolve() not in listed and not png.name.startswith("_"):  # _podglad_* = arkusze podglądu
                rep.warn(f"{rel(png)}: plik bez wpisu w art/manifest.json")
    check_grid_sources(rep)
    rep.info(f"manifest: {counts.get('final', 0)} final, {counts.get('placeholder', 0)} placeholder, {counts.get('missing', 0)} missing")
    return rep


def run_file(path: Path) -> Report:
    rep = Report(f"Grafika: {rel(path)}")
    allowed, rules = palette_set()
    manifest = load_json("art/manifest.json").get("assets", {})
    entry = next((a for a in manifest.values() if (ROOT / a.get("path", "")).resolve() == path.resolve()), None)
    if entry is None and "assets/" in rel(path):
        rep.warn("plik bez wpisu w art/manifest.json")
    check_png(rep, path, allowed, rules, entry.get("size") if entry else None, entry.get("frames", 1) if entry else 1)
    return rep


if __name__ == "__main__":
    setup_stdout()
    if len(sys.argv) > 1 and sys.argv[1].endswith(".png"):
        r = run_file(Path(sys.argv[1]).resolve())
    else:
        r = run_all()
    print(r.render())
    sys.exit(0 if r.ok else 1)
