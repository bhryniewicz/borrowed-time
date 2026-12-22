"""Złom i Dusze, wersja pikselowa 2 (autor 22.12.2026: ciekawszy Złom, mroczniejszy duch). Tylko tokeny palety.
Rysunki w siatce komórek: mapy znaków (legenda = `ascii` z palette.json) albo kształty z głosowania komórek; obrys
1 komórka `void`. Krew zostaje z gen_resource_icons.py. Użycie (z katalogu repo):
  python3 art/v3/gen_resource_icons_v2.py <katalog>                  # propozycje: scrap_a/b/c, soul_a/b, soul_a/b_small
  python3 art/v3/gen_resource_icons_v2.py --install anvil soul_a     # do gry; potem `godot --headless --import`"""
import sys
from collections import Counter
from pathlib import Path

from PIL import Image, ImageDraw

from gen_resource_icons import CELLAR, CLEAR, CUR, GREY, RES, TOK, VOID, remap, rgb, strike

KEYS = {"V": "void", "A": "panel", "a": "ash-light", "B": "bone", "b": "bone-shade", "F": "flesh", "f": "flesh-dark",
        "R": "alarm", "r": "blood", "D": "scab", "S": "scab-dark", "G": "grace", "g": "grace-dark"}
Q = 40  # px rysunku na komórkę (kształty)

MAPS = {
    # Złom w grze: kowadło z młotem = motyw `icon_perk_masters_workshop` (autor 22.12.2026); przerysowane w siatce,
    # bo samo zmniejszenie ikony perka do 20 komórek gubi kształt
    "anvil": """
................rrr.
..aabb........rrrD..
.abBBaa.....rrrDD...
.abbaaaA..rrrDD.....
.abaaaaArrrDD.......
.aaaaaaADDD.........
.aaaaaaAV...........
..aAAAAV............
VVVVVVVVVVVVVVVVVVVV
....BBBBBBBBBBBBBBBB
bBBBbbbbbbbbbbbbbbbF
.FbbaaaaaaaaaaaaaaaA
...FaaaaaaaaaaaaAAA.
......aaaaaaaaAA....
.......baaaaaA......
.......baaaaaA......
......baaaaaaaA.....
....bbbbbbbbbbbbF...
...FaaaaaaaaaaaaAA..
...aaaaaAAAAAaaaAA..
""",
    # sterta: pogięta blacha z rdzą, pęknięta sprężyna, rura i nakrętka
    "scrap_a": """
..............bB....
.............bBFf...
....BBb.......fFBb..
...BbbFb........bBb.
..BbFFFbb.....fFBb..
..bFVFFFfb..fFBb....
.BbFFFrrFfb.fBb.....
.bFFFrrDDFfb.fFBb...
BbFFFfDDFFFfb..bBb..
bFFFFFfFVFFFfbFBb...
fFFFFFFFFFFFFffb....
VVVVVVVVVVFFfVVVV...
VaaaaaaaaaVVVbBBbV..
aVVVaaaaaaaVbBVVbFV.
aVVVaAAAAAAVBbVVVbFV
aVVVaAAArDAVbbVVVFfV
AVVVaAAAADDVVbFVVFV.
.AAAAAAAADAVVVFFfV..
""",
    # zgnieciony, zardzewiały hełm rycerski (stal, okucie w krzyż)
    "scrap_c": """
......aabbFA......
....aaaabFAAAA....
...abaaabFAAAAA...
..abaaVabFAAAAA...
..baaVVabFAAAAAA..
.abaVVAabFAAAAAA..
.abaaVaabFAAAAAA..
.bbbbbbbbFFFFFFf..
.VVVVVVVbFVVVVVV..
.VVVVVVVbFVVVVVV..
.bbbbbbbbFFFFFFf..
.abaaaaabFAArAAA..
.abaVaVabFVrDVAA..
.abaVaVabFVDDVAA..
.abaVaVabFVADVAA..
.abaaaaabFAAADAA..
..baaaaabFAAAAA...
..abaaarbFAAAAA...
...bbbrDDFFFFf....
......DDSSf.......
""",
    "soul_a": """
......GGgggg......
....GGgggggggA....
...GGgggggggggA...
...GggggggggggA...
..GgVVVggggVVVgA..
..GVVVVVggVVVVVA..
..GVVVVVggVVVVVA..
..GgVVVggggVVVgA..
..GgggggVVgggggA..
..gggVgVVgVVggAA..
..gggVgVVVVVVgAA..
.GgggVVVVVVVVggA..
.GgggVVVVVVVVggAA.
GggggVVVVVVVVgggA.
GgAggVVVVgVVgggAgA
gA.ggggggggggggAgA
gA.gggggAgggAggA.A
A..ggAggAgggAgAA.A
...gg.AgA.ggA.gA..
...gA..gA.gA..gA..
...g...gA..A...A..
........A.........
""",
    "soul_b": """
.....GGGggg.......
...GGgggggggg.....
..GggggggggggA....
..GgggggggggggA...
.GgVVVgggggVVVA...
.GVVVVVgggVVVVVA..
.GgVVVVggVVVVVgA..
.GgggVVgggVVgggA..
..GggggVVVggggA...
..ggVgVVVgVVggA...
...gVgVVVVVVgA.g..
.g.gVVVVVVVVgA.gA.
gg.ggVVVVgVVgAggA.
gAggggVVVVVgggggA.
gA.AgggggggggAAA..
A...ggAggggAgA....
.....ggAgggA.A....
......gAAggA......
.......ggAgA......
........gg.gA.....
.........gA.A.....
..........g.......
""",
    "soul_a_small": """
....GGggg.....
...GggggggA...
..GgggggggA...
..GVVggVVgA...
..GVVggVVgA...
..GggVVgggA...
..ggVVVVggA...
.GggVVVVggAA..
GgggVVVVgggA..
gA.ggVVgggA.A.
A..ggggAggA...
...gAggAgA....
...g.gA.gA....
.....g..A.....
""",
    "soul_b_small": """
....GGgg......
..GGgggggA....
..GgggggggA...
.GVVVggVVVA...
.GgVVggVVgA...
..gggVVgggA...
..gVVVVVgA.g..
g.gVVVVVgAgA..
gAggVVVgggA...
A..gggggAA....
....gAggA.....
.....gAgA.....
......ggA.....
.......g......
""",
}


