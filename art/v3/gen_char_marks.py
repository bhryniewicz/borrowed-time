#!/usr/bin/env python3
"""Znaki ukończeń postaci na karcie pracownika (CharMarksRow): małe stemple, piksele, tylko tokeny palety.

Dwa stany: `off` – niezdobyty, czarny odcisk tuszu (wycięcia pokazują papier); `blood` – mistrzowski, znak w barwie
oprawiony krwią (obwódka, zacieki). Dawny stan pośredni `on` leży na dysku nieużywany.
Gra pokazuje 6 znaków (CharMarksRow.IDS); oko, topór, kryształ i pieczęć to zapas. Siatka 24×26 (znak 18×18 od PAD), w grze ×2 = 48×52.

Użycie: python3 art/v3/gen_char_marks.py && godot --headless --import
assets/ui/char_marks/char_mark_<id>_<stan>.png + wpisy w data/assets.json (dopisuje brakujące).
"""
import json
import random
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/char_marks"
N, W, H, PAD = 18, 24, 26, (3, 2)
STATES = ("off", "blood")
# 1 światło, 2 ton, 3 cień barwy; o obrys; V wycięcie, w jasne pole, x błysk, r czerwień (te cztery w odcisku = papier);
# h drewno; b zawsze czarne;
# g zielone światło
RAMP = {
    "red": ("blood", "blood", "scab"), "bone": ("bone", "bone-shade", "flesh"),
    "green": ("grace", "grace", "grace-dark"), "rust": ("bone-shade", "flesh", "flesh-dark"),
}
FIXED = {"o": "void", "V": "void-deep", "w": "bone", "x": "bone", "r": "blood", "h": "flesh-dark", "b": "void",
         "g": "grace"}
HOLES = "Vwxr"
# jasne w środku znaki w odcisku na odwrót: pełna czerń, wycięty sam rysunek
HOLES_FOR = {"eye": "123", "watch": "b"}
# wiersze po 9 znaków = lewa połowa (odbijana), po 18 = całość
MARKS = {
    "horns": ("red", """
.........
oo.......
o1o......
o1oo.....
o12o.....
o112o.ooo
.o112o111
.o1122112
..o122112
...oo1122
....o1112
....oxV12
....o1xx2
.....o122
.....o12V
......o22
......o23
.......oo
"""),
    "skull": ("bone", """
.........
....ooooo
..oo11111
.o1111111
.o1111111
o11111111
o11111112
o12VVV112
o1VVVVV12
o1VVVVV12
o12VVV22V
.o2222VVV
..oo22222
...o2V2V2
...o2V2V2
...o3V3V3
....ooooo
.........
"""),
    "eye": ("green", """
.........
........o
...oo...o
....o...o
.o..oo.oo
.oo..oooo
..ooowwww
..oowww11
.oowww111
oowwww12V
oowwww12V
.oowww223
..oowww33
...ooowww
.....oooo
....oo..o
....o...o
.........
"""),
    "crown": ("rust", """
.........
........o
o......o1
oo.....o1
o1o...o11
o11o..o11
.o11oo112
.o1111112
.o1111122
.o1112222
.o1222222
.oVVVVVVV
.o1rr12rr
.o2rr22rr
.o3333333
.oooooooo
.........
.........
"""),
    "gate": ("rust", """
.........
....ooooo
..oo11111
.o1112222
.o122oooo
o122oVVVV
o12oVVVVV
o12oVVVVV
o12oVVVVg
o12oVVVVV
o12oVVVgg
o12oVVVVV
o12oVVggg
o12oVVVVV
o12oVgggg
o13oVVVVV
ooooooooo
.........
"""),
    "axe": ("bone", """
.......oo
.oo....oh
o11o...oh
o112ooooh
o11122ooh
o1V1222Vh
o1V1222Vh
o1V1222Vh
o11122ooh
o112oooVh
o11o...oh
.oo....oh
.......oh
.......oh
.......oh
.......oh
.......oh
.......oo
"""),
    "dice": ("bone", """
........oo........
......oo11oo......
....oo111111oo....
..oo1111VV1111oo..
oo111111VV111111oo
oVVo1111111111oVVo
o222VV111111VV333o
o2VV22VV11VV33333o
o2VV2222VV3333VV3o
o2222222VV3333VV3o
o222VV22VV3333333o
o222VV22VV33VV333o
o2222222VV33VV333o
oo222VV2VV333333oo
..oo2VV2VV3333oo..
....oo22VV33oo....
......oooooo......
..................
"""),
    "crystal": ("green", """
..................
..................
....oooooooooo....
...o11x1111x22o...
..o11x111111x22o..
.o11x11111122x22o.
o1xxxxxxxxxxxxxx2o
.o11x11111122x33o.
.o112x111122x233o.
..o11x111122x33o..
...o11x1122x33o...
....o1x1122x3o....
....o11x22x33o....
.....o1x22x3o.....
......o1xx3o......
.......o23o.......
........oo........
..................
"""),
    "watch": ("rust", """
......ooo
......o..
......ooo
....oo111
..oo11www
.o11wwwwb
.o1wwwwwb
o11wwwwwb
o1wwwwwwb
o1bwwwwwb
o1wwwwwww
o12wwwwww
.o2wwwwww
.o23wwwww
..oo33wwb
....oo333
......ooo
.........
"""),
    "seal": ("red", """
....oo.oo
..oo11o11
.o1111111
.o11VVVVV
o11V22222
o1V22VV22
ooV22VV22
o1V22VV22
o1V22VV22
o1V22VV22
ooV222VVV
.o1V22222
.o11VVVVV
..oo13311
..o2oo33o
.o22oooo.
.o2oo2o..
.oo.oo...
"""),
}


