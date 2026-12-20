#!/usr/bin/env python3
"""PRÓBA (20.12.2026): arkusz demonów v2 od autora (2 palety × 21 postaci) → proces udanych 4 demonów.

Użycie:  python3 art/v3/cut_fiends_v2_proba.py OUT_DIR
Nic nie zapisuje do assets/ ani data/ – tylko do OUT_DIR (scratchpad).

Źródło: art/v3/src/demony_v2_20_12/demony_v2_src.png (1536×1024). Górna połowa = PALETA 1 („bliższa ofiarom”),
dolna = PALETA 2 („nasycona czerwień”), układ identyczny (pasy przesunięte w pionie).

Pomiar: siatki pikseli nie da się wykryć (pik widma gradientu 2–3× mediany, okres 2,0–4,4 skacze między grupami;
4 duże demony: pik 7–11×, okres 5,86) – piksel logiczny ≈ 2,5–3 px, rozmyty. Więc zamiast siatki: stały podział
na komórki F×F px źródła (F=2; F=3 gubił twarze), kolor komórki = mediana pikseli postaci w komórce, maska = pokrycie > ½.
Dalej dokładnie proces cut_fiends_20_12.py: recolor (krzywa L* do świateł ofiar, obrót barwy, czerwienie na
mediany czerwieni ofiar), kwantyzacja do art/v3/victim_palette.json, brzeg `void-2` (cv.outline), NEAREST ×12 →
LANCZOS premultiplied, stopy H−5.
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))
import cut_fiends_20_12 as cf  # noqa: E402
import cut_victims_19_12 as cv  # noqa: E402

SRC = cf.ROOT / "art/v3/src/demony_v2_20_12/demony_v2_src.png"
BG = np.array([8.5, 8.0, 10.0], np.float32)
F = 2            # px źródła na komórkę (piksel logiczny ≈ 2,5–3, bez wykrywalnej siatki; F=3 gubił twarze)
SCALE = 1.3      # px płótna na px źródła – „Demon” ≈ ofiara (138 px źródła → ~180 px sprite'a)

# pasy: (góra wycinka, ostatni wiersz nad linią podłoża) dla [paleta][rząd]
BANDS = {(1, 1): (98, 284), (1, 2): (328, 505), (2, 1): (606, 793), (2, 2): (836, 1002)}
# id: (rząd, x0, x1) – ten sam układ w obu paletach
FIGS = {
    "sin_1": (1, 20, 140), "sin_2": (1, 145, 225), "sin_3": (1, 232, 322),
    "demon_1": (1, 333, 425), "demon_2": (1, 428, 512), "demon_3": (1, 515, 625),
    "devil_1": (1, 636, 790), "devil_2": (1, 795, 966),
    "archdevil": (1, 978, 1170),
    "nightmare_1": (1, 1180, 1293), "nightmare_2": (1, 1293, 1377), "nightmare_3": (1, 1377, 1530),
    "beast_1": (2, 10, 219), "beast_2": (2, 219, 350),
    "lord_1": (2, 358, 528), "lord_2": (2, 530, 670),
    "fallen": (2, 680, 970),
    "prince_1": (2, 980, 1112), "prince_2": (2, 1112, 1222),
    "lucifer": (2, 1230, 1532),
}


def src_mask(c: np.ndarray) -> np.ndarray:
    lum = c.mean(-1)
    sat = c.max(-1) - c.min(-1)
    # tło ≈ (8,8,10) ± 2 – wąsko, bo ciemne szaty postaci mają jasność tła (szersze progi zjadały płaszcze);
    # cień pod stopami (jasność 2–7) tylko w 6 dolnych wierszach
    bg = (np.abs(c - BG).max(-1) <= 3.5)
    rows = np.arange(c.shape[0])[:, None] >= c.shape[0] - 6
    bg |= rows & (lum < 8.0) & (sat < 6)
    fg = ~cv._flood(bg)
    il, n = ndimage.label(bg & fg)          # zamknięte prześwity (między nogami, w skrzydłach)
    for k, s in enumerate(ndimage.sum(np.ones_like(il), il, range(1, n + 1))):
        if s >= 25:
            fg &= il != k + 1
    lab, n = ndimage.label(fg)
    if n > 1:                               # odcina skrawki sąsiadów i linie podziału
        sizes = ndimage.sum(fg, lab, range(1, n + 1))
        fg = np.isin(lab, [k + 1 for k, s in enumerate(sizes) if s >= 0.03 * sizes.max()])
        lab, n = ndimage.label(fg)
        sl = ndimage.find_objects(lab)
        fg = np.isin(lab, [k + 1 for k in range(n) if (sl[k][1].stop - sl[k][1].start) > 3
                           or (sl[k][0].stop - sl[k][0].start) < 0.8 * fg.shape[0]])
    return fg


def cells(c: np.ndarray, fg: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Stały podział F×F (od stóp w górę i od środka) → obraz logiczny: mediana pikseli postaci, maska pokrycia."""
    h, w = fg.shape
    H, W = -(-h // F), -(-w // F)
    pc = np.zeros((H * F, W * F, 3), np.float32)
    pm = np.zeros((H * F, W * F), bool)
    oy, ox = H * F - h, (W * F - w) // 2
    pc[oy:oy + h, ox:ox + w] = c
    pm[oy:oy + h, ox:ox + w] = fg
    pc = pc.reshape(H, F, W, F, 3).transpose(0, 2, 1, 3, 4).reshape(H, W, F * F, 3)
    pm = pm.reshape(H, F, W, F).transpose(0, 2, 1, 3).reshape(H, W, F * F)
    cov = pm.mean(-1)
    out = np.zeros((H, W, 3), np.float32)
    for j in range(H):
        for i in range(W):
            m = pm[j, i]
            if m.any():
                out[j, i] = np.median(pc[j, i][m], axis=0)
    return out, cv.clean(cov > 0.5)


def cut(src: np.ndarray, pal_no: int, fid: str) -> tuple[np.ndarray, np.ndarray]:
    row, x0, x1 = FIGS[fid]
    y0, yf = BANDS[(pal_no, row)]
    c = src[y0:yf + 1, x0:x1]
    fg = src_mask(c)
    ys, xs = np.nonzero(fg)
    sl = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1))
    return c[sl], fg[sl]


