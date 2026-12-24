#!/usr/bin/env python3
"""Klatki z render.mjs → pliki gry (assets/sprites/v3/controller/).

python3 pack.py <katalog z podkatalogami: pl, en, sign, siren, tape>
burst: klatki przycięte do rysunku i ułożone półkami: controller_fly.webp (wspólne, do uderzenia), controller_hit_<język>.webp
       (od uderzenia; stempel ma napis). RGBA z kolorem przemnożonym przez alfę. Położenia: controller_burst.json –
       klatka = [x, y, w, h w arkuszu, dx, dy, skala na ekranie] w układzie ekranu 1920×1080.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

HIT, REST, TAPE, TOTAL = 34, 47, 75, 77  # indeksy burst.js: uderzenie, druk leży, koniec taśmy, wszystkie
OUT = Path(__file__).resolve().parents[4] / "assets/sprites/v3/controller"
MIN_A = 16                               # słabszy cień na brzegu nie poszerza kadru


def premul(im):
    a = np.asarray(im.convert("RGBA")).astype(np.float32)
    a[..., :3] *= a[..., 3:] / 255
    return Image.fromarray(a.round().astype(np.uint8), "RGBA")


def drop_ink(im):
    """Druk leży nieruchomo przez pół sekundy – krople tuszu w powietrzu (czerwone, z dala od druku) nie mogą zawisnąć."""
    a = np.asarray(im.convert("RGBA")).copy()
    lab, n = nd.label(a[..., 3] > 70)
    if n > 1:
        size = np.bincount(lab.ravel(), minlength=n + 1)
        red = nd.mean(a[..., 0] > 2.0 * a[..., 1] + 20, lab, range(n + 1))
        bad = (size < size[1:].max() * 0.05) & (np.asarray(red) > 0.5)
        bad[0] = False
        a[nd.binary_dilation(bad[lab], iterations=6) & ((lab == 0) | bad[lab]) & (a[..., :3].max(-1) > 24)] = 0
    return Image.fromarray(a, "RGBA")


def pack(files, name, width):
    ims = []
    for f in files:
        im = Image.open(f)
        if int(f.stem[2:]) in (*range(REST, TAPE), TOTAL - 1):
            im = drop_ink(im)
        im = premul(im)
        if im.width == 1440:             # taśma po uderzeniu: render z zapasem, w grze kadr 960×540
            im = im.resize((960, 540), Image.LANCZOS)
        ys, xs = np.where(np.asarray(im)[..., 3] > MIN_A)
        box = (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)
        ims.append((im.crop(box), box, 1920 / im.width))
    x = y = row = 0
    pos = {}
    for i in sorted(range(len(ims)), key=lambda i: -ims[i][0].height):
        w, h = ims[i][0].size
        if x + w > width:
            x, y, row = 0, y + row + 2, 0
        pos[i] = (x, y)
        x, row = x + w + 2, max(row, h)
    sheet = Image.new("RGBA", (width, (y + row + 3) // 4 * 4))  # bloki BC7: 4 px
    for i, (im, _b, _s) in enumerate(ims):
        sheet.paste(im, pos[i])
    f = OUT / f"{name}.webp"
    sheet.save(f.with_suffix(".tmp"), "WEBP", quality=90, method=4, exact=True)
    f.with_suffix(".tmp").replace(f)     # podmiana od razu – Godot nie zaimportuje pliku w połowie zapisu
    print(f.name, sheet.size, f"{f.stat().st_size / 1024:.0f} KB, karta {sheet.width * sheet.height * 4 / 1e6:.0f} MB")
    return [[*pos[i], *im.size, round(b[0] * s, 2), round(b[1] * s, 2), round(s, 4)] for i, (im, b, s) in enumerate(ims)]


def main():
    src = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    fr = lambda d, a, b: [src / d / f"f_{i:03d}.png" for i in range(a, b)]
    data = {"fly": pack(fr("pl", 0, HIT), "controller_fly", 4096)}
    for lang in ("pl", "en"):
        data[f"hit_{lang}"] = pack(fr(lang, HIT, TOTAL), f"controller_hit_{lang}", 4096)
    rows = ",\n".join(f'  "{k}": [\n' + ",\n".join(f"    {json.dumps(r)}" for r in v) + "\n  ]" for k, v in data.items())
    (OUT / "controller_burst.json").write_text("{\n" + rows + "\n}\n")
    n = 24
    sh = Image.new("RGBA", (6 * 300, 4 * 300))
    for i in range(n):
        sh.paste(premul(Image.open(src / "siren" / f"f_{i:03d}.png")), (i % 6 * 300, i // 6 * 300))
    sh.save(OUT / "controller_siren.webp", quality=88, method=6, exact=True)
    for k in ("sign", "tape"):
        premul(Image.open(src / k / "f_000.png")).save(OUT / f"controller_{k}.webp", quality=92, method=6, exact=True)


if __name__ == "__main__":
    main()
