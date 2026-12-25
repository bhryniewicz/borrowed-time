#!/usr/bin/env python3
"""python3 pack.py <surowe rendery> <katalog podglądu> → assets/sprites/v3/roj/banner_board*.png (piksel sztuki = 2 px)"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
W, H, S = 450, 180, 4
FX, FY = 78, 7                     # pierwsza klapka na płótnie sceny (piksele sztuki); klapka 44×36, skok 50


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


IRON = [C["void-deep"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .55), C["ash-light"]]
STEEL = [C["void"], C["void-2"], C["wall-seam"], C["panel"], C["ash-light"], mix("ash-light", "flesh-dark", .5), C["flesh-dark"]]
BRASS = [C["void"], mix("void", "gold-dark", .22), mix("void", "gold-dark", .42), mix("void", "gold-dark", .62),
         mix("void", "gold-dark", .82), C["gold-dark"], mix("gold-dark", "gold", .5)]
FLAP = [C["void-deep"], C["void"], C["pause-stripe"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .6)]
CLOTH = [C["void"], C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .3), mix("scab-dark", "scab", .6), C["scab"], mix("scab", "blood", .3)]
RAMP = {1: IRON, 2: BRASS, 3: FLAP, 4: CLOTH, 6: [C["void-deep"]] * 7, 7: STEEL, 8: FLAP}


def shift(a, dx, dy, fill):
    o = np.full_like(a, fill)
    h, w = a.shape
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def sprite(raw, name):
    def cells(k):
        return np.asarray(Image.open(raw / f"{name}_{k}.png").convert("RGBA")).astype(float).reshape(H, S, W, S, 4).swapaxes(1, 2).reshape(H, W, S * S, 4)
    I, L, N = cells("id"), cells("lit")[..., 0] / 255, cells("wear")[..., 0] / 255
    ids = np.where(I[..., 3] > 128, I[..., 0], 0).astype(int)
    best, part = np.zeros((H, W)), np.zeros((H, W), int)
    mat, z, lum, wear = np.zeros((H, W), int), np.full((H, W), -99.), np.zeros((H, W)), np.zeros((H, W))
    for p in np.unique(ids):
        m = ids == p
        n = m.sum(-1)
        win = n > best
        best[win], part[win] = n[win], p
        if p:
            d = np.maximum(n, 1)
            mat[win] = np.median(I[..., 1][m])
            for dst, src in ((z, I[..., 2] / 1.275 - 20), (lum, L), (wear, N)):
                dst[win] = ((src * m).sum(-1) / d)[win]
        else:
            mat[win], z[win] = 0, -99
    on = part > 0
    line, rim = np.zeros((H, W), bool), np.zeros((H, W), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(part, dx, dy, 0), shift(z, dx, dy, -99.)
        line |= on & (q > 0) & (q != part) & (zq - z > 2.6)
        if (dx, dy) in ((1, 0), (0, 1)):
            rim |= on & (q != part) & (z - zq > 1.2)
    t = np.clip(lum, 0, 1) ** 1.15 * 5.0
    k = np.where(np.isin(mat, (3, 8)), 1.5, np.where(mat == 4, 1.4, 3.4))
    t += (wear - .5) * k + rim * .9 - line * 2.2
    idx = np.clip(np.round(t), 0, 6).astype(int)
    o = np.zeros((H, W, 4))
    for m, r in RAMP.items():
        o[mat == m, :3] = np.array(r)[idx[mat == m]]
    # żar: jasny rdzeń, ciemny brzeg; łuna skokowo na sąsiednim metalu
    hot = np.array([mix("alarm", "bone", .2), C["alarm"], C["blood"], C["scab"]])
    glow = np.zeros((H, W))
    yy, xx = np.mgrid[0:H, 0:W]
    for p in np.unique(part[mat == 5]):
        m = part == p
        x, y0, y1 = xx[m].mean(), yy[m].min(), yy[m].max()
        w = max(np.ptp(xx[m]) / 2, 1)
        tall = (y1 - y0) > 2.6 * w
        d = (.45 if tall else .1) + np.abs(xx - x) / w * .75 + ((y1 - yy) / max(y1 - y0, 1) * .8 if tall else np.abs(yy - (y0 + y1) / 2) / w * .8) + (wear - .5) * 1.6
        o[m, :3] = hot[np.clip((d * 2.2).astype(int), 0, 3)][m]
        dist = np.hypot(np.maximum(np.abs(xx - x) - w, 0), np.maximum(np.maximum(y0 - yy, yy - y1), 0))
        glow = np.maximum(glow, np.clip(1 - dist / (11 if tall else 6), 0, 1))
    g = (np.round(glow * 4) / 4 * .3 * (on & (mat != 5) & ~line))[..., None]
    o[..., :3] = o[..., :3] * (1 - g) + C["blood"] * g
    o[on, 3] = 255
    ring = np.zeros((H, W), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on, dx, dy, False)
    o[ring & ~on] = (*C["void-deep"], 255)
    return np.round(o).astype(np.uint8)


# --- znaki fal: mapy 24×24 (lewa połowa, odbicie) ---
NORMAL = """............|............|............|...........b|..........bb|.........bbb|........bbbb|.......bbbb.|......bbbb..|.....bbbb...|....bbbb...e|...bbbb...ee
...bbbb...ee|....bbbb...e|.....bbbb...|......bbbb..|.......bbbb.|........bbbb|.........bbb|..........bb|...........b|............|............|............"""
MINI = """............|............|..b.........|.bb.........|.bb.........|.bbb........|.bbbb..bbbbb|..bbbbbbbbbb|..sbbbbbbbbb|...ssbbbbbbb|....bbbbbbbb|....bbkkkbbb
....bbkeekbb|....sbkkkkbb|....sbbkkbbb|.....sbbbbbk|......sbbbbk|.......bbbbb|.......bkbkb|.......bkbkb|.......sssss|............|............|............"""
BOSS = """............|.b.........g|.b......g..g|.bb.....g.gg|.bb.....gggg|.bbb....ggeg|.bbbb...gggg|.sbbbbbbbbbb|..sbbbbbbbbb|...ssbbbbbbb|....bbbbbbbb|....bkkbbbbb
....bkkkkbbb|....bkeekkbb|....sbkkkkbb|....sbbkkbbk|.....sbbbbbk|.b....bbbbbb|.bb...bkbkbk|..bbb.bkbkbk|...sbbbbbbbb|.....sbbbbbb|.......sssss|............"""
LOOK = {"now": dict(b="bone", s="bone-shade", k="void-deep", e="alarm", g="gold"),
        "next": dict(b="flesh-dark", s="ash-light", k="void-deep", e="void-2", g="gold-dark"),
        "done": dict(b="ash-light", s="panel", k="void-deep", e="void", g="ash-light")}


def mark(src, state):
    rows = [r + r[::-1] for r in src.replace("\n", "|").split("|")]
    a = np.array([list(r) for r in rows])
    assert a.shape == (24, 24), a.shape
    on, o = a != ".", np.zeros((24, 24, 4))
    for ch, tok in LOOK[state].items():
        o[a == ch, :3] = C[tok]
    lit = (a == "b") & ~shift(on, 1, 0, False) | (a == "b") & ~shift(on, 0, 1, False)
    dark = (a == "b") & (~shift(on, -1, 0, False) | ~shift(on, 0, -1, False))
    o[dark & ~lit, :3] = C[LOOK[state]["s"]]
    o[on, 3] = 255

    def grow(m):
        return m | shift(m, 1, 0, False) | shift(m, -1, 0, False) | shift(m, 0, 1, False) | shift(m, 0, -1, False)
    if state == "done":                                    # przekreślenie stemplem
        d = np.add.outer(np.arange(24), np.arange(24))
        y = np.mgrid[0:24, 0:24][0]
        cut = (np.abs(d - 23) <= 1) & (y > 3) & (y < 20)
        edge = (np.abs(d - 23) <= 2) & (y > 2) & (y < 21) & ~cut
        o[edge], o[cut] = (*C["void-deep"], 255), (*C["blood"], 255)
        on = on | cut | edge
    ring = grow(on) & ~on
    o[ring] = (*C["void-deep"], 255)
    if state == "now":                                     # żarowa obwódka
        halo = grow(on | ring) & ~(on | ring)
        o[halo] = (*C["blood"], 255)
    return Image.fromarray(o.astype(np.uint8), "RGBA").resize((48, 48), Image.NEAREST)


def big2(a):
    return Image.fromarray(a, "RGBA").resize((a.shape[1] * 2, a.shape[0] * 2), Image.NEAREST)


FLIP = [0, 28, 62, 104, 146, 180]


def main(raw, dst):
    m = [sprite(raw, f"m{i}") for i in range(8)]
    fl = [a[FY:FY + 36, FX + 100:FX + 144] for a in [m[7]] + [sprite(raw, f"f{i}") for i in range(1, 5)] + [m[7]]]
    for i in range(6):                                     # wszystkie klapki identyczne z klatką 0 taśmy
        m[7][FY:FY + 36, FX + 50 * i:FX + 50 * i + 44] = fl[0]
    big, small = big2(m[0]), big2(m[7][0:48, 35:415])
    morph, flip = Image.new("RGBA", (7200, 360)), Image.new("RGBA", (528, 72))
    for i, a in enumerate(m):
        morph.paste(big2(a), (900 * i, 0))
    for i, a in enumerate(fl):
        flip.paste(big2(a.copy()), (88 * i, 0))
    ms = {(k, s): mark(src, s) for k, src in (("normal", NORMAL), ("miniboss", MINI), ("boss", BOSS)) for s in LOOK}
    for n, im in {"big": big, "small": small, "morph": morph, "flip": flip, **{f"wave_{k}_{s}": v for (k, s), v in ms.items()}}.items():
        im.save(OUT / f"banner_board_{n}.png", optimize=True)
    print("bbox duży", big.getbbox(), "mały", small.getbbox(), small.size)
    preview(dst, big, small, morph, flip, ms)


def text(im, box, s, size, col):
    f = ImageFont.truetype(str(ROOT / "assets/fonts/BTSilkscreenPL.ttf"), size)
    d = ImageDraw.Draw(im)
    d.fontmode = "1"
    d.text(((box[0] + box[2]) / 2, (box[1] + box[3]) / 2), s, font=f, fill=TOK[col], anchor="mm")


def flip_marked(flip, i, old, new):
    """Klatka klapki ze znakami: tak ma to składać gra."""
    im = flip.crop((88 * i, 0, 88 * i + 88, 72))
    k = np.cos(np.radians(FLIP[i]))
    def half(src, top, sc=1.0):
        h = max(1, round(24 * sc))
        p = src.crop((0, 0 if top else 24, 48, 24 if top else 48)).resize((48, h), Image.NEAREST)
        im.alpha_composite(p, (20, 36 - h if top else 36))
    if i == 5:
        half(new, True), half(new, False)
        return im
    if i == 0:
        half(old, True), half(old, False)
        return im
    if k > 0:                                              # nowy znak widać nad opadającym listkiem
        y = 36 - round(36 * k)
        n = new.crop((0, 0, 48, max(0, y - 12)))
        if n.height:
            im.alpha_composite(n, (20, 12))
        half(old, False), half(old, True, k)
    else:
        half(new, True)
        y = round(36 * -k)
        o = old.crop((0, 24 + y, 48, 48)) if y < 24 else None
        if o:
            im.alpha_composite(o, (20, 36 + y))
        half(new, False, -k)
    return im


def wavebar(small, ms, seq, num="3"):
    s = small.copy()
    text(s, (18, 24, 66, 72), num, 32, "bone")
    for i, k in enumerate(seq):
        s.alpha_composite(ms[k], (86 + 100 * i + 20, 14 + 12))
    d = ImageDraw.Draw(s)
    for i in range(6):                                     # szczelina osi idzie przez znak
        d.rectangle((86 + 100 * i + 4, 48, 86 + 100 * i + 83, 49), fill=TOK["void-deep"])
    return s


def preview(dst, big, small, morph, flip, ms):
    seq = [("normal", "done"), ("miniboss", "done"), ("normal", "now"), ("normal", "next"), ("miniboss", "next"), ("boss", "next")]
    scr = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGBA")
    scr.paste(scr.crop((330, 4, 460, 52)).resize((260, 48)), (572, 4))   # zasłania dzisiejszy sztandar
    x = 702
    scr.alpha_composite(wavebar(small, ms, seq), (x - 380, 0))
    b = big.copy()
    text(b, (112, 74, 788, 290), "OSSUARY", 96, "bone")
    ImageDraw.Draw(b).rectangle((114, 181, 785, 183), fill=TOK["void-deep"])
    text(b, (402, 14, 498, 70), "3", 32, "bone")
    link = big.crop((176, 0, 204, 20))                     # łańcuch powtarza się co 20 px
    for y in range(340, 90, -20):
        for cx in (176, 696):
            scr.alpha_composite(link, (x - 450 + cx, y))
    scr.alpha_composite(wavebar(small, ms, seq), (x - 380, 0))
    scr.alpha_composite(b, (x - 450, 360))
    scr.convert("RGB").save(dst / "podglad.png")
    det = Image.new("RGBA", (1840, 1480), TOK["void"])
    for i in range(8):
        det.alpha_composite(morph.crop((900 * i, 0, 900 * i + 900, 360)), (10 + 920 * (i % 2), (0, 370, 740, 960)[i // 2]))
    for i in range(6):
        c = flip_marked(flip, i, ms["boss", "next"], ms["boss", "now"])
        det.alpha_composite(flip.crop((88 * i, 0, 88 * i + 88, 72)).resize((264, 216), Image.NEAREST), (10 + 280 * i, 1090))
        det.alpha_composite(c.resize((176, 144), Image.NEAREST), (10 + 190 * i, 1320))
    for i, v in enumerate(ms.values()):
        det.alpha_composite(v.resize((96, 96), Image.NEAREST), (1160 + 105 * (i % 6), 1270 + 105 * (i // 6)))
    det.convert("RGB").save(dst / "szczegoly.png")


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))