RED_S = 0.42     # źródło to jedna rodzina barw (magenta→karmin, s 0,2–0,5) – „czerwień” = wyraźnie nasycone plamy


def red_mask(c: np.ndarray, fg: np.ndarray) -> np.ndarray:
    """Czerwień materiału na siatce logicznej: nasycone + większość sąsiadów 3×3 też, plamy ≥ 4 komórek
    (bez czerwonych kropek na skórze – źródło nie oddziela skóry od szat barwą, tylko nasyceniem)."""
    h, s, v = cf._hsv(c)
    r = (h > -75) & (h < 25) & (s > RED_S) & (v > 0.10) & fg
    r = (ndimage.uniform_filter(r.astype(np.float32), 3) * 9 >= 4.5) & fg
    lab, n = ndimage.label(r)
    if n:
        sizes = ndimage.sum(r, lab, range(1, n + 1))
        r = np.isin(lab, [k + 1 for k, sz in enumerate(sizes) if sz >= 4])
    return r


def recolor(c: np.ndarray, fg: np.ndarray, st: dict, pal: tuple[np.ndarray, np.ndarray]) -> np.ndarray:
    """cf.recolor z własną maską czerwieni (reszta bez zmian: krzywa L*, obrót barwy, mediany czerwieni ofiar,
    kwantyzacja do palety ofiar)."""
    orig = cf.is_red
    red = red_mask(c, fg)
    try:
        cf.is_red = lambda x, _r=red, _c=c: (_r if x is _c else orig(x))
        return cf.recolor(c, fg, st, pal)
    finally:
        cf.is_red = orig


def before(c: np.ndarray, fg: np.ndarray) -> Image.Image:
    """Źródło bez zmian kolorów, ta sama skala i płótno (do przed/po)."""
    return cf.place(c, fg, (1.0, 1.0), SCALE)


def run(out: Path, only: list[str] | None = None) -> None:
    out.mkdir(parents=True, exist_ok=True)
    src = np.asarray(Image.open(SRC).convert("RGB")).astype(np.float32)
    pal = cf.load_palette()
    st = cf.victim_stats()
    p2 = {"devil_2", "archdevil", "lord_2", "lucifer"}
    for pal_no in (1, 2):
        for fid in FIGS:
            if (only and fid not in only) or (pal_no == 2 and fid not in p2):
                continue
            c, fg = cut(src, pal_no, fid)
            lc, lfg = cells(c, fg)
            q = recolor(lc, lfg, st, pal)
            q, lfg = cv.outline(q, lfg)
            sp = cf.place(q, lfg, (F, F), SCALE)
            sp.save(out / f"p{pal_no}_{fid}.png")
            before(c, fg).save(out / f"p{pal_no}_{fid}_src.png")
            print(f"P{pal_no} {fid:12s} src {fg.shape[1]}×{fg.shape[0]} px, logical {lfg.shape[1]}×{lfg.shape[0]}"
                  f" → canvas {sp.size}")


if __name__ == "__main__":
    run(Path(sys.argv[1]), sys.argv[2:] or None)