def shape_map(draw_fn, w: int, h: int) -> Image.Image:
    """Kształty rysowane w Q px na komórkę → kolor większości w komórce."""
    big = Image.new("RGBA", (w * Q, h * Q), CLEAR)
    draw_fn(ImageDraw.Draw(big))
    out = Image.new("RGBA", (w, h), CLEAR)
    for y in range(h):
        for x in range(w):
            n = Counter(big.crop((x * Q, y * Q, (x + 1) * Q, (y + 1) * Q)).get_flattened_data())
            empty = n.pop(CLEAR, 0)
            if n and empty < Q * Q * 0.55:
                out.putpixel((x, y), n.most_common(1)[0][0])
    return out


def col(name: str) -> tuple:
    return rgb(TOK[name]) + (255,)


def ring(d: ImageDraw.ImageDraw, box: tuple, w: float, names: tuple) -> None:
    """Pierścień (komórki): światło u góry z lewej, cień u dołu z prawej."""
    b = [v * Q for v in box]
    d.arc(b, 0, 360, fill=col(names[1]), width=int(w * Q))
    d.arc(b, 170, 290, fill=col(names[0]), width=int(w * Q))
    d.arc(b, 0, 110, fill=col(names[2]), width=int(w * Q))


def draw_hook(d: ImageDraw.ImageDraw) -> None:
    """Zardzewiały hak rzeźnicki na łańcuchu."""
    box = [0, 9 * Q, 12 * Q, 21 * Q]
    d.rectangle((8.6 * Q, 8 * Q, 12 * Q, 15 * Q), fill=col("flesh"))
    d.rectangle((8.6 * Q, 8 * Q, 10 * Q, 15 * Q), fill=col("bone"))
    d.rectangle((11 * Q, 12 * Q, 12 * Q, 15 * Q), fill=col("scab"))
    d.arc(box, 0, 185, fill=col("flesh"), width=int(3.4 * Q))
    d.arc([v + s for v, s in zip(box, (2 * Q, 2 * Q, -2 * Q, -2 * Q))], 0, 185, fill=col("bone-shade"), width=int(1.4 * Q))
    d.arc(box, 10, 80, fill=col("scab"), width=int(1.4 * Q))
    d.arc(box, 80, 130, fill=col("blood"), width=int(1.4 * Q))
    d.polygon([(-0.2 * Q, 15.4 * Q), (3.9 * Q, 15.4 * Q), (0.4 * Q, 9.6 * Q)], fill=col("bone"))
    ring(d, (12, 0, 18, 5), 1.5, ("flesh", "flesh", "flesh-dark"))
    d.ellipse((6.9 * Q, 2.4 * Q, 14.1 * Q, 10 * Q), fill=VOID + (255,))
    ring(d, (7.5, 3, 13.5, 9), 1.6, ("bone", "bone-shade", "scab"))


