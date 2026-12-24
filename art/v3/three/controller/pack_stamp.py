#!/usr/bin/env python3
"""Taśma stempla (render.mjs stamp) → assets/sprites/v3/controller/controller_slam.webp + controller_slam.json.

python3 pack_stamp.py <katalog klatek>. Klatki przycięte i ułożone półkami, kolor przemnożony przez alfę; wpis klatki =
[x, y, w, h w arkuszu, dx, dy, skala] w układzie ekranu 1920×1080 (środek odcisku = środek ekranu). Ostatni – uderzenie."""
import json
import sys
from pathlib import Path

import pack


def main():
    files = sorted(Path(sys.argv[1]).glob("f_*.png"))
    pack.HIT = pack.REST = pack.TAPE = pack.TOTAL = 10 ** 6  # bez poprawek taśmy protokołu
    rows = pack.pack(files, "controller_slam", 4096)
    body = ",\n".join("  " + json.dumps(r) for r in rows)
    (pack.OUT / "controller_slam.json").write_text("[\n" + body + "\n]\n")


if __name__ == "__main__":
    main()
