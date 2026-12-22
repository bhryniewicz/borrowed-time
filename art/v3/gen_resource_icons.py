"""Ikony zasobów (Krew, Dusze, Złom) prawego panelu i cen – autor 22.12.2026. Tylko tokeny palety.
Krew i duch: arkusz generatora (`cut_icon_sheet.py`); Złom: rysunek kodem (śruba z nakrętką) w tym samym stylu.
Dwa komplety: `A` – pikselowy (przepis ikon perków, `pixelize_palette.py`), `B` – gładszy (pełna rozdzielczość).
Warianty `_none`: szarość + ukośna kreska. Użycie (z katalogu repo):
  python3 art/v3/gen_resource_icons.py <katalog>           # <katalog>/A i <katalog>/B
  python3 art/v3/gen_resource_icons.py --install=<katalog z kompletem> A|B
      kopiuje komplet do assets/ i ustawia wpisy manifestu (panel: A = 22×24 ×2, B = 44×48 ×1);
      potem `godot --headless --import`."""
import math
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw

from pixelize_palette import pixelize

SHEET = "art/v3/src/reel_symbols_wzorzec_zielen.png"  # siatka 2×4
CELL = {"blood": 0, "soul": 1}
CUR = "assets/ui/side_panel/v6/cur/"
CELLAR = "assets/sprites/v3/cellar/"
RES = "assets/sprites/v3/resources/"
# plik w grze: (rysunek, płótno, siatka A bez obrysu, piksel A, dłuższy bok B, `_none`)
FILES = {
    CUR + "cur-blood.png": ("blood", (44, 48), 22, 2, 46, False),
    CUR + "cur-soul.png": ("soul", (44, 48), 22, 2, 46, False),
    CUR + "cur-slots.png": ("scrap", (44, 48), 20, 2, 44, False),
    CELLAR + "icon_blood.png": ("blood", (64, 80), 18, 4, 80, False),
    CELLAR + "icon_soul.png": ("soul", (64, 64), 14, 4, 64, False),
    CELLAR + "icon_scrap.png": ("scrap", (144, 112), 26, 4, 112, False),
    RES + "bloodNone.png": ("blood", (64, 80), 18, 4, 80, True),
    RES + "soulNone.png": ("soul", (64, 64), 14, 4, 64, True),
}
# twarz ducha w siatce A (komórki rysunku z obrysem): (x, y, szer., wys.) oczu i ust – małe siatki ją gubią
FACE = {22: ((6, 4, 2, 3), (10, 4, 2, 3), (8, 8, 2, 3)), 14: ((4, 3, 1, 2), (7, 3, 1, 2), (5, 6, 2, 2))}


def rgb(h: str) -> tuple:
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


TOK = dict(re.findall(r'"([a-z0-9-]+)": "(#[0-9a-f]{6})"', Path("assets/palette/palette.json").read_text()))
VOID = rgb(TOK["void"])
CLEAR = (0, 0, 0, 0)
# beże i szarości z kwantyzacji wracają na czerwieni i zieleni do własnej rampy
FIX = {
    "blood": {"flesh-dark": "alarm", "flesh": "bone-shade", "scab-dark": "scab", "scab-deep": "scab"},
    "soul": {"flesh-dark": "grace-dark", "flesh": "grace", "ash-light": "grace-dark", "panel": "grace-dark"},
    "scrap": {},
}
GREY = {"alarm": "flesh-dark", "blood": "ash-light", "scab": "panel", "grace": "ash-light", "grace-dark": "panel",
        "bone": "flesh-dark", "bone-shade": "flesh-dark"}


def remap(im: Image.Image, names: dict) -> Image.Image:
    m = {rgb(TOK[a]): rgb(TOK[b]) for a, b in names.items()}
    im.putdata([m.get(p[:3], p[:3]) + (255,) if p[3] else CLEAR for p in im.get_flattened_data()])
    return im


def draw_scrap(n: int) -> Image.Image:
    """Złom: śruba z łbem sześciokątnym na ukos i nakrętka przed nią (światło z lewej-góry)."""
    im = Image.new("RGBA", (1100, 1100), CLEAR)
    d = ImageDraw.Draw(im)
    c = {k: rgb(v) + (255,) for k, v in TOK.items()}
    o = 26  # obrys
    ux, uy = math.cos(math.radians(50)), math.sin(math.radians(50))

    def q(a0: float, a1: float, b0: float, b1: float, col: str) -> None:
        """Prostokąt w osi śruby: a wzdłuż od łba, b w poprzek (b > 0 – lewa-dolna strona, b < 0 – prawa-górna)."""
        d.polygon([(260 + a * ux - b * uy, 220 + a * uy + b * ux)
                   for a, b in ((a0, b0), (a1, b0), (a1, b1), (a0, b1))], fill=c[col])

    q(120, 960, -105 - o, 105 + o, "void")  # trzpień
    q(130, 960 - o, -105, 105, "bone-shade")
    q(130, 960 - o, -105, -40, "bone")
    q(130, 960 - o, 40, 105, "flesh")
    for a in range(400, 940, 130):  # gwint
        q(a, a + 45, -105 - o, 105 + o, "void")
    q(-60 - o, 190 + o, -220 - o, 220 + o, "void")  # łeb
    q(-60, 190, -220, 220, "bone-shade")
    q(-60, 190, -220, -100, "bone")
    q(-60, 190, 100, 220, "flesh")

    def hexagon(x: float, y: float, r: float, col: str) -> None:
        d.polygon([(x + r * math.cos(math.radians(60 * i)), y + r * math.sin(math.radians(60 * i)))
                   for i in range(6)], fill=c[col])

    x, y, r = 330, 790, 250
    hexagon(x, y, r + o + 4, "void")
    hexagon(x, y, r, "flesh-dark")
    hexagon(x - 22, y - 26, r - 40, "flesh")
    d.ellipse((x - 118, y - 118, x + 118, y + 118), fill=c["void"])
    im = im.crop(im.getbbox())
    k = n / max(im.size)
    return im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)


