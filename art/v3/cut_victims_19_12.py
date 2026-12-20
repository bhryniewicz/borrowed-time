#!/usr/bin/env python3
"""Cięcie dwóch nowych ofiar od autora (19.12.2026): Heretyk i Handlarz → format ofiar v4 (144×216, stopy y=211).

Użycie:  python3 art/v3/cut_victims_19_12.py [--preview DIR]

Źródła (powiększony pixel art, 1 piksel logiczny ≈ 10–11 px):
  art/v3/src/ofiary_19_12/heretic_src.png  – prawie czarne tło (ciemniejszy obrys i cień pod stopami zostają)
  art/v3/src/ofiary_19_12/peddler_src.png  – wpieczona szachownica „przezroczystości” + jasne smugi

Kroki:
 1. Siatka pikseli logicznych: okres i faza z widma gradientu (osobno x/y), granice komórek dociągnięte do
    lokalnych maksimów gradientu (siatka źródła nie jest idealnie równa). Kolor komórki = mediana środka (50 %).
 2. Tło → alfa na siatce logicznej: zalewanie od brzegu (4-sąsiedztwo) po komórkach „tła”; u Handlarza też
    zamknięte jasne, szare wyspy (szachownica między ręką a różańcem). Pojedyncze zbłąkane komórki usuwane.
 3. Kolory → najbliższy token palety (Lab, bez zieleni łaski i `alarm`; czerwień osobną rampą scab/blood).
 4. Skala jak u pozostałych ofiar: logiczny obraz ×12 najbliższym sąsiadem, potem LANCZOS do wysokości
    postaci (głowa→stopy 172 px; priest 185, innocent 170), stopy na y=211, środek w poziomie płótna 144×216 –
    wynik zmiękczony jak paczka „nowy styl” (wpis manifestu `filter: linear`, `display_scale: 0.4`).
 5. Poświata rzadkich (`_glow_1/_2`): kolor `alarm`, alfa = f(odległość od sylwetki) dopasowana do klatek
    paczki (victim_priest_glow_*: wnętrze 137/211, zanik do 0 przy 19/25 px).
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art/v3/src/ofiary_19_12"
OUT = ROOT / "assets/sprites/v3/cellar"
CANVAS = (144, 216)
FOOT_Y = 211          # ostatni wiersz stóp (jak victim_priest/usurer: bbox y … 211)
TOKENS = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]
          if t["value"].startswith("#")}

# name: źródło, ramka postaci w źródle (x0, y0, x1, y1), wiersz źródła = czubek głowy (bez rogów) dla skali
CFG = {
    "heretic": {"src": "heretic_src.png", "box": (380, 190, 900, 1010), "head_y": 280, "warm_gain": 1.15},
    "peddler": {"src": "peddler_src.png", "box": (440, 180, 910, 1010), "head_y": 197},
}
HEAD_TO_FOOT = 172    # głowa→stopy: priest/gambler 185, innocent 170 – nowe są szersze (wór, rękawy), więc niżej


def _rgb(n: str) -> np.ndarray:
    v = TOKENS[n].lstrip("#")
    return np.array([int(v[i:i + 2], 16) for i in (0, 2, 4)], np.float32)


def _lab(c: np.ndarray) -> np.ndarray:
    c = c / 255.0
    c = np.where(c > 0.04045, ((c + 0.055) / 1.055) ** 2.4, c / 12.92)
    m = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]], np.float32)
    xyz = c @ m.T / np.array([0.9505, 1.0, 1.089], np.float32)
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16.0 / 116.0)
    return np.stack([116.0 * f[..., 1] - 16.0, 500.0 * (f[..., 0] - f[..., 1]), 200.0 * (f[..., 1] - f[..., 2])], -1)


# ---------------------------------------------------------------- 1. siatka
def _period(g: np.ndarray, lo: float = 8.0, hi: float = 14.0) -> tuple[float, float]:
    g = g - g.mean()
    x = np.arange(len(g))
    best = (0.0, lo, 0.0)
    for p in np.arange(lo, hi, 0.01):
        z = (g * np.exp(2j * np.pi * x / p)).sum()
        if abs(z) > best[0]:
            best = (abs(z), p, np.angle(z))
    _, p, ang = best
    phase = (ang / (2 * np.pi) * p) % p  # maksimum cos(2πx/p − ang) → granica komórki
    return p, phase


def _bounds(g: np.ndarray, p: float, phase: float) -> list[int]:
    gs = np.convolve(g, np.ones(3) / 3, "same")
    out = []
    k = phase
    while k < len(g):
        lo, hi = int(max(0, k - p * 0.3)), int(min(len(g), k + p * 0.3 + 1))
        out.append(lo + int(np.argmax(gs[lo:hi])) + 1)  # granica między pikselem i a i+1
        k += p
    b = [0] + [v for v in out if 0 < v < len(g) + 1] + [len(g) + 1]
    return sorted(set(b))


def logical(a: np.ndarray) -> np.ndarray:
    """a: HxWx3 float (wycinek) → obraz logiczny hxwx3."""
    gx = np.abs(np.diff(a, axis=1)).sum(axis=(0, 2))
    gy = np.abs(np.diff(a, axis=0)).sum(axis=(1, 2))
    bx = _bounds(gx, *_period(gx))
    by = _bounds(gy, *_period(gy))
    h, w = len(by) - 1, len(bx) - 1
    out = np.zeros((h, w, 3), np.float32)
    for j in range(h):
        y0, y1 = by[j], by[j + 1]
        my = max(1, (y1 - y0) // 4)
        for i in range(w):
            x0, x1 = bx[i], bx[i + 1]
            mx = max(1, (x1 - x0) // 4)
            cell = a[min(y0 + my, y1 - 1):max(y1 - my, y0 + my + 1), min(x0 + mx, x1 - 1):max(x1 - mx, x0 + mx + 1)]
            out[j, i] = np.median(cell.reshape(-1, 3), axis=0)
    return out


# ---------------------------------------------------------------- 2. tło
def _flood(bgmask: np.ndarray) -> np.ndarray:
    lab, _ = ndimage.label(bgmask)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    return np.isin(lab, list(edge))


def mask_heretic(c: np.ndarray) -> np.ndarray:
    """Tło (11,10,12) ±; obrys i cień pod stopami są CIEMNIEJSZE od tła (≈5,3,5) – zostają."""
    lum = c.mean(-1)
    bg = (lum >= 8.0) & (lum <= 14.5) & (np.abs(c[..., 0] - c[..., 2]) < 4)
    return ~_flood(bg)


def mask_peddler(c: np.ndarray) -> np.ndarray:
    """Szachownica 206…255, szara; smugi jaśniejsze. Postać ma czarny obrys – tło = jasne i nienasycone."""
    lum = c.mean(-1)
    sat = c.max(-1) - c.min(-1)
    bg = (lum > 175) & (sat < 22)
    fg = ~_flood(bg)
    # zamknięte wyspy szachownicy (np. między dłonią a różańcem): jasne, szare, ≥ 1 komórka
    lab, n = ndimage.label(bg & fg)
    for k in range(1, n + 1):
        m = lab == k
        if lum[m].mean() > 190 and sat[m].mean() < 14:
            fg &= ~m
    return fg


def clean(fg: np.ndarray) -> np.ndarray:
    lab, n = ndimage.label(fg)
    if n > 1:  # zostaje główna bryła; reszta tylko, gdy duża (np. oderwany kawałek cienia)
        sizes = ndimage.sum(fg, lab, range(1, n + 1))
        keep = [k + 1 for k, s in enumerate(sizes) if s == sizes.max() or s >= 6]
        fg = np.isin(lab, keep)
    # pojedyncze komórki z ≤ 1 sąsiadem (4-sąsiedztwo) – zbłąkane
    nb = ndimage.convolve(fg.astype(int), np.array([[0, 1, 0], [1, 0, 1], [0, 1, 0]]), mode="constant")
    fg &= ~(fg & (nb <= 1))
    # dziury 1-komórkowe wewnątrz – wypełnij
    holes = ndimage.binary_fill_holes(fg) & ~fg
    hl, hn = ndimage.label(holes)
    for k in range(1, hn + 1):
        if (hl == k).sum() <= 1:
            fg |= hl == k
    return fg


# ---------------------------------------------------------------- 3. paleta
BASE = ["void-deep", "iron-shadow", "void", "pause-stripe", "void-2", "wall-seam", "panel", "ash-light",
        "flesh-dark", "flesh", "bone-shade", "bone"]
WARM = ["scab-deep", "scab-dark", "scab", "blood"]


def quantize(c: np.ndarray, warm_gain: float = 1.0) -> np.ndarray:
    warm = (c[..., 0] - c[..., 1] > 14) & (c[..., 0] - c[..., 1] > 0.28 * c[..., 0])
    out = np.zeros_like(c)
    for names, m, g in ((BASE, ~warm, 1.0), (WARM, warm, warm_gain)):
        pal = np.stack([_rgb(n) for n in names])
        d = ((_lab(np.clip(c[m] * g, 0, 255))[:, None, :] - _lab(pal)[None]) ** 2).sum(-1)
        out[m] = pal[d.argmin(1)]
    return out


def outline(rgb: np.ndarray, fg: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Brzeg sylwetki jak u ofiar paczki „nowy styl”: bez czarnego obrysu – skrajna komórka ciemniejsza od
    `void-2` dostaje `void-2` (mediana jasności brzegu victim_priest/usurer/gambler ≈ 34, czyli void/void-2);
    jaśniejsze komórki brzegu zostają."""
    edge = fg & ~ndimage.binary_erosion(fg, np.ones((3, 3)), border_value=0)
    # cienkie elementy (rogi, pazury, różaniec) zostają w kolorach źródła – inaczej znikają w `void-2`
    thick = ndimage.binary_dilation(ndimage.binary_erosion(fg, iterations=2), iterations=3) & fg
    edge &= thick
    v2 = _rgb("void-2")
    rgb = rgb.copy()
    m = edge & (rgb.mean(-1) < v2.mean())
    rgb[m] = v2
    return rgb, fg


