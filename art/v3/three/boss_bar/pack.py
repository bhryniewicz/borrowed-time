#!/usr/bin/env python3
"""python3 pack.py <raw> – pasek życia bossa: rendery ×8 -> malarskie tony tokenów (przepis route_nodes_c) -> PNG ×2.

boss_bar_frame – belka z pustymi rynnami; boss_bar_life / boss_bar_lag – krew i jasna smuga (te same wymiary, w grze
przycinane do szerokości życia); Medaliony bossów: medals.py.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[4]
sys.path.insert(0, str(ROOT / "art/v3/three/roj_25_12/route_nodes_c"))
sys.dont_write_bytecode = True
import pack as P  # noqa: E402

OUT = ROOT / "assets/ui/phase"
C, S, mid = P.C, P.S, P.mid
STONE = [C["void-deep"], C["iron-shadow"], C["void-2"], C["panel"], mid("panel", "ash-light", .7), mid("ash-light", "steel-dark", .3)]
ENAMEL = [C["scab-deep"], C["scab-dark"], mid("scab-dark", "scab", .45), mid("scab-dark", "scab", .8)]
IN = (82, 28, 632, 54)  # wnętrze rynny (px gry) = PhaseBossBar.IN
LIFE = (IN[2] - IN[0], IN[3] - IN[1])
PAD = (4, 8)  # medalion: tyle więcej z boków oraz z góry i z dołu na cień (px gry)


def paint(raw, name):
    d = P.build(raw, name)
    m, on, lit = d["mat"], d["on"], d["lit"]
    big = P.noise(d["h"], d["w"], 40, 5) - .5
    small = P.noise(d["h"], d["w"], 10, 9) - .5
    rgb = np.zeros((d["h"], d["w"], 3))
    ramp = {**P.RAMP, 4: ENAMEL, 24: STONE}
    for k in np.unique(m[on]):
        q = m == k
        a, b = {24: (.55, .3), 4: (.4, .1)}.get(k, (.3, .12))
        rgb[q] = P.tone(ramp[k], (lit * (1.05 if k == 24 else .95) + big * a + small * b)[q])
    e, n, p = np.zeros_like(on), int(.75 * S), d["part"]           # kościany blik na krawędziach od światła
    e[:, n:] |= p[:, n:] != p[:, :-n]
    e[n:] |= p[n:] != p[:-n]
    rim = nd.gaussian_filter((e & np.isin(m, (1, 16))).astype(float), 1.5) * np.clip(.35 + big * 2.4, 0, .85) * (lit > .3)
    rgb = P.blend(rgb, C["flesh-dark"], rim * on)
    if name == "frame":                                            # głęboki cień pod górnym brzegiem rynny
        r = m == 3
        up = nd.distance_transform_edt(np.pad(r, ((1, 0), (0, 0))))[1:] / S
        rgb = P.blend(rgb, C["void-deep"], np.clip(1 - up / 5, 0, 1) * r * .8)
    thin, _, _ = P.lines(d)
    rgb = P.blend(rgb, C["void-deep"], nd.gaussian_filter(thin.astype(float), 1.5) * .92)
    a = on.astype(float)
    ring = nd.binary_dilation(on, structure=P.disk(1.25)) & ~on
    rgb[ring], a[ring] = C["void-deep"], 1
    return rgb, a


def shadow(im, dy=3, blur=2.0, k=.6):
    """Miękki ciemny cień pod bryłą (px pliku ×2)."""
    a = np.asarray(im)[..., 3].astype(float) / 255
    s = nd.gaussian_filter(np.roll(a, dy * 2, 0), blur * 2) * k
    out = np.zeros((*a.shape, 4))
    out[..., :3] = C["void-deep"]
    out[..., 3] = s * 255
    base = Image.fromarray(out.round().astype(np.uint8))
    base.alpha_composite(im)
    return base


def fluid(ramp, seed, glint):
    """Wypełnienie rynny: gęsta krew w szkle – pasma tonów, ciemne smugi wzdłuż, blik u góry."""
    w, h = LIFE[0] * 2, LIFE[1] * 2
    y = (np.arange(h) + .5)[:, None] / h
    n = nd.zoom(np.random.default_rng(seed).random((8, w // 90 + 4)), (h / 7, 90), order=3)[:h, :w] - .5
    n2 = nd.zoom(np.random.default_rng(seed + 1).random((20, w // 26 + 4)), (h / 19, 26), order=3)[:h, :w] - .5
    t = .86 - np.abs(y - .3) ** 1.15 * 1.2 + n * .24 + n2 * .2
    rgb = nd.gaussian_filter(P.tone(ramp, np.clip(t, 0, 1)), (.8, 2, 0))
    band = np.exp(-((y - .17) / .045) ** 2) * np.clip(.45 + n * 1.5, 0, .8)
    rgb = P.blend(rgb, C[glint], band * np.ones((1, w)))
    rgb = P.blend(rgb, ramp[0], np.clip((y - .88) / .08, 0, 1) * np.ones((1, w)) * .7)
    rgb = P.blend(rgb, ramp[0], np.clip((.1 - y) / .1, 0, 1) * np.ones((1, w)) * .8)       # cień brzegu rynny
    return np.dstack([rgb, np.full((h, w), 255.)])


def trough(raw):
    """Krycie rynny ×2: krew ma te same ścięte naroża."""
    m = (P.build(raw, "frame")["mat"] == 3)[IN[1] * S:IN[3] * S, IN[0] * S:IN[2] * S].astype(float)
    return m.reshape(LIFE[1] * 2, S // 2, LIFE[0] * 2, S // 2).mean((1, 3))


def main():
    raw = Path(sys.argv[1])
    out = {"frame": shadow(P.down(*paint(raw, "frame"))),
           "life": fluid([C["scab-dark"], C["scab"], C["blood"], C["blood"], mid("blood", "alarm", .7), C["alarm"]], 3, "bone-shade"),
           "lag": fluid([C["flesh-dark"], C["flesh-dark"], C["flesh"], mid("flesh", "bone-shade"), C["bone-shade"]], 7, "bone")}
    hole = trough(raw)
    for k in ("life", "lag"):
        out[k][..., 3] *= hole
        out[k] = Image.fromarray(out[k].clip(0, 255).round().astype(np.uint8))
    for k, im in out.items():
        im.save(OUT / f"boss_bar_{k}.png", optimize=True)
        print(k, im.size)


if __name__ == "__main__":
    main()
