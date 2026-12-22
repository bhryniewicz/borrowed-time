#!/usr/bin/env python3
"""Zieleń gry: z neonowej na przygaszoną (decyzja autora 23.12.2026, wzór: jego ilustracje Alembiku / końca życia).

Przemalowuje PNG/WEBP w `assets/`:
  1. piksele DOKŁADNIE w starych tokenach `grace` / `grace-dark` → nowe wartości (pixel art);
  2. pozostałe zielenie (ilustracje, gradienty, poświaty) → barwa zaciśnięta do HUE, nasycenie do SAT_MAX, jasność
     w dół proporcjonalnie do zdjętego nasycenia. Waga = pasmo barwy × przewaga zieleni; reszta kolorów bez zmian.
Kolejne uruchomienie prawie nic nie zmienia (wartości już zaciśnięte), więc można je powtórzyć dla nowej grafiki.
Pomija mapy danych (kanał G = liczba, nie kolor) i nowe ilustracje autora – SKIP.

  python3 tools/remap_green.py [--write] [--list=<plik>] [ścieżka…]   (bez --write tylko wypisuje pliki)
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image
from PIL.PngImagePlugin import PngInfo

ROOT = Path(__file__).resolve().parents[1]
TOKENS = {(0x9A, 0xD3, 0x7F): (0x71, 0xB0, 0x71), (0x4F, 0x8A, 0x4C): (0x4F, 0x77, 0x51)}
HUE = (117.0, 132.0)
SAT_MAX = 0.38
VAL_DROP = 0.55
SAT_ADD = {"alembic-cage-glow", "alembic-flask-glow", "alembic-furnace-glow"}  # poświaty ADD: przy SAT_MAX szarzeją
SAT_ADD_MAX = 0.46
# Pomieszczenia: pełne dociągnięcie do krzywej z ilustracji autora – jasność piksela → (barwa, nasycenie); jasność
# (luma) bez zmian, więc światło i faktura zostają. Zmierzone na alembik_tlo_autor_v2.webp i tłach końca życia.
GRADE = {"cellar_floor_v4", "cellar_wall_v4", "backroom-panorama"}
CURVE_V = (0, 50, 80, 110, 160, 255)
CURVE_H = (146, 143, 136, 126, 121, 120)
CURVE_S = (0.20, 0.20, 0.25, 0.33, 0.37, 0.36)
LUMA = np.array([0.299, 0.587, 0.114], np.float32)
MARK = "bt_green"  # znacznik w PNG pomieszczenia: już dociągnięte (drugi raz tylko z --force)
MIN_PX, MIN_DELTA = 12, 10  # plik zapisywany, gdy tyle pikseli zmienia się o tyle
SKIP = (
    "sprites/characters/enter/char_enter_motif_",  # mapy zegara wejścia (R/G = czas, kierunek)
    "sprites/characters/paint/char_paint_map_",  # mapa kolejności malowania
    "anim/reels_winfx/fx_crack_",  # mapa pęknięć
    "sprites/v3/credit_hour/credit-hour-bg", "sprites/v3/summary/summary-bg-",  # ilustracje autora = wzór
    "sprites/v3/alembic_room/alembic-room-bg",
)


def _step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def grade(rgb: np.ndarray) -> np.ndarray:
    """Zieleń pomieszczenia → krzywa autora (turkus w cieniach i żółtawa zieleń w światłach znikają)."""
    c = rgb.astype(np.float32)
    v, lo = c.max(1), c.min(1)
    d = np.maximum(v - lo, 1e-6)
    r, g, b = c.T
    hue = np.where(g >= v, 120 + 60 * (b - r) / d, np.where(r >= v, 60 * (g - b) / d, 240 + 60 * (r - g) / d))
    w = _step(70, 95, hue) * (1 - _step(158, 186, hue)) * _step(0, 6, d)
    h2, s2 = np.interp(v, CURVE_V, CURVE_H), np.minimum(d / np.maximum(v, 1e-6), np.interp(v, CURVE_V, CURVE_S))
    m, k = v * (1 - s2), (h2 - 120) / 60
    out = np.stack([m, v, m + k * (v - m)], 1)
    out *= ((c @ LUMA) / np.maximum(out @ LUMA, 1e-6))[:, None]
    return np.clip(np.round(c + (out - c) * w[:, None]), 0, 255).astype(np.uint8)


def recolor(rgb: np.ndarray, sat: float = SAT_MAX) -> np.ndarray:
    """(N, 3) uint8 → (N, 3) uint8."""
    c = rgb.astype(np.float32)
    r, g, b = c[:, 0], c[:, 1], c[:, 2]
    v, lo = c.max(1), c.min(1)
    d = np.maximum(v - lo, 1e-6)
    hue = np.where(g >= v, 120 + 60 * (b - r) / d, np.where(r >= v, 60 * (g - b) / d, 240 + 60 * (r - g) / d))
    s = d / np.maximum(v, 1e-6)
    w = _step(72, 92, hue) * (1 - _step(160, 178, hue)) * _step(3, 12, g - np.maximum(r, b))
    h2 = np.clip(hue, *HUE)
    s2 = np.minimum(s, sat)
    v2 = v * (1 - VAL_DROP * (s - s2))
    m = v2 * (1 - s2)
    k = (h2 - 120) / 60  # HUE leży przy 120° – największy zawsze G
    out = np.stack([m + np.clip(-k, 0, 1) * (v2 - m), v2, m + np.clip(k, 0, 1) * (v2 - m)], 1)
    out = c + (out - c) * w[:, None]
    for a, z in TOKENS.items():
        out[(rgb == a).all(1)] = z
    return np.clip(np.round(out), 0, 255).astype(np.uint8)


def process(p: Path, write: bool) -> int:
    im = Image.open(p)
    if im.info.get(MARK) and "--force" not in sys.argv:
        return 0
    a = np.asarray(im.convert("RGBA")).copy()
    vis = a[..., 3] > 0
    px = a[vis][:, :3]
    key = px[:, 0].astype(np.uint32) << 16 | px[:, 1].astype(np.uint32) << 8 | px[:, 2]
    uq, inv = np.unique(key, return_inverse=True)
    if not len(uq):
        return 0
    src = np.stack([uq >> 16, uq >> 8 & 255, uq & 255], 1).astype(np.uint8)
    dst = grade(src) if p.stem in GRADE else recolor(src, SAT_ADD_MAX if p.stem in SAT_ADD else SAT_MAX)
    delta = np.abs(dst.astype(int) - src).max(1)
    least = 3 if p.stem in GRADE else MIN_DELTA
    n = int((delta[inv] >= least).sum())
    old = np.isin(uq, [a << 16 | b << 8 | c for a, b, c in TOKENS]).any()
    if n < MIN_PX and not old:
        return 0
    n = max(n, 1)
    if write:
        a[vis, :3] = dst[inv]
        out = Image.fromarray(a, "RGBA")
        if im.mode in ("RGB", "L"):
            out = out.convert("RGB")
        if p.suffix == ".webp":
            out.save(p, quality=95, method=6)
        else:
            meta = PngInfo()
            if p.stem in GRADE:
                meta.add_text(MARK, "1")
            out.save(p, optimize=a.size < 40_000_000, pnginfo=meta)
    return n


def main() -> int:
    args = [x for x in sys.argv[1:] if not x.startswith("--")]
    write = "--write" in sys.argv
    files = [Path(x).resolve() for x in args] or sorted(
        p for e in ("*.png", "*.webp") for p in (ROOT / "assets").rglob(e))
    done = []
    for p in files:
        rel = p.relative_to(ROOT).as_posix()
        if any(rel.startswith("assets/" + s) for s in SKIP):
            continue
        n = process(p, write)
        if n:
            done.append("%s\t%d" % (rel, n))
    print("\n".join(done))
    print("%s: %d plików" % ("zmienione" if write else "do zmiany", len(done)))
    for x in sys.argv:
        if x.startswith("--list="):
            Path(x[7:]).write_text("\n".join(done) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
