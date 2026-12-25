#!/usr/bin/env python3
"""Bufory z render.mjs -> karty schematów 200x260 (tylko tokeny palety, alfa 0/255) + arkusz.
Użycie: python3 pack.py <bufory> <katalog PNG>"""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[5]
T = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
W, H, DW, DH = 200, 260, 164, 138
DX, DY = 22, 53                       # lewy górny róg pola rysunku
IDS = [("crusher", "01"), ("condenser", "02"), ("cage", "03"), ("press", "04")]
FONT = ImageFont.truetype(str(ROOT / "assets/fonts/BTSilkscreenPL.ttf"), 16)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16


def noise(rng, h, w, cell):
    g = rng.random((h // cell + 3, w // cell + 3)).astype("f4")
    return np.asarray(Image.fromarray(g).resize((w + 2 * cell, h + 2 * cell), Image.BICUBIC))[cell:cell + h, cell:cell + w]


def paper(seed):
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[:H, :W]
    def edge(n, amp):
        a = noise(rng, 1, n, 22)[0] * amp + noise(rng, 1, n, 5)[0] * 2
        return np.round(a - a.min()).astype(int)
    top, bot = edge(W, 4), edge(W, 6)
    lef, rig = (noise(rng, 1, H, 9)[0] > .72).astype(int), (noise(rng, 1, H, 9)[0] > .72).astype(int)
    inside = (yy >= top[xx]) & (yy < H - bot[xx]) & (xx >= lef[yy]) & (xx < W - rig[yy])
    dist = np.minimum.reduce([yy - top[xx], H - 1 - bot[xx] - yy, xx - lef[yy], W - 1 - rig[yy] - xx])
    stain = noise(rng, H, W, 46) * .6 + noise(rng, H, W, 17) * .4
    tone = np.clip((stain - .56) * 1.5, 0, .4) + np.clip((9 - dist) / 9, 0, 1) * .55
    img = np.empty((H, W, 3), "u1"); img[:] = T["bone"]
    img[tone > BAYER[yy % 4, xx % 4] + .06] = T["bone-shade"]
    img[(dist == 0)] = T["flesh"]
    img[(dist == 1) & (yy > H // 2)] = T["bone-shade"]
    return img, inside


def keep_long(thin, near):
    """Usuwa okruchy: kreska wewnętrzna zostaje, gdy ma >= 5 px z dala od konturu (złącza z konturem wracają)."""
    core, seen, out = thin & ~near, np.zeros_like(thin), np.zeros_like(thin)
    for y, x in zip(*np.where(core)):
        if seen[y, x]:
            continue
        comp, stack = [], [(y, x)]
        seen[y, x] = True
        while stack:
            a, b = stack.pop(); comp.append((a, b))
            for c in range(max(a - 1, 0), min(a + 2, DH)):
                for e in range(max(b - 1, 0), min(b + 2, DW)):
                    if core[c, e] and not seen[c, e]:
                        seen[c, e] = True; stack.append((c, e))
        if len(comp) >= 5:
            for a, b in comp: out[a, b] = True
    n = np.pad(out, 1)
    grow = n[:-2, 1:-1] | n[2:, 1:-1] | n[1:-1, :-2] | n[1:-1, 2:] | n[:-2, :-2] | n[2:, 2:] | n[:-2, 2:] | n[2:, :-2]
    return out | thin & grow


def lines(raw, k):
    a = np.fromfile(raw / f"{k}_id.raw", "u1").reshape(DH, DW, 4)[::-1].astype(int)
    n = np.fromfile(raw / f"{k}_nrm.raw", "u1").reshape(DH, DW, 4)[::-1].astype(float)
    sid, dep, tone = a[..., 0] + 256 * a[..., 1], a[..., 2] + 256 * a[..., 3], n[..., 3].astype(int) - 1
    dep = np.where(sid == 0, 65535, dep)
    nor = n[..., :3] / 127.5 - 1
    heavy, thin = np.zeros((DH, DW), bool), np.zeros((DH, DW), bool)
    for dy, dx in ((0, 1), (1, 0)):
        p, q = (slice(0, DH - dy), slice(0, DW - dx)), (slice(dy, DH), slice(dx, DW))
        diff, dd = sid[p] != sid[q], dep[p] - dep[q]
        jump = np.abs(dd) > 550          # skok głębokości: krawędź widoczna, kreska po stronie bliższej
        out = (sid[p] == 0) != (sid[q] == 0)
        near_p = dd <= 0
        for m, dst in ((diff & jump | out, heavy), (diff & ~jump & ~out, thin)):
            dst[p] |= m & near_p; dst[q] |= m & ~near_p
        same = ~diff & (np.abs(dd) > 900) & (sid[p] > 0)
        thin[p] |= same & near_p; thin[q] |= same & ~near_p
    yy, xx = np.mgrid[:DH, :DW]
    # Kreskowanie tuszem: światło z lewej-góry, cień na płaszczyznach w prawo.
    lit = nor @ (np.array([-.55, .65, .52]) / np.linalg.norm([-.55, .65, .52]))
    solid = sid > 0
    hatch = solid & ((lit < .32) & ((xx + yy) % 4 == 0) | (lit < -.02) & ((xx + yy) % 2 == 0))
    sil = solid & ~(np.pad(solid, 1)[:-2, 1:-1] & np.pad(solid, 1)[2:, 1:-1] & np.pad(solid, 1)[1:-1, :-2] & np.pad(solid, 1)[1:-1, 2:])
    dark = heavy | sil
    pad = np.pad(dark, 1)
    near = pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:]
    thin = keep_long(thin & ~dark, near)
    return solid, tone, heavy, thin, hatch, sil, lit, (xx, yy)


def text(d, xy, s, col):
    m = Image.new("1", (W, 40)); md = ImageDraw.Draw(m); md.fontmode = "1"
    md.text((0, 10), s, 1, FONT); b = m.getbbox(); m = m.crop(b)
    x = xy[0] - m.width if xy[0] > W // 2 else xy[0]
    d.bitmap((x, xy[1]), m, T[col])


def dim(d, a, b, col):
    """Linia wymiarowa z grotami i kreskami pomocniczymi (pozioma lub pionowa)."""
    d.line([a, b], T[col])
    v = a[0] == b[0]
    for (x, y), s in ((a, 1), (b, -1)):
        for i in (1, 2, 3):
            w = 1 if i < 3 else 2
            d.line([(x - w, y + s * i), (x + w, y + s * i)] if v else [(x + s * i, y - w), (x + s * i, y + w)], T[col])
        d.line([(x - 4, y), (x + 4, y)] if v else [(x, y - 4), (x, y + 4)], T[col])


def card(raw, k, no, seed):
    img, inside = paper(seed)
    yy, xx = np.mgrid[:H, :W]
    fr = (xx >= 14) & (xx <= 189) & (yy >= 51) & (yy <= 204)
    img[fr & ((xx - 14) % 8 == 0) & ((yy - 51) % 8 == 0)] = T["flesh"]      # siatka milimetrowa: kropki
    solid, tone, heavy, thin, hatch, sil, lit, (gx, gy) = lines(raw, k)
    v = img[DY:DY + DH, DX:DX + DW]
    v[solid] = T["bone"]
    glow, cloth, stone = solid & (tone == 1), solid & (tone == 2), solid & (tone == 3)
    v[hatch & ~glow & ~cloth & (tone != 4)] = T["flesh-dark"]
    v[stone & ((gx * 3 + gy * 5) % 11 == 0)] = T["flesh-dark"]
    v[glow] = T["bone-shade"]; v[glow & (lit > .72)] = T["bone"]; v[glow & ((gx + gy) % 3 == 0) & ((lit < .72) | (gx % 2 == 0))] = T["blood"]
    v[cloth & (gx % 2 == 0)] = T["scab"]
    v[thin] = T["ash-light"]; v[heavy] = T["void-2"]; v[sil] = T["void"]
    im = Image.fromarray(img); d = ImageDraw.Draw(im)
    # Druk firmowy: podwójny margines, belka nagłówka, linie – jak kwit Sklepu.
    for x in (7, 9): d.line([(x, 9), (x, H - 12)], T["flesh"])
    d.rectangle([13, 10, 190, 27], T["scab"]); d.line([(13, 29), (190, 29)], T["scab"])
    text(d, (18, 14), "UNDEVIL INC.", "bone")
    text(d, (14, 35), "SCHEMATIC", "void"); text(d, (190, 35), no, "blood")
    d.rectangle([14, 49, 190, 205], None, T["flesh-dark"])
    ys, xs = np.where(solid)
    x0, x1, y0, y1 = xs.min() + DX, xs.max() + DX, ys.min() + DY, ys.max() + DY
    dim(d, (x0, 198), (x1, 198), "scab"); dim(d, (18, y0), (18, y1), "scab")
    for x in (x0, x1): d.line([(x, y1 + 3), (x, 193)], T["flesh"])
    # Tabliczka: dwie puste linie na nazwę (tekst gry) i pole stempla 480x237 -> 74x37.
    for y in (225, 241): d.line([(14, y), (104, y)], T["flesh-dark"])
    bx = (112, 209, 190, 247)
    for x in range(bx[0], bx[2] + 1):
        if (x // 3) % 2 == 0: d.point([(x, bx[1]), (x, bx[3])], T["scab"])
    for y in range(bx[1], bx[3] + 1):
        if (y // 3) % 2 == 0: d.point([(bx[0], y), (bx[2], y)], T["scab"])
    return Image.fromarray(np.dstack([np.asarray(im) * inside[..., None], inside * 255]).astype("u1"), "RGBA")


if __name__ == "__main__":
    raw, out = Path(sys.argv[1]), Path(sys.argv[2])
    cards = [card(raw, k, no, 40 + i) for i, (k, no) in enumerate(IDS)]
    sheet = Image.new("RGBA", (W * 4 + 8 * 3, H))
    for i, (c, (k, _)) in enumerate(zip(cards, IDS)):
        c.save(out / f"cards_schematics_{k}.png"); sheet.paste(c, (i * (W + 8), 0))
        cols = {p[:3] for _, p in c.getcolors(1 << 16) if p[3]}
        assert cols <= set(T.values()), cols - set(T.values())
    sheet.save(out / "cards_schematics_sheet.png")
