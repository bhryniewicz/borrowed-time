"""Podgląd i kontrola: klatki 1:1, maska zmian, porównanie 120 px na posadzce, GIF obu pętli."""
import numpy as np
from PIL import Image


def make(strips, hit, dst, floor, out):
    ref = [np.asarray(Image.open(out / f"trap_mist_compressor{s}.png")) for s in ("", "_work")]
    big = lambda a: Image.fromarray(a).resize((240, 240), Image.NEAREST)
    print("spoczynek 0 == sprite:", np.array_equal(np.asarray(big(strips[0][0])), ref[0]))
    ground = Image.open(floor).convert("RGBA")
    sheet = Image.new("RGBA", (2160, 1260), "#1b1a1d")
    for r, st in enumerate(strips):
        a = np.stack(st).astype(int)
        moved = (a != a[:1]).any((0, 3))
        print(("spoczynek", "praca")[r], "piksele zmienne:", int(moved.sum()), "/ nieruchome w sylwetce:", int((~moved & (a[0, ..., 3] > 0)).sum()))
        for j, f in enumerate(st):
            sheet.alpha_composite(big(f), (240 * j, 250 * r))
        m = (a[0] * .35).astype(np.uint8); m[..., 3] = 255
        m[moved] = (194, 58, 52, 255)
        sheet.paste(big(m), (1920, 250 * r))
    for c, (r, j) in enumerate(((0, 0), (1, 2), (1, hit))):
        half = big(strips[r][j])
        for k, flt in enumerate((Image.NEAREST, Image.LANCZOS)):
            g = ground.crop((420, 600, 560, 730)); g.alpha_composite(half.resize((120, 120), flt), (10, 5))
            sheet.paste(g, (10 + 300 * c + 145 * k, 510))
            sheet.paste(g.resize((350, 325), Image.NEAREST), (10 + 710 * c + 352 * k, 650))
    sheet = sheet.crop((0, 0, 2160, 980))
    sheet.convert("RGB").save(dst)
    gif = []
    for t in range(24):                       # NWW 6 i 8
        im = Image.new("RGBA", (960, 480), "#1b1a1d")
        for r, st in enumerate(strips):
            im.alpha_composite(big(st[t % len(st)]).resize((480, 480), Image.NEAREST), (480 * r, 0))
        gif.append(im.convert("RGB"))
    gif[0].save(dst.with_suffix(".gif"), save_all=True, append_images=gif[1:], duration=100, loop=0)
