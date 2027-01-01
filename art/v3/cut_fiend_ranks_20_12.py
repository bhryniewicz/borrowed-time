#!/usr/bin/env python3
"""Cięcie arkusza rang demonów od autora (20.12.2026) → 17 sprite'ów stworów z fal.

Użycie:  python3 art/v3/cut_fiend_ranks_20_12.py [--preview DIR] [--recolor]

25.12.2026 (demony zamiast ludzi): domyślnie CZYSTE WYCIĘCIE – piksele i kolory autora 1:1, bez skalowania; tylko
tło → alfa, wspólna linia stóp (FOOT_PAD) i płótno wg środka masy (kroki 1 i 4 poniżej). Wysokość na ekranie ustala
`display_scale` w data/assets.json. `--recolor` = dawna droga z 20.12 (kroki 2–3).

Źródło: art/v3/src/demony_rangi_20_12/demony_rangi_src.png (1536×1024, tło ≈ (10,9,11), 6 grup z podpisami i liniami
podłoża). Pixel art jest rozmyty (piksel logiczny ≈ 2,5–3 px, nierówny, wygładzony), więc – inaczej niż
cut_victims_19_12.py – siatki NIE da się pewnie wykryć: pracujemy na pikselach źródła (mediana 3×3 zamiast mediany
komórki) i zmniejszamy je razem.

Kroki:
 1. Wycinki: stałe pasy grup (wiersz stóp = góra linii podłoża − 1, linia i podpisy odcięte); w pasie podział na
    postacie po pustych kolumnach. Tło → alfa: zalewanie od brzegu wycinka po pikselach ≈ tła; zamknięte wyspy tła
    ≥ 30 px też przezroczyste. Ciemniejszy od tła obrys zostaje (jak u Heretyka).
 2. Kolory (sedno): źródło jest niemal jednobarwne (fiolet-magenta), ciemne i bez świateł. Każdy piksel:
      a) jasność → krzywa tonalna (kwantyle jasności całego arkusza → kwantyle ofiar, nieco ciemniej: demony mają
         zostać ciemniejszymi istotami; mediana 0,12 → 0,13, światła 99 % 0,29 → 0,50);
      b) materiał: „czerwień” z odcienia źródła (magenta/bordo, R > B i R ≫ G) → grupa `red` palety ofiar
         (scab-deep … szkarłat szat Lichwiarza/Kowala … scab – czysta czerwień krwi, nie magenta), reszta → grupy
         `neutral` (chłodne szarości ubrań, cienie) + `skin` (skóra / kość w światłach) – skóra demona = ciało ofiar;
      c) kwantyzacja do WSPÓLNEJ palety ofiar art/v3/victim_palette.json (28 barw z victim_*.png), najbliższa w Lab
         w obrębie grupy materiału; bez `alarm`, bez zieleni.
      d) brzeg jak u ofiar: skrajne piksele ciemniejsze od `void-2` → `void-2` z palety (#23222a).
 3. Skala: ta sama skala piksela co ofiary (piksel logiczny ofiar ≈ 2,3 px płótna, tu ≈ 2,7 px źródła) → wspólny
    współczynnik SCALE = 0.85 dla wszystkich (względne rozmiary ze źródła zachowane: impy małe, Lucyfer największy).
    Zmniejszenie premultiplied LANCZOS = to samo zmiękczenie co ofiary v4 (`filter: linear`, `display_scale: 0.4`).
 4. Płótno: min. 144×216 (jak ofiary), szersze/wyższe gdy trzeba; stopy na wierszu H−5 (u ofiar 211 z 216), środek
    w poziomie = środek masy postaci.
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "art/v3"))
from cut_victims_19_12 import _lab  # noqa: E402  (ta sama konwersja Lab co ofiary)

SRC = ROOT / "art/v3/src/demony_rangi_20_12/demony_rangi_src.png"
OUT = ROOT / "assets/sprites/v3/cellar/fiends"
PALETTE = ROOT / "art/v3/victim_palette.json"
BG = np.array([10.0, 9.0, 11.0])
SCALE = 0.85
MIN_CANVAS = (144, 216)
FOOT_PAD = 5          # wiersze pod stopami (ofiary: stopy y=211 na płótnie 216)

# pasy grup: (y0, y_stopy) – y_stopy = ostatni wiersz nad linią podłoża (299 / 617 / 965)
ROWS = {1: (70, 298), 2: (375, 616), 3: (690, 964)}
# id: (pas, x0, x1) – granice w pustych kolumnach między postaciami
FIGS = {
    "fiend_imp_1": (1, 57, 206), "fiend_imp_2": (1, 206, 380), "fiend_imp_3": (1, 380, 563),
    "fiend_imp_4": (1, 563, 787),
    "fiend_demon_1": (1, 787, 1051), "fiend_demon_2": (1, 1051, 1248), "fiend_demon_3": (1, 1248, 1536),
    "fiend_devil_1": (2, 0, 243), "fiend_devil_2": (2, 243, 486), "fiend_devil_3": (2, 486, 789),
    "fiend_archdevil_1": (2, 789, 1067), "fiend_archdevil_2": (2, 1067, 1283), "fiend_archdevil_3": (2, 1283, 1536),
    "fiend_prince_1": (3, 0, 285), "fiend_prince_2": (3, 285, 521), "fiend_prince_3": (3, 521, 823),
    "fiend_lucifer": (3, 823, 1536),
}


def lum(c: np.ndarray) -> np.ndarray:
    return (c[..., 0] * 0.2126 + c[..., 1] * 0.7152 + c[..., 2] * 0.0722) / 255.0


# ---------------------------------------------------------------- 1. maska
def mask(c: np.ndarray) -> np.ndarray:
    d = np.abs(c - BG).sum(-1)
    bg = d <= 12
    lab, _ = ndimage.label(bg)
    edge = set(np.unique(np.concatenate([lab[0], lab[:, 0], lab[:, -1]]))) - {0}
    out = ~np.isin(lab, list(edge))
    il, n = ndimage.label(bg & out)  # zamknięte wyspy tła (prześwity między ręką a ciałem, między nogami)
    if n:
        sizes = ndimage.sum(np.ones_like(il), il, range(1, n + 1))
        for k, s in enumerate(sizes):
            if s >= 30:
                out &= il != k + 1
    lab, n = ndimage.label(out)
    if n > 1:
        sizes = ndimage.sum(out, lab, range(1, n + 1))
        out = np.isin(lab, [k + 1 for k, s in enumerate(sizes) if s >= 40])
    return out


# ---------------------------------------------------------------- 2. kolory
def load_palette() -> dict[str, np.ndarray]:
    cols = json.loads(PALETTE.read_text())["colors"]
    g = {"red": [], "body": []}
    for c in cols:
        g["red" if c["group"] == "red" else "body"].append(c["rgb"])
    return {k: np.array(v, np.float32) for k, v in g.items()}


def _ramp(points: list[tuple[float, tuple[int, int, int]]], x: np.ndarray) -> np.ndarray:
    xs = np.array([p[0] for p in points])
    cs = np.array([p[1] for p in points], np.float32)
    return np.stack([np.interp(x, xs, cs[:, i]) for i in range(3)], -1)


# rampy docelowe (barwy z palety ofiar) indeksowane jasnością docelową; potem najbliższa barwa palety w Lab
BODY_RAMP = [(0.05, (13, 13, 18)), (0.075, (19, 18, 27)), (0.10, (27, 24, 37)), (0.13, (36, 31, 49)),
             (0.16, (46, 26, 43)), (0.19, (65, 47, 62)), (0.24, (94, 68, 79)), (0.29, (104, 90, 96)),
             (0.34, (121, 102, 106)), (0.40, (138, 106, 108)), (0.46, (142, 118, 115)),
             (0.52, (152, 126, 123)), (0.59, (176, 141, 140)), (0.75, (221, 185, 184))]
RED_RAMP = [(0.05, (41, 20, 23)), (0.10, (58, 20, 22)), (0.13, (79, 17, 35)), (0.17, (110, 23, 25)),
            (0.30, (110, 23, 25))]
Q = [1, 5, 25, 50, 75, 95, 99, 100]
TONE_DST = np.array([0.05, 0.065, 0.10, 0.13, 0.185, 0.29, 0.38, 0.47])


def redness(c: np.ndarray) -> np.ndarray:
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    return np.clip((r - b - 6.0) / 18.0, 0, 1) * np.clip((r - g - 22.0) / 22.0, 0, 1)


def _nearest(target: np.ndarray, pal: np.ndarray) -> np.ndarray:
    d = ((_lab(target)[:, None, :] - _lab(pal)[None]) ** 2).sum(-1)
    return pal[d.argmin(1)]


def recolor(c: np.ndarray, fg: np.ndarray, tone_src: np.ndarray, pal: dict) -> np.ndarray:
    c = ndimage.median_filter(c, size=(3, 3, 1))
    Lt = np.interp(lum(c), tone_src, TONE_DST)
    red = (ndimage.gaussian_filter(redness(c) * fg, 1.5) > 0.5) & fg  # wygładzone – bez czerwonych plamek
    out = np.zeros_like(c)
    body = fg & ~red
    out[body] = _nearest(_ramp(BODY_RAMP, Lt[body]), pal["body"])
    out[red] = _nearest(_ramp(RED_RAMP, Lt[red]), pal["red"])
    # brzeg jak u ofiar: skrajne piksele ciemniejsze od void-2 → void-2 (cienkie rogi/pazury zostają)
    edge = fg & ~ndimage.binary_erosion(fg, iterations=2, border_value=0)
    thick = ndimage.binary_dilation(ndimage.binary_erosion(fg, iterations=4), iterations=6) & fg
    v2 = np.array([35, 34, 42], np.float32)
    m = edge & thick & (out.mean(-1) < v2.mean())
    out[m] = v2
    return out


# ---------------------------------------------------------------- 3–4. skala i płótno
def place(rgb: np.ndarray, fg: np.ndarray, scale: float = SCALE) -> Image.Image:
    h, w = fg.shape
    pm = np.zeros((h, w, 4), np.float32)
    pm[..., :3] = rgb * fg[..., None]
    pm[..., 3] = fg * 255.0
    tw, th = round(w * scale), round(h * scale)
    if scale == 1.0:
        arr = pm
    else:
        arr = np.stack([np.asarray(Image.fromarray(pm[..., i]).resize((tw, th), Image.LANCZOS)) for i in range(4)], -1)
    a = np.clip(arr[..., 3], 0, 255)
    rgbo = np.where(a[..., None] > 0.5, arr[..., :3] * 255.0 / np.maximum(a[..., None], 1e-3), 0)
    small = np.dstack([np.clip(rgbo, 0, 255), a]).astype(np.uint8)
    small[small[..., 3] < 8] = 0
    im = Image.fromarray(small, "RGBA")
    im = im.crop(im.getchannel("A").getbbox())
    al = np.asarray(im)[..., 3].astype(np.float32)
    cx = (al.sum(0) * np.arange(al.shape[1])).sum() / al.sum()
    half = max(cx, im.width - cx)
    cw = max(MIN_CANVAS[0], int(np.ceil(half + 4)) * 2)
    ch = max(MIN_CANVAS[1], im.height + FOOT_PAD + 6)
    out = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    out.alpha_composite(im, (round(cw / 2 - cx), ch - FOOT_PAD - im.height))
    return out


def cut(src: np.ndarray, fid: str) -> tuple[np.ndarray, np.ndarray]:
    row, x0, x1 = FIGS[fid]
    y0, yf = ROWS[row]
    c = src[y0:yf + 1, x0:x1]
    fg = mask(c)
    ys, xs = np.nonzero(fg)
    sl = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1))
    return c[sl], fg[sl]


def matte() -> set[str]:
    """Pliki podmienione na wygląd matowy (art/v3/three/creatures_mat/) – nie nadpisujemy."""
    man = json.loads((ROOT / "data/assets.json").read_text(encoding="utf-8"))["assets"]
    return {Path(e["file"]).stem for e in man if "creatures_mat" in e.get("source", "")}


def build_raw() -> None:
    """Czyste wycięcie: piksele autora 1:1."""
    src = np.asarray(Image.open(SRC).convert("RGB")).astype(np.float32)
    OUT.mkdir(parents=True, exist_ok=True)
    for fid in FIGS:
        im = place(*cut(src, fid), scale=1.0)
        if fid in matte():
            continue
        im.save(OUT / f"{fid}.png", optimize=True)
        print(f"{fid}: płótno {im.size}, obrys {im.getchannel('A').getbbox()}")


def build_all(prev: Path | None) -> None:
    src = np.asarray(Image.open(SRC).convert("RGB")).astype(np.float32)
    pal = load_palette()
    cuts = {fid: cut(src, fid) for fid in FIGS}
    tone_src = np.percentile(np.concatenate([lum(c)[fg] for c, fg in cuts.values()]), Q)
    tone_src = np.maximum.accumulate(tone_src + np.arange(len(Q)) * 1e-6)
    print("tone src", np.round(tone_src, 3), "→", TONE_DST)
    OUT.mkdir(parents=True, exist_ok=True)
    for fid, (c, fg) in cuts.items():
        after = place(recolor(c, fg, tone_src, pal), fg)
        if fid in matte():
            continue
        after.save(OUT / f"{fid}.png")
        if prev:
            prev.mkdir(parents=True, exist_ok=True)
            place(c, fg).save(prev / f"{fid}_before.png")
        print(f"{fid}: src {fg.shape[1]}×{fg.shape[0]} → canvas {after.size}, bbox {after.getchannel('A').getbbox()}")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", type=Path)
    ap.add_argument("--recolor", action="store_true", help="dawna droga: paleta ofiar i skala 0,85")
    args = ap.parse_args()
    if args.recolor:
        build_all(args.preview)
    else:
        build_raw()
