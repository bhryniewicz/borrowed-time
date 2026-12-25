#!/usr/bin/env python3
"""python3 pack.py <surowe> <podglad.png>  -> assets/sprites/v3/roj/scrap3d_crate_{1,2}{,_s,_none,_none_s}.png

Render 32 px na komórkę -> komórka bierze ton, który zajmuje w niej najwięcej miejsca (głosowanie, bez uśredniania,
więc bez mydła) -> kontur `void` między częściami i dookoła -> PATCH (ręczne wygładzenie).
"""
import importlib.util
import sys
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[4]
OUT = ROOT / "assets/sprites/v3/roj"
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("scrap_pack", HERE.parent / "icon_scrap/pack.py")
base = importlib.util.module_from_spec(spec)          # KEY, none(), img(), outline() – ten sam kadr co icon_scrap
spec.loader.exec_module(base)
base.KEY.update({"1": "alarm", "2": "blood", "3": "scab"})
base.GREY.update({"1": "k", "2": "a", "3": "p"})
INV = {tuple(int(base.TOK[t][i:i + 2], 16) for i in (1, 3, 5)): k for k, t in base.KEY.items()}
S = 32
# ręczne wygładzenie po renderze: odmiana -> pierwszy wiersz, wiersze (głównie zawartość kasety: 2–4 komórki na element)
PATCH = {
    "1": (0, """
......VV..............
...VVVbOVVV.VVVVVVVVV.
..VbbOOOOOoVBBBbVBbffV
.VVbOOOOOOoVfkaaVVVVVV
VkVOOOVVOOOVVkaVVBbffV
VVbOOVVVVOOoVkaVVVVVVV
VVOOOVVVVOooVaaVVBbffV
VkVOOOVVOOoVVkaVVVVVVV
VbVOOOOOOooVVaaVVBbffV
VbVoOVooVooVVkaVVVVVbV
VbbVVVVVVVVVVaaVVVVbbV
VbbbbbbbbbbbbbbbbbbbbV"""),
    "2": (5, """
....VVVbVV222222fffffV
...VbOOOVOV22222222faV
...VOOOOOOVVVV22222faV
..VOOOVVOOOVBBV22VVfaV
..VVOVVVVOVBBbaVVBfVaV
.VbVOOVVOOoVkaVVVVVfV.
VbbVVOOOOoVVkaVVBfVbV.
VkkkkbbbVVVVaaVVVVbbV.
.VaaakkkkbbbVVVVVbbaV.
.Vaaa12222kkkbbVbaaV..
.Vaaa1V22V3aakkkappV..
.Vaaa2VVVV3aaaaapppV..
..VVV22VV23aaaaapppV..
.....VV223aaaaaappV..."""),
    "1s": (0, """
...VVV......
..VbOOV.VVV.
.VVOOOVVBBbV
VbOOVOOoVaVV
VVOOOOoVkaVV
VVVOVoVVaaVV
VbbVVVVVVVbV
VkkkkkkkkkkV
VaaaaaaaaaaV
Vaa111111aaV
Vaa222222aaV"""),
    "2s": (0, """
...VVVVV....
...VffffVVV.
..VVOV22fffV
..VOOOV222fV
.VOOVOOVV2fV
VbVOOOVBBVaV
VkkVOVVkVbbV"""),
}


def cells(raw, k):
    t = np.asarray(Image.open(raw / f"{k}_tone.png").convert("RGBA"))
    d = np.asarray(Image.open(raw / f"{k}_id.png").convert("RGBA"))
    h, w = t.shape[0] // S, t.shape[1] // S
    c, p = np.full((h, w), "."), np.zeros((h, w), int)
    for y in range(h):
        for x in range(w):
            a, i = (v[y * S:(y + 1) * S, x * S:(x + 1) * S].reshape(-1, 4) for v in (t, d))
            on = a[:, 3] > 127
            if on.mean() < .5:
                continue
            u, n = np.unique(i[on][:, 0], return_counts=True)
            part = u[n.argmax()]
            u, n = np.unique(a[on & (i[:, 0] == part)][:, :3], axis=0, return_counts=True)
            c[y, x], p[y, x] = INV[tuple(int(v) for v in u[n.argmax()])], round(part / 16)
    p[p == 6] = 5                                     # pieczęć leży na korpusie – bez konturu
    n = np.max([base.shift(p, *s) for s in ((1, 0), (-1, 0), (0, 1), (0, -1))], axis=0)
    c[(p > 0) & (n > p)] = "V"
    c = base.outline(c)
    if k in PATCH:
        y, rows = PATCH[k][0], base.cells(PATCH[k][1])
        c[y:y + len(rows)] = rows
    return c


def main(raw, prev):
    ic = {}
    for v in "12":
        b, s = cells(raw, v), cells(raw, v + "s")
        bn, sn = base.none(b, 2), base.none(s, 1)
        ic[v] = (b, bn, s, sn)
        for suf, im in (("", base.img(b, 5, (144, 112), (17, 6))), ("_none", base.img(bn, 5, (144, 112), (17, 6))),
                        ("_s", base.img(s)), ("_none_s", base.img(sn))):
            im.save(OUT / f"scrap3d_crate_{v}{suf}.png")
        print("\n".join("".join(r) for r in b), "\n\n" + "\n".join("".join(r) for r in s))
    shot = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png").convert("RGBA").crop((1512, 700, 1812, 800))
    clean = shot.copy()
    clean.paste(shot.crop((216, 62, 280, 65)).resize((64, 1), 0).resize((64, 48), 0), (216, 13))
    bg = Image.new("RGBA", (1880, 860), base.TOK["void-2"])
    for i, v in enumerate("12"):
        y = 10 + i * 430
        pan = clean.copy()
        pan.alpha_composite(base.img(ic[v][0], 2), (228, 14))
        bg.paste(pan, (5, y))
        bg.paste(pan.resize((900, 300), 0), (315, y))
        ren = Image.open(raw / f"{v}_tone.png").convert("RGBA").resize((264, 240), Image.LANCZOS)
        bg.alpha_composite(ren, (15, y + 170))        # render three.js przed pikselizacją
        x = 1230
        for suf in ("", "_none"):                     # pliki ×1, panelowe ×4 (komórka 8 px)
            im = Image.open(OUT / f"scrap3d_crate_{v}{suf}.png")
            bg.alpha_composite(im, (x, y))
            bg.alpha_composite(base.img(ic[v][bool(suf)], 14), (x, y + 115))
            x += 320
        x = 330
        for f in (base.OLD / "icon_coin_s.png", base.OLD / "icon_soul_s.png", OUT / f"scrap3d_crate_{v}_s.png", OUT / f"scrap3d_crate_{v}_none_s.png"):
            im = Image.open(f).convert("RGBA")
            bg.alpha_composite(im, (x, y + 320))
            bg.alpha_composite(im.resize((24, 24), 0), (x, y + 345))
            bg.alpha_composite(im.resize((96, 96), 0), (x + 40, y + 315))
            x += 170
    bg.save(prev)


main(Path(sys.argv[1]), sys.argv[2])
