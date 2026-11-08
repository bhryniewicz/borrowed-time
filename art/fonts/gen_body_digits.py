"""Cyfry Silkscreen dla tekstu ciągłego (Pixelify Sans 22 – `hd-body`), F9: „demon nie oszukuje w liczbach”.

Pixelify Sans 22 bez AA rysuje „5” ze ściętymi rogami jak „S”/„8”, „2” jak „Z” (zrzut karty ŁAŃCUCHA OKUPU
czytał się „+28%”). System designu w makietach pokazuje liczby fontem `display` (klasa `.num` – Silkscreen),
więc w grze cyfry w opisach też idą z Silkscreen:

- podzbiór Silkscreen-Regular (OFL, bez Reserved Font Name) – tylko 0–9, nazwa rodziny „BT Body Digits”;
- glify ×12/11 (upm zostaje 1000) → przy rozmiarze 22 cyfra = Silkscreen 24: piksel fontu 3 px ekranu,
  cyfra 12×15 px (Pixelify 22: ok. 11×14) – siatka całkowita;
- advance 5 px fontu (było 6) – szerokość zbliżona do cyfr Pixelify, 1 px odstępu z lewej;
- metryki pionowe = Pixelify Sans (linia 28 px zostaje).

`assets/fonts/pixelify.tres` = FontVariation: base `BTBodyDigits.ttf`, fallback `PixelifySans-Variable.ttf`
(cyfry z bazy, reszta z Pixelify) – generuje `art/theme/gen_theme.py`.

Uruchomienie (wymaga fontTools): python3 art/fonts/gen_body_digits.py
"""
from pathlib import Path

from fontTools.subset import Options, Subsetter
from fontTools.ttLib import TTFont
from fontTools.ttLib.scaleUpem import scale_upem

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "assets/fonts/Silkscreen-Regular.ttf"
BODY = ROOT / "assets/fonts/PixelifySans-Variable.ttf"
OUT = ROOT / "assets/fonts/BTBodyDigits.ttf"
UPM = 1000
SCALE_NUM, SCALE_DEN = 12, 11  # 22 px → wygląd Silkscreen 24
ADVANCE_PX = 5  # piksele fontu Silkscreen (1 px = 125 j.)
NAME = "BT Body Digits"


def main() -> None:
    f = TTFont(SRC)
    opts = Options()
    opts.name_IDs = ["*"]
    opts.notdef_outline = True
    opts.layout_features = []
    sub = Subsetter(options=opts)
    sub.populate(unicodes=[ord(c) for c in "0123456789"])
    sub.subset(f)
    assert f["head"].unitsPerEm == UPM
    # skalowanie glifów: scale_upem do większego upm, potem upm z powrotem 1000
    scale_upem(f, UPM * SCALE_NUM // SCALE_DEN)
    f["head"].unitsPerEm = UPM
    px = 125 * SCALE_NUM / SCALE_DEN
    cmap = f.getBestCmap()
    for cp in cmap.values():
        _adv, lsb = f["hmtx"][cp]
        f["hmtx"][cp] = (round(ADVANCE_PX * px), lsb)
    body = TTFont(BODY)
    f["hhea"].ascent, f["hhea"].descent, f["hhea"].lineGap = body["hhea"].ascent, body["hhea"].descent, body["hhea"].lineGap
    o, b = f["OS/2"], body["OS/2"]
    o.sTypoAscender, o.sTypoDescender, o.sTypoLineGap = b.sTypoAscender, b.sTypoDescender, b.sTypoLineGap
    o.usWinAscent, o.usWinDescent = b.usWinAscent, b.usWinDescent
    for rec in f["name"].names:
        if rec.nameID in (1, 4, 16, 21):
            rec.string = NAME
        elif rec.nameID == 6:
            rec.string = NAME.replace(" ", "")
        elif rec.nameID == 3:
            rec.string = NAME + " (subset of Silkscreen, OFL)"
    f.save(OUT)
    print("zapisano", OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
