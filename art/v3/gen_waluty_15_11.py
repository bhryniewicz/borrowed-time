"""Waluty 15.11 (Q-317, D256): placeholdery v3 (ilustracja tuszem – gładkie formy, filtr liniowy w grze, D175) dla
nowych pozycji Lady. Rysowane wektorowo z supersamplingiem, obrys `ink`, kolory z rampy materiałów
(00_styl_i_zasady §8). Wpisy w data/assets.json mają status `placeholder` – do przerysowania.
Bez krwi w rysunkach (wosk pieczęci to nie krew), więc bez par `_reduced`.
Wyjście (240×280; ×0,4 na Ladzie):
  assets/sprites/v3/workshop/counter/item-hour-vial.png    counter_hour_vial   (T1: fiolka-klepsydra z piaskiem,
                                                                                korek z woskiem `scab`)
  assets/sprites/v3/workshop/counter/item-soul-wick.png    counter_soul_wick   (T2: świeca z kości, blady płomyk Duszy)
  assets/sprites/v3/workshop/counter/item-credit-hour.png  counter_credit_hour (T4: weksel – pergamin z klepsydrą,
                                                                                pieczęć i łańcuch)
Użycie: python3 art/v3/gen_waluty_15_11.py
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SS = 4
W, H = 240, 280

INK = (0, 0, 0, 255)
VOID2 = (36, 35, 42, 255)
PANEL = (53, 52, 65, 255)
ASH = (75, 74, 90, 255)
IRON_HI = (110, 108, 126, 255)
BONE = (243, 216, 216, 255)
BONE_S = (216, 181, 181, 255)
FLESH = (177, 139, 139, 255)
FLESH_D = (138, 106, 108, 255)
SCAB = (110, 23, 25, 255)
WOOD = (96, 62, 52, 255)
WOOD_HI = (138, 96, 78, 255)
GLASS = (88, 92, 110, 150)
GLASS_HI = (243, 216, 216, 120)
PARCH = (226, 200, 170, 255)
PARCH_S = (190, 160, 132, 255)
LINE = 5 * SS


def canvas() -> tuple[Image.Image, ImageDraw.ImageDraw]:
    im = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im, "RGBA")


def s(pts):
    return [(x * SS, y * SS) for x, y in pts]


def poly(d, pts, fill, line=LINE):
    d.polygon(s(pts), fill=fill, outline=INK, width=line)


def ell(d, box, fill, line=LINE):
    x0, y0, x1, y1 = box
    d.ellipse((x0 * SS, y0 * SS, x1 * SS, y1 * SS), fill=fill, outline=INK, width=line)


def rect(d, box, fill, line=LINE):
    x0, y0, x1, y1 = box
    d.rectangle((x0 * SS, y0 * SS, x1 * SS, y1 * SS), fill=fill, outline=INK, width=line)


def save(im: Image.Image, rel: str) -> None:
    out = ROOT / rel
    out.parent.mkdir(parents=True, exist_ok=True)
    im.resize((W, H), Image.LANCZOS).save(out)
    print("zapisano", rel)


def hour_vial() -> None:
    im, d = canvas()
    # fiolka w kształcie klepsydry: dwie bańki szkła, przewężenie, piasek `flesh` na dole i strużka
    poly(d, [(72, 70), (168, 70), (176, 108), (128, 156), (176, 204), (168, 258), (72, 258), (64, 204), (112, 156),
             (64, 108)], GLASS)
    poly(d, [(84, 220), (156, 220), (164, 252), (76, 252)], FLESH, 3 * SS)  # piasek na dole
    poly(d, [(96, 220), (120, 196), (144, 220)], FLESH, 3 * SS)  # kopczyk
    poly(d, [(90, 112), (150, 112), (126, 140), (114, 140)], FLESH, 3 * SS)  # reszta piasku w górnej bańce
    d.line(s([(120, 140), (120, 200)]), fill=FLESH, width=3 * SS)  # strużka
    d.line(s([(80, 84), (76, 104)]), fill=GLASS_HI, width=4 * SS)  # blik
    d.line(s([(78, 214), (74, 240)]), fill=GLASS_HI, width=4 * SS)
    # szyjka, korek, wosk `scab` z zaciekiem
    rect(d, (100, 46, 140, 72), GLASS, 4 * SS)
    rect(d, (96, 22, 144, 50), WOOD_HI)
    poly(d, [(92, 18), (148, 18), (152, 36), (140, 34), (136, 52), (128, 38), (100, 40), (90, 34)], SCAB, 4 * SS)
    # sznurek z metką (bez tekstu)
    d.line(s([(146, 40), (186, 70)]), fill=BONE_S, width=3 * SS)
    poly(d, [(180, 66), (210, 78), (202, 104), (172, 92)], BONE_S, 3 * SS)
    ell(d, (182, 76, 190, 84), VOID2, 2 * SS)
    save(im, "assets/sprites/v3/workshop/counter/item-hour-vial.png")


def soul_wick() -> None:
    im, d = canvas()
    # świecznik żelazny
    poly(d, [(56, 238), (184, 238), (204, 262), (36, 262)], PANEL)
    rect(d, (96, 220, 144, 240), ASH, 4 * SS)
    # świeca z kości / wosku `bone-shade`, zacieki
    rect(d, (90, 120, 150, 222), BONE_S)
    poly(d, [(90, 120), (150, 120), (150, 140), (140, 150), (134, 134), (120, 160), (110, 136), (100, 146), (90, 136)],
         BONE, 3 * SS)
    d.line(s([(98, 160), (98, 210)]), fill=BONE, width=4 * SS)  # blik z lewej-góry
    # knot
    d.line(s([(120, 120), (120, 98)]), fill=INK, width=4 * SS)
    # blady płomyk Duszy (kość – zieleń tylko łaska)
    poly(d, [(120, 22), (138, 54), (146, 80), (138, 100), (120, 106), (102, 100), (94, 80), (102, 54)], BONE, 4 * SS)
    poly(d, [(120, 58), (130, 78), (126, 94), (114, 94), (110, 78)], BONE_S, 2 * SS)
    # dymek-dusza
    for x, y, r in [(150, 30, 6), (162, 14, 4)]:
        ell(d, (x - r, y - r, x + r, y + r), BONE_S, 2 * SS)
    save(im, "assets/sprites/v3/workshop/counter/item-soul-wick.png")


def credit_hour() -> None:
    im, d = canvas()
    # weksel: zwinięty pergamin z rolkami, na nim mała klepsydra i pieczęć `scab`, łańcuch w dół
    rect(d, (40, 40, 200, 196), PARCH)
    for y in range(64, 180, 18):  # linie „tekstu” bez liter
        d.line(s([(56, y), (184 if y % 36 else 150, y)]), fill=PARCH_S, width=3 * SS)
    rect(d, (30, 28, 210, 46), PARCH_S)
    rect(d, (30, 190, 210, 208), PARCH_S)
    ell(d, (22, 26, 40, 48), FLESH_D, 3 * SS)
    ell(d, (200, 26, 218, 48), FLESH_D, 3 * SS)
    ell(d, (22, 188, 40, 210), FLESH_D, 3 * SS)
    ell(d, (200, 188, 218, 210), FLESH_D, 3 * SS)
    # klepsydra na wekslu
    rect(d, (78, 86, 122, 94), WOOD, 3 * SS)
    rect(d, (78, 150, 122, 158), WOOD, 3 * SS)
    poly(d, [(84, 94), (116, 94), (104, 122), (116, 150), (84, 150), (96, 122)], GLASS, 3 * SS)
    poly(d, [(88, 140), (112, 140), (114, 148), (86, 148)], FLESH, 2 * SS)
    # pieczęć woskowa
    ell(d, (130, 120, 178, 168), SCAB)
    ell(d, (140, 130, 168, 158), SCAB, 3 * SS)
    # łańcuch – ogniwa z żelaza
    for i, y in enumerate(range(210, 272, 16)):
        if i % 2 == 0:
            ell(d, (110, y, 130, y + 20), IRON_HI, 3 * SS)
        else:
            rect(d, (116, y, 124, y + 20), ASH, 3 * SS)
    save(im, "assets/sprites/v3/workshop/counter/item-credit-hour.png")


if __name__ == "__main__":
    hour_vial()
    soul_wick()
    credit_hour()
