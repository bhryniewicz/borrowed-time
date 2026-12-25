"""Podgląd i kontrola: v1 obok v2 (240 i 120 px na posadzce), klatki obu taśm, maska zmian, GIF pętli."""
import numpy as np
from PIL import Image

BG = "#1b1a1d"


def make(strips, dst, board, out):
    big = lambda a, s=240: Image.fromarray(a).resize((s, s), Image.NEAREST)
    a, b = (np.stack(s).astype(int) for s in strips)
    print("klatka 0 pracy == spoczynku:", np.array_equal(a[0], b[0]))
    old = [Image.open(out / f"anim_trap_mist_compressor_{k}.png").convert("RGBA") for k in ("idle", "work")]
    cut = lambda im, j: im.crop((240 * j, 0, 240 * j + 240, 240))
    tile = Image.open(board).convert("RGBA").crop((40, 760, 420, 950))       # pusta posadzka
    floor = Image.new("RGBA", (1920, 270))
    for x in range(0, 1920, 380):
        for y in (0, 190):
            floor.paste(tile.transpose(Image.FLIP_LEFT_RIGHT) if x // 380 % 2 else tile, (x, y))
    sheet = Image.new("RGBA", (1920, 1080), BG)
    sheet.paste(floor, (0, 0))
    v1, v2 = [cut(old[0], 0), cut(old[1], 5)], [big(strips[0][0]), big(strips[1][5])]
    for k, im in enumerate(v1 + v2):
        sheet.alpha_composite(im, (10 + 245 * k, 20))
        sheet.alpha_composite(im.resize((120, 120), Image.NEAREST), (1010 + 130 * k + 40 * (k > 1), 80))
    half = sheet.crop((1000, 70, 1580, 210)).resize((1740, 420), Image.NEAREST)
    for r, st in enumerate((a, b)):
        moved = (st != st[:1]).any((0, 3))
        print(("spoczynek", "praca")[r], "zmienne piksele:", int(moved.sum()), "nieruchome w sylwetce:", int((~moved & (st[0, ..., 3] > 0)).sum()))
        for j, f in enumerate(strips[r]):
            sheet.alpha_composite(big(f, 210 if 0 else 240).crop((0, 0, 240, 240)).resize((180, 180), Image.LANCZOS) if 0 else big(f), (240 * j, 270 + 245 * r)) if j < 8 else None
        if not r:
            m = np.zeros_like(strips[1][0]); m[..., :3] = b[0, ..., :3] * .35; m[..., 3] = 255
            m[(b != b[:1]).any((0, 3))] = (239, 26, 26, 255)
            sheet.paste(big(m), (1680, 270))
    full = Image.new("RGBA", (1920, 1190), BG)
    full.paste(sheet.crop((0, 0, 1920, 765)), (0, 0)); full.paste(half, (0, 770))
    full.convert("RGB").save(dst)
    gif = []
    for t in range(24):                                                     # NWW 6 i 8
        im = floor.crop((0, 0, 760, 400)); im.paste(floor.crop((0, 0, 760, 130)), (0, 270))
        for r in (0, 1):
            im.alpha_composite(big(strips[r][t % (6 + 2 * r)]), (10 + 250 * r, 10))
            im.alpha_composite(big(strips[r][t % (6 + 2 * r)], 120), (510 + 125 * r, 130))
            im.alpha_composite(cut(old[r], t % (6 + 2 * r)).resize((120, 120), Image.NEAREST), (510 + 125 * r, 260))
        gif.append(im.convert("RGB").quantize(128, dither=Image.NONE))
    gif[0].save(dst.with_suffix(".gif"), save_all=True, append_images=gif[1:], duration=100, loop=0)
