#!/usr/bin/env python3
"""Kwantyzacja grafik automatu do 21 tokenów palety (assets/palette/tokens.json), 17.12.2026.

* `ramp(im, names)` – symbol w jednej rampie tokenów (ciemny → jasny) wg waloru pikseli (percentyle 2–98 %);
  symbole różnią się kształtem i rampą, bez barw spoza palety. Alfa binarna (niżej).
* `nearest(im, names, gain, bias)` – każdy piksel na najbliższy token z listy (Lab); `gain` przyciemnia przed
  dopasowaniem (bordo zamiast czerwieni), `bias` – kara (ΔE) dla tokenów używanych oszczędnie (np. alarm).
* `nearest_split(im, base, warm, warm_thr, warm_sat, warm_gain)` – (18.12.2026) dwie rampy dopasowane jasnością (`luma_match`):
  piksele czerwone (R − G > warm_thr i > warm_sat · R: sztandary, krople krwi) do rampy `warm`, reszta (kamień,
  metal) do `base`. Sam Lab zamieniał przygaszoną czerwień w szarość, gubił krzyż na sztandarze i sypał różowe
  plamki po ciepłym kamieniu. `warm_gain` < 1 przyciemnia czerwień przed dopasowaniem (bordo).
* Alfa (18.12.2026, życzenie autora: wszystko ściśle w palecie, alfa 0/255): wynik każdej funkcji ma alfę binarną
  (`hard_alpha` → `solid_alpha_arr`) – bez półprzezroczystych krawędzi; piksele niewidoczne = (0, 0, 0, 0).
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
TOKENS = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]
          if t["value"].startswith("#")}


def rgb(name: str) -> np.ndarray:
    v = TOKENS[name].lstrip("#")
    return np.array([int(v[i:i + 2], 16) for i in (0, 2, 4)], np.float32)


def _lab(c: np.ndarray) -> np.ndarray:
    c = c / 255.0
    c = np.where(c > 0.04045, ((c + 0.055) / 1.055) ** 2.4, c / 12.92)
    m = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]], np.float32)
    xyz = c @ m.T / np.array([0.9505, 1.0, 1.089], np.float32)
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16.0 / 116.0)
    return np.stack([116.0 * f[..., 1] - 16.0, 500.0 * (f[..., 0] - f[..., 1]), 200.0 * (f[..., 1] - f[..., 2])], -1)


def _luma(c: np.ndarray) -> np.ndarray:
    return c[..., 0] * 0.299 + c[..., 1] * 0.587 + c[..., 2] * 0.114


def hard_alpha(a: np.ndarray) -> np.ndarray:
    """Alfa 0/255 – ta sama reguła co taśmy animatora (`solid_alpha_arr`: krawędź próg 0,5, zanik raster Bayera),
    żeby statyczne symbole pokrywały się z klatką 0 taśm."""
    return solid_alpha_arr(np.clip(a, 0, 255).astype(np.uint8))


def ramp(im: Image.Image, names: list[str]) -> Image.Image:
    a = np.asarray(im.convert("RGBA")).astype(np.float32)
    lum = _luma(a[..., :3])
    vis = a[..., 3] > 32
    lo, hi = (np.percentile(lum[vis], [2, 98]) if vis.any() else (0.0, 255.0))
    u = np.clip((lum - lo) / max(hi - lo, 1.0), 0.0, 1.0)
    idx = np.minimum((u * len(names)).astype(int), len(names) - 1)
    pal = np.stack([rgb(n) for n in names])
    out = a.copy()
    out[..., :3] = pal[idx]
    return Image.fromarray(hard_alpha(out).astype(np.uint8), "RGBA")


def nearest(im: Image.Image, names: list[str], gain: float = 1.0, bias: dict | None = None) -> Image.Image:
    a = np.asarray(im.convert("RGBA")).astype(np.float32)
    pal = np.stack([rgb(n) for n in names])
    lab = _lab(np.clip(a[..., :3] * gain, 0, 255))
    plab = _lab(pal)
    d = np.linalg.norm(lab[..., None, :] - plab[None, None], axis=-1)
    for i, n in enumerate(names):
        d[..., i] += (bias or {}).get(n, 0.0)
    out = a.copy()
    out[..., :3] = pal[np.argmin(d, -1)]
    return Image.fromarray(hard_alpha(out).astype(np.uint8), "RGBA")


def luma_match(a: np.ndarray, names: list[str], gain: float = 1.0) -> np.ndarray:
    """Każdy piksel na token z listy o najbliższej jasności (bez barwy) – rampa jednego materiału bez plamek
    z sąsiedniej barwy (ciepły kamień nie skacze w róż). `a` – RGBA float, wynik – RGBA float (alfa bez zmian)."""
    pal = np.stack([rgb(n) for n in names])
    d = np.abs(gain * _luma(a[..., :3])[..., None] - _luma(pal)[None, None])
    out = a.copy()
    out[..., :3] = pal[np.argmin(d, -1)]
    return out


def nearest_split(im: Image.Image, base: list[str], warm: list[str], warm_thr: int = 14,
                  warm_sat: float = 0.25, warm_gain: float = 1.0) -> Image.Image:
    a = np.asarray(im.convert("RGBA")).astype(np.float32)
    rg = a[..., 0] - a[..., 1]
    red = (rg > warm_thr) & (rg > warm_sat * np.maximum(a[..., 0], 1.0))
    out = np.where(red[..., None], luma_match(a, warm, warm_gain), luma_match(a, base))
    return Image.fromarray(hard_alpha(out), "RGBA")


# ------------------------------------------------------------------ alfa 0/255 (18.12.2026, Animator)
_BAYER4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], np.float32) + 0.5) / 16
EDGE_SOLID = 0.9      # sąsiad z alfą ≥ tej wartości → piksel jest krawędzią kształtu (próg 0,5)
EDGE_CUT = 0.5        # próg alfy na krawędziach
FADE_MIN = 0.06       # poniżej – zanik całkiem przezroczysty


def solid_alpha_arr(a: np.ndarray, block: int = 1) -> np.ndarray:
    """a uint8 (H,W,4) → kopia z alfą tylko 0/255 (RGB bez zmian, przezroczyste → 0).

    Krawędź (antyaliasing obok pełnego kształtu): próg EDGE_CUT. Zanik (poświata, klatka wygaszana alfą, brak pełnego
    sąsiada): raster Bayera 4×4, gęstość ∝ alfa. `block` – siatka napisów (np. 2×2 lp): raster na siatce bloków."""
    out = a.copy()
    h, w = a.shape[:2]
    al = a[..., 3].astype(np.float32) / 255.0
    if block > 1:
        bh, bw = -(-h // block), -(-w // block)
        pad = np.zeros((bh * block, bw * block), np.float32)
        pad[:h, :w] = al
        alb = pad.reshape(bh, block, bw, block).max((1, 3))
    else:
        alb = al
    bh, bw = alb.shape
    p = np.pad(alb, 1)
    nb = np.max(np.stack([p[1 + dy:1 + dy + bh, 1 + dx:1 + dx + bw] for dy in (-1, 0, 1) for dx in (-1, 0, 1)]), 0)
    edge = nb >= EDGE_SOLID
    thr = np.tile(_BAYER4, (bh // 4 + 1, bw // 4 + 1))[:bh, :bw]
    fade = (alb >= FADE_MIN) & (thr < (alb - FADE_MIN) / (1.0 - FADE_MIN))
    keep = np.where(edge, alb >= EDGE_CUT, fade) | (alb >= 0.97)
    if block > 1:
        keep = keep.repeat(block, 0).repeat(block, 1)[:h, :w]
    keep &= a[..., 3] > 0
    out[..., 3] = np.where(keep, 255, 0)
    out[~keep] = 0
    return out


def solid_alpha(im: Image.Image, block: int = 1) -> Image.Image:
    return Image.fromarray(solid_alpha_arr(np.asarray(im.convert("RGBA")), block), "RGBA")