# ---------------------------------------------------------------- 4. skala
def place(rgb: np.ndarray, fg: np.ndarray, scale: float) -> Image.Image:
    h, w = fg.shape
    rgba = np.zeros((h, w, 4), np.uint8)
    rgba[..., :3] = rgb.astype(np.uint8)
    rgba[..., 3] = fg * 255
    k = 12
    big = Image.fromarray(rgba, "RGBA").resize((w * k, h * k), Image.NEAREST)
    # premultiplied, żeby LANCZOS nie wciągał koloru tła (0,0,0) w krawędź
    tw, th = round(w * scale), round(h * scale)
    pm = np.asarray(big).astype(np.float32)
    pm[..., :3] *= pm[..., 3:4] / 255.0
    chans = [Image.fromarray(pm[..., i]).resize((tw, th), Image.LANCZOS) for i in range(4)]
    arr = np.stack([np.asarray(ch) for ch in chans], -1)
    a = np.clip(arr[..., 3], 0, 255)
    rgbo = np.where(a[..., None] > 0.5, arr[..., :3] * 255.0 / np.maximum(a[..., None], 1e-3), 0)
    small = np.dstack([np.clip(rgbo, 0, 255), a]).astype(np.uint8)
    small[small[..., 3] < 8] = 0
    im = Image.fromarray(small, "RGBA")
    out = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    bb = im.getchannel("A").getbbox()  # dół = ostatni wiersz stóp/cienia (jak bbox pozostałych ofiar)
    cx = (bb[0] + bb[2]) / 2
    out.alpha_composite(im, (round(CANVAS[0] / 2 - cx), FOOT_Y + 1 - bb[3]))
    return out


