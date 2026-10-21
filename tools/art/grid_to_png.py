"""Zamienia sprite zapisany jako siatka znaków na PNG w palecie gry.

Plik źródłowy (art/src/<id>.json):
{
  "id": "icon_perk_zapas_piasku",
  "out": "assets/sprites/icons/icon_perk_zapas_piasku.png",
  "legend": {".": null, "S": "shadow", "L": "light"},   # nazwy kolorów z art/palette.json
  "frames": [[ "....", ".SL.", ... ], [ ... ]]           # klatki obok siebie w poziomie
}

Użycie:
  python3 tools/art/grid_to_png.py art/src/<plik>.json [--preview 8]
--preview N zapisuje też powiększony podgląd do art/previews/<id>_xN.png (do obejrzenia, nie do gry).
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def hex_to_rgba(h: str) -> tuple[int, int, int, int]:
    h = h.lstrip("#")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255


def load_palette() -> dict[str, tuple[int, int, int, int]]:
    pal = json.loads((ROOT / "art/palette.json").read_text(encoding="utf-8"))
    colors = {**pal.get("colors", {}), **pal.get("extended", {})}
    return {name: hex_to_rgba(h) for name, h in colors.items()}


def validate(src: dict, palette: dict) -> list[str]:
    errs = []
    legend = src.get("legend", {})
    for ch, name in legend.items():
        if len(ch) != 1:
            errs.append(f"klucz legendy '{ch}' musi być jednym znakiem")
        if name is not None and name not in palette:
            errs.append(f"kolor '{name}' (znak '{ch}') nie istnieje w art/palette.json")
    frames = src.get("frames", [])
    if not frames:
        errs.append("brak klatek")
        return errs
    h = len(frames[0])
    w = len(frames[0][0]) if h else 0
    for fi, fr in enumerate(frames):
        if len(fr) != h:
            errs.append(f"klatka {fi + 1}: {len(fr)} wierszy zamiast {h}")
        for ri, row in enumerate(fr):
            if len(row) != w:
                errs.append(f"klatka {fi + 1} wiersz {ri + 1}: szerokość {len(row)} zamiast {w}")
            for ch in row:
                if ch not in legend:
                    errs.append(f"klatka {fi + 1} wiersz {ri + 1}: znak '{ch}' spoza legendy")
                    break
    return errs


def render(src: dict, palette: dict):
    from PIL import Image

    frames = src["frames"]
    h, w = len(frames[0]), len(frames[0][0])
    img = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    px = img.load()
    for fi, fr in enumerate(frames):
        for y, row in enumerate(fr):
            for x, ch in enumerate(row):
                name = src["legend"][ch]
                if name is not None:
                    px[fi * w + x, y] = palette[name]
    return img


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("source")
    ap.add_argument("--preview", type=int, default=0)
    args = ap.parse_args()
    src_path = Path(args.source)
    if not src_path.is_absolute():
        src_path = ROOT / src_path
    src = json.loads(src_path.read_text(encoding="utf-8"))
    palette = load_palette()
    errs = validate(src, palette)
    if errs:
        print("Błędy w źródle sprite'a:\n  " + "\n  ".join(errs), file=sys.stderr)
        return 1
    img = render(src, palette)
    out = ROOT / src["out"]
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)
    print(f"Zapisano {out.relative_to(ROOT)} ({img.width}×{img.height}, klatek: {len(src['frames'])})")
    if args.preview > 0:
        from PIL import Image

        pdir = ROOT / "art/previews"
        pdir.mkdir(parents=True, exist_ok=True)
        big = img.resize((img.width * args.preview, img.height * args.preview), Image.NEAREST)
        bg = Image.new("RGBA", big.size, palette.get("panel", (53, 52, 65, 255)))
        bg.alpha_composite(big)
        pv = pdir / f"{src['id']}_x{args.preview}.png"
        bg.save(pv)
        print(f"Podgląd: {pv.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