def outlined(im: Image.Image) -> Image.Image:
    big = Image.new("RGBA", (im.width + 2, im.height + 2), CLEAR)
    big.paste(im, (1, 1))
    src = big.copy().load()
    for y in range(big.height):
        for x in range(big.width):
            if not src[x, y][3] and any(0 <= a < big.width and 0 <= b < big.height and src[a, b][3]
                                        for a, b in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))):
                big.putpixel((x, y), VOID + (255,))
    return big.crop(big.getbbox())


def icon(name: str) -> Image.Image:
    if name == "scrap_b":
        return outlined(shape_map(draw_hook, 18, 22))
    rows = MAPS[name].strip("\n").split("\n")
    assert len({len(r) for r in rows}) == 1, (name, [len(r) for r in rows])
    im = Image.new("RGBA", (len(rows[0]), len(rows)), CLEAR)
    im.putdata([col(KEYS[c]) if c != "." else CLEAR for r in rows for c in r])
    return outlined(im)


def on_canvas(im: Image.Image, w: int, h: int, px: int = 1) -> Image.Image:
    assert im.width <= w and im.height <= h, (im.size, w, h)
    cv = Image.new("RGBA", (w, h), CLEAR)
    cv.paste(im, ((w - im.width) // 2, (h - im.height) // 2))
    return cv.resize((w * px, h * px), Image.NEAREST)


def main() -> None:
    if sys.argv[1] == "--install":
        scrap, soul = sys.argv[2], sys.argv[3]
        on_canvas(icon(scrap), 22, 24).save(CUR + "cur-slots.png")
        on_canvas(icon(scrap), 36, 28, 4).save(CELLAR + "icon_scrap.png")
        on_canvas(icon(soul), 22, 24).save(CUR + "cur-soul.png")
        small = on_canvas(icon(soul + "_small"), 16, 16)
        small.resize((64, 64), Image.NEAREST).save(CELLAR + "icon_soul.png")
        none = strike(remap(small, GREY), 1)
        none.resize((64, 64), Image.NEAREST).save(RES + "soulNone.png")
        return
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for n in ("scrap_a", "scrap_b", "scrap_c", "soul_a", "soul_b"):
        on_canvas(icon(n), 22, 24).save(out / f"{n}.png")
    for n in ("soul_a_small", "soul_b_small"):
        on_canvas(icon(n), 16, 16).save(out / f"{n}.png")


if __name__ == "__main__":
    main()