def grid(art):
    rows = art.split()
    assert len(rows) == N, len(rows)
    rows = [r + r[::-1] if len(r) == N // 2 else r for r in rows]
    assert all(len(r) == N for r in rows), rows
    return [list(r) for r in rows]


def fix(name, g):
    if name == "watch":  # druga wskazówka i brak lustrzanych godzin
        for x in range(8, 13):
            g[10][x] = "b"
    return g


def render(name, state, tok):
    ramp, art = MARKS[name]
    g = fix(name, grid(art))
    look = {**{str(i + 1): c for i, c in enumerate(RAMP[ramp])}, **FIXED}
    im = Image.new("RGBA", (W, H))
    cell = {(x + PAD[0], y + PAD[1]): g[y][x] for y in range(N) for x in range(N) if g[y][x] != "."}
    if state == "blood":
        frame(im, set(cell), tok, random.Random("bt-" + name), ramp == "red")
    for p, ch in cell.items():
        if state == "off":
            if ch not in HOLES_FOR.get(name, HOLES):
                im.putpixel(p, tok["void"])
        else:
            im.putpixel(p, tok[look[ch]])
    return im


def frame(im, body, tok, rnd, gap):
    """Krew: obwódka wokół sylwetki i zacieki z dołu; `gap` – prześwit papieru wokół czerwonego znaku."""
    def ring(s, diag):
        near = [(1, 0), (-1, 0), (0, 1), (0, -1)] + ([(1, 1), (-1, 1), (1, -1), (-1, -1)] if diag else [])
        return {(x + a, y + b) for x, y in s for a, b in near} - s

    inner = ring(body, True)
    if gap:
        body, inner = body | inner, ring(body | inner, False)
    outer = ring(body | inner, False)
    paint = {p: "blood" for p in inner}
    for p in outer:
        if rnd.random() < 0.55 or p[1] > 16:
            paint[p] = "blood" if rnd.random() < 0.6 else "scab"
    low = {}
    for x, y in inner | outer:
        low[x] = max(low.get(x, 0), y)
    xs = [x for x in sorted(low) if 3 <= x <= 20]
    for x in (rnd.choice(xs[1:5]), rnd.choice(xs[7:10]), rnd.choice(xs[-5:-1])):
        n = rnd.randint(2, 6)
        for k in range(n):
            paint[(x, low[x] + k)] = "blood"
        paint[(x + 1, low[x])] = "blood"
        paint[(x, low[x] + n)] = "scab"
    for (x, y), c in paint.items():
        if 0 <= x < W and 0 <= y < H:
            im.putpixel((x, y), tok[c])


def manifest():
    """Dopisuje brakujące wpisy tuż przed końcem listy – reszta pliku bez zmian."""
    path = ROOT / "data/assets.json"
    txt = path.read_text()
    have = {a["id"] for a in json.loads(txt)["assets"]}
    rows = []
    for name in MARKS:
        for st in STATES:
            aid = f"char_mark_{name}_{st}"
            if aid not in have:
                rows.append("    " + json.dumps({
                    "id": aid, "file": f"assets/ui/char_marks/{aid}.png", "size": [W, H], "scale": 2, "frames": 1,
                    "category": "Interfejs", "status": "placeholder",
                    "source": "art/v3/gen_char_marks.py (pikselowa, tokeny palety, 24.12.2026)"}, ensure_ascii=False))
    if rows:
        at = txt.rindex("\n  ]")
        path.write_text(txt[:at] + ",\n" + ",\n".join(rows) + txt[at:])
        json.loads(path.read_text())
    print("manifest +", len(rows))


def main():
    src = json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]
    tok = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5)) + (255,)
           for t in src if t["value"].startswith("#")}
    OUT.mkdir(parents=True, exist_ok=True)
    for name in MARKS:
        for st in STATES:
            render(name, st, tok).save(OUT / f"char_mark_{name}_{st}.png", optimize=True)
    manifest()


if __name__ == "__main__":
    main()