def drawing(name: str, n: int) -> Image.Image:
    """Gładki rysunek przycięty do treści, dłuższy bok n, tokeny palety, alfa 0/255."""
    if name == "scrap":
        im = draw_scrap(n)
        toks = [rgb(TOK[k]) for k in ("void", "panel", "ash-light", "flesh-dark", "flesh", "bone-shade", "bone")]
        im.putdata([min(toks, key=lambda t: sum((a - b) ** 2 for a, b in zip(t, p))) + (255,) if p[3] > 128 else CLEAR
                    for p in im.get_flattened_data()])
        return im
    with tempfile.TemporaryDirectory() as d:
        out = d + "/x.png"
        subprocess.run(["python3", "art/v3/cut_icon_sheet.py", SHEET, "2", "4", str(n), "0"] + ["-"] * CELL[name] + [out],
                       check=True)
        im = Image.open(out).convert("RGBA")
    return remap(im.crop(im.getbbox()), FIX[name])


def strip_outline(im: Image.Image) -> Image.Image:
    """Zdejmuje ciemny obrys z zewnątrz sylwetki – pikselizacja dokłada własny (inaczej byłby podwójny)."""
    big = Image.new("RGBA", (im.width + 2, im.height + 2), CLEAR)
    big.paste(im, (1, 1))
    p = big.load()
    todo, seen = [(0, 0)], {(0, 0)}
    while todo:
        x, y = todo.pop()
        p[x, y] = CLEAR
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= q[0] < big.width and 0 <= q[1] < big.height and q not in seen and (
                    not p[q][3] or max(p[q][:3]) < 48):
                seen.add(q)
                todo.append(q)
    return big.crop(big.getbbox())


def pixel(name: str, grid: int) -> Image.Image:
    """Wariant A: 1 komórka = 1 px wyniku (przepis `pixelize_palette.py`)."""
    with tempfile.TemporaryDirectory() as d:
        src = drawing(name, 512)
        (src if name == "scrap" else strip_outline(src)).save(d + "/in.png")
        pixelize(d + "/in.png", d + "/out.png", grid=grid, px=1, canvas=grid + 2)
        im = Image.open(d + "/out.png").convert("RGBA")
    im = remap(im.crop(im.getbbox()), FIX[name])
    if name == "soul":
        im.putdata([p if not p[3] or p[:3] in (VOID, rgb(TOK["grace-dark"])) else rgb(TOK["grace"]) + (255,)
                    for p in im.get_flattened_data()])
        x0, y0 = min(f[0] for f in FACE[grid]), min(f[1] for f in FACE[grid])
        x1, y1 = max(f[0] + f[2] for f in FACE[grid]), max(f[1] + f[3] for f in FACE[grid])
        im.paste(rgb(TOK["grace"]) + (255,), (x0, y0, x1, y1))
        for x, y, w, h in FACE[grid]:
            im.paste(VOID + (255,), (x, y, x + w, y + h))
    return im


def strike(im: Image.Image, t: int) -> Image.Image:
    """Ukośna kreska `flesh` z obrysem `void` (tej waluty nie będzie)."""
    p = im.load()
    w, h = im.size
    n = min(w, h)
    x0, y0 = (w - n) // 2, (h - n) // 2
    for y in range(n):
        for x in range(n):
            d = abs(x + y - (n - 1))
            if d <= 2 * t:
                p[x0 + x, y0 + y] = (rgb(TOK["flesh"]) if d <= t else VOID) + (255,)
    return im


def make(name: str, canvas: tuple, im: Image.Image, px: int, none: bool) -> Image.Image:
    cv = Image.new("RGBA", (canvas[0] // px, canvas[1] // px), CLEAR)
    cv.paste(im, ((cv.width - im.width) // 2, (cv.height - im.height) // 2))
    return strike(remap(cv, GREY), 1 if px > 1 else 2) if none else cv


def install(src: Path, variant: str) -> None:
    for f in FILES:
        shutil.copyfile(src / Path(f).name, f)
    man = Path("data/assets.json")
    s = man.read_text()
    w, h, sc = (22, 24, 2) if variant == "A" else (44, 48, 1)
    for i in ("blood", "soul", "slots"):
        s, n = re.subn(r'("id": "side_cur_v6_%s",\s*"file": "[^"]+",\s*"size": \[\s*)\d+(,\s*)\d+(\s*\],\s*"scale": )\d+' % i,
                       rf"\g<1>{w}\g<2>{h}\g<3>{sc}", s)
        assert n == 1, i
    man.write_text(s)


def main() -> None:
    if sys.argv[1].startswith("--install="):
        install(Path(sys.argv[1].split("=", 1)[1]), sys.argv[2])
        return
    a, b = Path(sys.argv[1]) / "A", Path(sys.argv[1]) / "B"
    a.mkdir(parents=True, exist_ok=True)
    b.mkdir(parents=True, exist_ok=True)
    for f, (name, canvas, grid, px, size, none) in FILES.items():
        im = make(name, canvas, pixel(name, grid), px, none)
        if not f.startswith(CUR):  # ilustracje zostają w dawnym rozmiarze pliku
            im = im.resize(canvas, Image.NEAREST)
        im.save(a / Path(f).name)
        make(name, canvas, drawing(name, size), 1, none).save(b / Path(f).name)


if __name__ == "__main__":
    main()
