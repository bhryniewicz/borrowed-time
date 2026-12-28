#!/usr/bin/env python3
"""Znaki w polach na pieczątkę na drukach (29.12.2026, ROBOCZE): bryły z signs.js przerysowane tuszem jak nadruk.

    THREE_DIR=<…>/node_modules/three node ../char_glyphs/render.mjs /tmp/raw paper_signs
    python3 pack.py /tmp/raw [katalog]      # domyślnie assets/ui/form/form_sign_<znak>.png, 400×280 (znak 200×140, ×2)

Plik to sam odcisk: biel z kryciem (alfa). Kolor tuszu nadaje gra (`Pal`, PaperSignField), więc jeden plik służy czarnemu
i czerwonemu polu. Części: 1 papier (tylko kontur), 2 papier z kreskowanym cieniem, 3 i 4 pełny tusz, 5 papier w tuszu.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[4]
W, H, S, OUT_K = 200, 140, 8, 2
LINE = 1.15  # połowa kreski konturu (px znaku)
KINDS = {"all_or_nothing_a": 11, "all_or_nothing_b": 12, "take": 13, "pay": 14}
LIGHT = np.array([-0.45, 0.62, 0.64])


def noise(rng, cell):
    g = rng.random((int(H * S / cell) + 3, int(W * S / cell) + 3)).astype("float32")
    im = Image.fromarray(g).resize((int(g.shape[1] * cell), int(g.shape[0] * cell)), Image.BICUBIC)
    return np.asarray(im)[:H * S, :W * S]


def sign(raw, kind, seed):
    rng = np.random.default_rng(seed)
    idp = np.asarray(Image.open(raw / f"{kind}_id_000.png").convert("RGBA")).astype(int)
    nrm = np.asarray(Image.open(raw / f"{kind}_nrm_000.png").convert("RGB"), float) / 127.5 - 1
    idp[[0, -1]] = idp[:, [0, -1]] = 0  # brzeg płótna pusty – `roll` zawija
    on = idp[..., 3] > 127
    part, depth = np.where(on, idp[..., 0], 0), np.where(on, idp[..., 1], 0)
    edge = np.zeros_like(on)
    for ax in (0, 1):
        for d in (1, -1):
            p2, z2 = np.roll(part, d, ax), np.roll(depth, d, ax)
            edge |= (part != p2) | (on & np.roll(on, d, ax) & (abs(depth - z2) > 3))
    solid = np.isin(part, (3, 4))
    # kontur: grubość faluje jak przy docisku
    dist = nd.distance_transform_edt(~edge) / S
    line = dist < LINE * (0.72 + 0.62 * noise(rng, 90))
    # światło między pełnym tuszem a pełnym tuszem (nakładające się czarne części)
    gap = nd.binary_dilation(edge & solid & nd.binary_erosion(on, iterations=int(1.6 * S)), iterations=int(0.55 * S))
    # cień: równe kreski pod kątem, tylko po ciemnej stronie bryły
    lum = (nrm * LIGHT).sum(-1)
    yy, xx = np.mgrid[0:H * S, 0:W * S] / S
    wave = (xx * 0.62 + yy + 0.7 * noise(rng, 70)) % 4.2 / 4.2
    want = np.clip((0.60 - lum) * 0.95, 0, 0.62)
    hatch = (part == 2) & (wave < want) & (want > 0.12)
    ink = ((line & ~(part == 5)) | solid | hatch)
    ink[gap & solid] = False
    # strzępki brzegu i tusz, który nie wszędzie chwycił papier
    soft = nd.gaussian_filter(ink.astype(float), 0.32 * S)
    soft += (noise(rng, 7) - 0.5) * 0.5 + (noise(rng, 26) - 0.5) * 0.22
    cov = np.clip((soft - 0.46) * 7, 0, 1)
    wear = 0.86 + 0.14 * np.clip((noise(rng, 60) - 0.2) * 3, 0, 1)
    specks = np.clip((noise(rng, 5) * 0.62 + noise(rng, 38) * 0.38 - 0.80) * 16, 0, 1)
    cov *= wear * (1 - 0.85 * specks)
    a = Image.fromarray((cov * 255).astype("uint8")).resize((W * OUT_K, H * OUT_K), Image.BOX)
    out = Image.new("RGBA", a.size, (255, 255, 255, 0))
    out.putalpha(a)
    return out


if __name__ == "__main__":
    src = Path(sys.argv[1])
    dst = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / "assets/ui/form"
    dst.mkdir(parents=True, exist_ok=True)
    for name, s in KINDS.items():
        im = sign(src, name, s)
        im.save(dst / f"form_sign_{name}.png", optimize=True)
        print(name, im.getbbox())