# ---------------------------------------------------------------- 5. poświata
GLOW = {1: (137.0, 19.0, 1.5), 2: (211.0, 25.0, 1.5)}  # wnętrze, zasięg [px], wykładnik – dopasowane do victim_priest_glow_* (śr. błąd 3–6 /255)


def glow(sprite: Image.Image, frame: int) -> Image.Image:
    inner, reach, gam = GLOW[frame]
    s = np.asarray(sprite)[..., 3]
    d = ndimage.distance_transform_edt(s < 128)
    a = inner * np.clip(1.0 - d / reach, 0, 1) ** gam
    a = ndimage.gaussian_filter(a, 1.0)
    out = np.zeros(s.shape + (4,), np.uint8)
    out[..., :3] = _rgb("alarm").astype(np.uint8)
    out[..., 3] = np.clip(np.round(a), 0, 255).astype(np.uint8)
    out[out[..., 3] == 0] = 0
    return Image.fromarray(out, "RGBA")


def build(name: str, prev: Path | None) -> None:
    cfg = CFG[name]
    src = np.asarray(Image.open(SRC / cfg["src"]).convert("RGB")).astype(np.float32)
    x0, y0, x1, y1 = cfg["box"]
    crop = src[y0:y1, x0:x1]
    c = logical(crop)
    fg = clean(mask_heretic(c) if name == "heretic" else mask_peddler(c))
    rows = np.nonzero(fg.any(1))[0]
    lh, lw = c.shape[:2]
    # skala: wiersze logiczne czubka głowy i stóp ze współrzędnych źródła
    row_of = lambda yy: int(round((yy - y0) / (crop.shape[0] / lh)))
    head_r, foot_r = row_of(cfg["head_y"]), rows.max()
    scale = HEAD_TO_FOOT / (foot_r - head_r + 1)
    q = quantize(c, cfg.get("warm_gain", 1.0))
    q, fg = outline(q, fg)
    sprite = place(q, fg, scale)
    sprite.save(OUT / f"victim_{name}.png")
    for f in (1, 2):
        glow(sprite, f).save(OUT / f"victim_{name}_glow_{f}.png")
    print(f"{name}: logical {lw}×{lh}, head row {head_r}, foot row {foot_r}, scale {scale:.3f}, "
          f"bbox {sprite.getchannel('A').getbbox()}")
    if prev:
        prev.mkdir(parents=True, exist_ok=True)
        rgba = np.zeros((lh, lw, 4), np.uint8)
        rgba[..., :3] = q.astype(np.uint8)
        rgba[..., 3] = fg * 255
        bg = Image.new("RGBA", (lw, lh), (60, 140, 60, 255))
        bg.alpha_composite(Image.fromarray(rgba, "RGBA"))
        bg.resize((lw * 8, lh * 8), Image.NEAREST).save(prev / f"{name}_logical.png")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", type=Path)
    args = ap.parse_args()
    for n in CFG:
        build(n, args.preview)
