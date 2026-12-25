#!/usr/bin/env python3
"""python3 pack.py <raw> [podglad.png] -> assets/sprites/v3/roj/scrap3d_ingot_{1,2}{,_s,_none,_none_s}.png

Render (24 px na komórkę) -> komórka: głosowanie materiału, średnia normalna -> 3–4 schodki światła z tokenów,
kontur `void`, na końcu poprawki komórek z FIX. Duża 22×20 komórek po 5 px na 144×112, mała 12×12.
"""
import importlib.util
import sys
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
sp = importlib.util.spec_from_file_location("scrap", HERE.parent / "icon_scrap/pack.py")
base = importlib.util.module_from_spec(sp)
sp.loader.exec_module(base)      # ten sam kadr, kontur, „brak" i zapis co w odrzuconych wariantach
base.KEY.update({"1": "alarm", "2": "blood", "3": "scab", "4": "scab-dark"})
base.GREY.update({"1": "k", "2": "a", "3": "p", "4": "V"})
S = 24
IRON, MARK, WAX, CORD, TAPE = 1, 2, 3, 4, 6
L = np.array([-.5, .72, .48]) / np.linalg.norm([-.5, .72, .48])
TONES = {IRON: ((.97, "B"), (.8, "b"), (.62, "f"), (.24, "a"), (-9, "p")),
         WAX: ((.8, "1"), (.2, "2"), (-9, "3")), CORD: ((.6, "O"), (-9, "o")), MARK: ((-9, "b"),), TAPE: ((.6, "2"), (-9, "3"))}
# poprawki ręczne po renderze: {ikona: [(x, y, "znaki"), …]}; "_" = zostaw
FIX = {
    # rogaty łeb: symetria i oczodoły; odcisk w laku: ten sam łeb w 5×3 komórkach
    "1": [(3, 9, "baaaaab"), (3, 10, "bbaaabb"), (3, 11, "abbbbba"), (3, 12, "abVbVba"), (3, 13, "aabbba"), (3, 14, "aaaaa"),
          (10, 14, "2322232"), (10, 15, "2333332"), (10, 16, "2233322")],
    "2": [(3, 10, "baaaaab"), (3, 11, "bbaaabba"), (3, 12, "abbbbbaa"), (3, 13, "abVbVbaa"), (3, 14, "aabbbaa"), (4, 15, "aaaaaa"),
          (7, 16, "aa"), (13, 12, "2322232"), (13, 13, "2333332"), (13, 14, "2233322"), (12, 18, "VVV"), (12, 19, "...")],
}


def cell(raw, n):
    i = np.round(np.asarray(Image.open(raw / f"{n}_id.png").convert("RGBA"))[..., 0] / 20).astype(int)
    v = np.asarray(Image.open(raw / f"{n}_n.png").convert("RGBA"))[..., :3] / 127.5 - 1
    h, w = i.shape[0] // S, i.shape[1] // S
    c = np.full((h, w), ".")
    m = np.zeros((h, w), int)
    for y in range(h):
        for x in range(w):
            q = i[y * S:(y + 1) * S, x * S:(x + 1) * S]
            k = np.bincount(q.ravel(), minlength=7) / S / S
            if 1 - k[0] < .5:
                continue
            k[0] = 0
            k[CORD] *= 1.6
            t = m[y, x] = k.argmax()
            nn = v[y * S:(y + 1) * S, x * S:(x + 1) * S][q == t].mean(0)
            d = nn @ L / np.linalg.norm(nn)
            c[y, x] = next(s for lim, s in TONES[t] if d >= lim)
    if n[0] == "2":                      # wierzch ciemniejszy, krawędź jasna – czerwona taśma ma być najmocniejsza
        top, edge = (m == IRON) & (c == "b"), (m == IRON) & (c == "f")
        c[top], c[edge] = "f", "b"
    wax = m == WAX      # ciemna szczelina między plombą a żelazem
    n4 = base.shift(wax, 1, 0) | base.shift(wax, -1, 0) | base.shift(wax, 0, 1) | base.shift(wax, 0, -1)
    c[n4 & ~wax & (c != ".")] = "V"
    c[[0, -1]] = "."
    c[:, [0, -1]] = "."
    c = base.outline(c)
    for x, y, s in FIX.get(n, ()):
        for j, k in enumerate(s):
            if k != "_":
                c[y, x + j] = k
    return c


def preview(icons, path):
    """Wiersz na odmianę: panel walut ×1 i ×4, duża ×1 (44 px w grze) i ×4, brak, małe."""
    shot = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png").convert("RGBA").crop((1512, 700, 1812, 800))
    clean = shot.copy()
    clean.paste(shot.crop((216, 62, 280, 65)).resize((64, 1), 0).resize((64, 48), 0), (216, 13))
    bg = Image.new("RGBA", (2150, 850), base.TOK["void-2"])
    coin, soul = (Image.open(base.OLD / f"icon_{k}_s.png").convert("RGBA") for k in ("coin", "soul"))
    for r, (b, bn, s, sn) in enumerate(icons.values()):
        y = r * 425 + 10
        pan = clean.copy()
        pan.alpha_composite(base.img(b, 2), (228, 14))
        bg.paste(pan, (10, y))
        bg.paste(pan.resize((1200, 400), 0), (320, y))
        for j, im in enumerate((coin, soul, base.img(s), base.img(sn))):
            bg.alpha_composite(im.resize((24, 24), 0), (10 + j * 74, y + 130))
            bg.alpha_composite(im.resize((72, 72), 0), (10 + j * 74, y + 170))
        for j, c in enumerate((b, bn)):
            bg.alpha_composite(base.img(c, 2), (1535 + j * 300, y))
            bg.alpha_composite(base.img(c, 13), (1535 + j * 300, y + 70))
    bg.save(path)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    icons = {}
    for n in "12":
        b, s = cell(raw, n), cell(raw, n + "s")
        icons[n] = (b, base.none(b, 2), s, base.none(s, 1))
        for c, suf in zip(icons[n], ("", "_none", "_s", "_none_s")):
            im = base.img(c) if c.shape[0] == 12 else base.img(c, base.CELL, base.CANVAS, base.AT)
            im.save(base.OUT / f"scrap3d_ingot_{n}{suf}.png", optimize=True)
        if "-v" in sys.argv:
            print("\n".join("%2d %s" % (j, "".join(r)) for j, r in enumerate(b)), "\n")
            print("\n".join("%2d %s" % (j, "".join(r)) for j, r in enumerate(s)), "\n")
    if len(sys.argv) > 2:
        preview(icons, sys.argv[2])
