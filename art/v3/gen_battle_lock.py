#!/usr/bin/env python3
"""python3 art/v3/gen_battle_lock.py [katalog podglądu] – kłódka zablokowanego kamienia zaklęć (30.12.2026, autor: „mniejsza
i w innej kolorystyce”). Ten sam wzorzec co `level_glyph_locked` (src/padlock_wzorzec.png), przemalowany z różu na żelazo:
tony z rampy wg jasności rysunku, czerwone wstawki – ciemna wnęka, zimny odblask od lewej-góry. Bez argumentu zapisuje
wybrany wariant `a` do assets/sprites/v3/roj/battle_a_lock.png (108 px, w grze 54); z katalogiem – oba warianty.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[2]
SRC, OUT = ROOT / "art/v3/src/padlock_wzorzec.png", ROOT / "assets/sprites/v3/roj/battle_a_lock.png"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
SIZE, PAD = 108, 3
mid = lambda a, b, t=.5: C[a] * (1 - t) + C[b] * t
RAMP = {  # cień → światło; wstawki; odblask
    "a": ([C["void-deep"], C["void-2"], C["ash-light"], mid("ash-light", "steel-dark", .7), mid("steel-dark", "steel", .35)],
          [C["void-deep"], C["void"], C["void-2"]], mid("steel", "volt", .25)),
    "b": ([C["void-deep"], C["void"], mid("panel", "volt-dark", .3), mid("ash-light", "volt-dark", .25), mid("ash-light", "steel-dark", .6), mid("steel-dark", "steel", .3)],
          [C["void-deep"], C["void"], mid("void-2", "volt-dark", .4)], mid("steel", "volt", .5)),
}


def tone(ramp, t):
    r = np.array(ramp)
    x = np.clip(t, 0, .9999) * (len(r) - 1)
    i = x.astype(int)
    f = np.clip((x - i - .3) / .4, 0, 1)[..., None]
    return r[i] * (1 - f) + r[i + 1] * f


def opened(q):
    """Szersza względem wysokości przerwa w kabłąku: 0 – kłódka zamknięta."""
    y, x = np.where(q)
    row = q[y.min() + int(.33 * np.ptp(y)), x.min():x.max() + 1]
    return -row[len(row) // 2:].sum()


def source():
    """Wycięty rysunek: barwy, maska, czerwone wstawki, jasność 0…1."""
    im = np.asarray(Image.open(SRC).convert("RGB")).astype(float)
    key = im[2, 2]
    on = np.sqrt(((im - key) ** 2).sum(2)) > 150
    lab, n = nd.label(on)
    on = min((lab == i + 1 for i in np.argsort(nd.sum(on, lab, range(1, n + 1)))[-2:]), key=opened)  # na arkuszu: otwarta i zamknięta
    y, x = np.where(on)
    box = np.s_[y.min():y.max() + 1, x.min():x.max() + 1]
    im, on = im[box], on[box]
    red = (im[..., 0] > 60) & (im[..., 0] > 1.9 * im[..., 1]) & on
    lum = im @ np.array([.3, .59, .11]) / 255
    return on, nd.binary_dilation(nd.binary_opening(red, iterations=2), iterations=6), lum


def paint(name, src):
    on, red, lum = src
    iron, inset, glint = RAMP[name]
    lum = nd.gaussian_filter(lum, 5)                                       # drobne rysy znikają – w grze 54 px
    t = np.clip((lum - .08) / .8, 0, 1)
    h, w = on.shape
    yy, xx = np.mgrid[0:h, 0:w]
    t = t * (.94 - .30 * (yy / h * .7 + xx / w * .3))                      # światło z lewej-góry
    rgb = tone(iron, t)
    soft = nd.gaussian_filter(red.astype(float), 2)[..., None]
    rgb = rgb * (1 - soft) + tone(inset, np.clip(lum * 2.4, 0, 1)) * soft
    body = nd.gaussian_filter((lum > .45).astype(float), .006 * w)          # odblask: jasna krawędź od światła
    n = int(.034 * w)
    lip = np.clip(body - np.roll(body, (n, n), (0, 1)), 0, 1) * on
    rgb = rgb * (1 - .8 * lip[..., None]) + glint * .8 * lip[..., None]
    k = max(h, w) / (SIZE - 2 * PAD)
    pre = np.dstack([rgb, np.full(on.shape, 255.0)]) * on[..., None]
    im = Image.merge("RGBA", [Image.fromarray(pre[..., i].astype(np.float32)).resize((round(w / k), round(h / k)), Image.BOX)
                              .point(lambda v: v).convert("L") for i in range(4)])
    a = np.asarray(im).astype(float)
    a[..., :3] /= np.maximum(a[..., 3:] / 255, 1e-3)
    im = Image.fromarray(a.clip(0, 255).round().astype(np.uint8), "RGBA")
    cv = Image.new("RGBA", (SIZE, SIZE))
    cv.paste(im, ((SIZE - im.width) // 2, (SIZE - im.height) // 2))
    return cv


if __name__ == "__main__":
    art = source()
    if len(sys.argv) > 1:
        for v in RAMP:
            paint(v, art).save(Path(sys.argv[1]) / f"lock_{v}.png")
    else:
        paint("a", art).save(OUT, optimize=True)
