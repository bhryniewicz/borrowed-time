"""Feedback autora 14.11.2026 (Q-292, D243/D246, Z14): placeholdery v3 (ilustracja tuszem – gładkie formy, filtr
liniowy w grze, D175) dla nowych pozycji Lady i licznika Daniny. Rysowane wektorowo z supersamplingiem, obrys `ink`,
kolory z rampy materiałów (00_styl_i_zasady §8). Wszystkie wpisy w data/assets.json mają status `placeholder` –
do przerysowania przez autora / w paczce v3.
Wyjście:
  assets/sprites/v3/workshop/counter/item-floor-slot.png         counter_floor_slot   (240×280; ×0,45 na Ladzie)
  assets/sprites/v3/workshop/counter/item-bloodletting.png       counter_bloodletting (krew w misie)
  assets/sprites/v3/reduced/item-bloodletting_reduced.png        counter_bloodletting_reduced (ciemny płyn, F4)
  assets/sprites/v3/workshop/counter/item-press.png              counter_press        (prasa śrubowa, blady opar Dusz)
  assets/sprites/v3/workshop/counter/item-temper.png             counter_temper       (kowadło, rozgrzany pręt)
  assets/sprites/v3/reduced/icon_tribute_reduced.png             icon_tribute_reduced (kielich Daniny bez krwi)
Użycie: python3 art/v3/gen_feedback_14_11.py
"""
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SS = 4
W, H = 240, 280

INK = (0, 0, 0, 255)
VOID = (27, 26, 29, 255)
VOID2 = (36, 35, 42, 255)
PANEL = (53, 52, 65, 255)
ASH = (75, 74, 90, 255)
IRON_HI = (110, 108, 126, 255)
BONE = (243, 216, 216, 255)
BONE_S = (216, 181, 181, 255)
FLESH = (177, 139, 139, 255)
FLESH_D = (138, 106, 108, 255)
SCAB = (110, 23, 25, 255)
BLOOD = (172, 23, 23, 255)
ALARM = (239, 26, 26, 255)
WOOD = (96, 62, 52, 255)
WOOD_HI = (138, 96, 78, 255)
HOT = (255, 120, 40, 255)
HOT_HI = (255, 214, 120, 255)
DARK_LIQ = (44, 40, 48, 255)
LINE = 5 * SS


def canvas() -> tuple[Image.Image, ImageDraw.ImageDraw]:
    im = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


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


def floor_slot() -> None:
    im, d = canvas()
    # płyta posadzki 3/4 (romb) z nitami i kredowym obrysem miejsca
    poly(d, [(120, 150), (228, 204), (120, 258), (12, 204)], PANEL)
    poly(d, [(120, 164), (204, 204), (120, 244), (36, 204)], VOID2, 3 * SS)
    for x, y in [(120, 158), (220, 204), (120, 250), (20, 204)]:
        ell(d, (x - 6, y - 5, x + 6, y + 5), ASH, 2 * SS)
    for i in range(0, 8):  # kredowa przerywana linia wewnątrz
        t0, t1 = i / 8, i / 8 + 0.06
        for (ax, ay), (bx, by) in [((120, 176), (180, 204)), ((180, 204), (120, 232)), ((120, 232), (60, 204)),
                                   ((60, 204), (120, 176))]:
            d.line(s([(ax + (bx - ax) * t0, ay + (by - ay) * t0), (ax + (bx - ax) * t1, ay + (by - ay) * t1)]),
                   fill=BONE_S, width=3 * SS)
    # duży plus z kości nad płytą
    poly(d, [(104, 40), (136, 40), (136, 78), (174, 78), (174, 110), (136, 110), (136, 148), (104, 148), (104, 110),
             (66, 110), (66, 78), (104, 78)], BONE)
    poly(d, [(110, 46), (130, 46), (130, 84), (110, 84)], BONE, 0)
    save(im, "assets/sprites/v3/workshop/counter/item-floor-slot.png")


def bloodletting(reduced: bool) -> None:
    im, d = canvas()
    liq = DARK_LIQ if reduced else BLOOD
    liq_hi = PANEL if reduced else ALARM
    # lancet nad misą
    poly(d, [(150, 24), (176, 30), (120, 128), (110, 124)], IRON_HI)
    poly(d, [(150, 24), (176, 30), (196, 4), (172, 0)], WOOD_HI)
    # kropla
    poly(d, [(112, 140), (120, 158), (112, 168), (104, 158)], liq, 3 * SS)
    # misa z kości (widok 3/4)
    d.chord(s([(24, 150), (216, 270)])[0] + s([(24, 150), (216, 270)])[1], 0, 180, fill=BONE_S, outline=INK,
            width=LINE)
    ell(d, (24, 186, 216, 234), BONE)
    ell(d, (40, 194, 200, 228), liq, 3 * SS)
    d.arc((60 * SS, 200 * SS, 150 * SS, 222 * SS), 190, 250, fill=liq_hi, width=3 * SS)
    rect(d, (96, 258, 144, 272), FLESH_D, 3 * SS)
    save(im, "assets/sprites/v3/%s" % ("reduced/item-bloodletting_reduced.png" if reduced
                                        else "workshop/counter/item-bloodletting.png"))


def press() -> None:
    im, d = canvas()
    # rama drewniana
    rect(d, (30, 30, 58, 250), WOOD)
    rect(d, (182, 30, 210, 250), WOOD)
    rect(d, (20, 20, 220, 56), WOOD_HI)
    rect(d, (16, 240, 224, 266), WOOD)
    # śruba i pokrętło
    rect(d, (108, 56, 132, 134), IRON_HI)
    for y in range(64, 132, 12):
        d.line(s([(108, y), (132, y + 6)]), fill=INK, width=2 * SS)
    rect(d, (64, 6, 176, 20), PANEL, 3 * SS)
    ell(d, (108, 2, 132, 24), ASH, 3 * SS)
    # docisk i misa
    rect(d, (70, 134, 170, 154), PANEL)
    poly(d, [(64, 204), (176, 204), (162, 240), (78, 240)], BONE_S)
    # blady opar (Dusze) – kość, bez zieleni (zieleń tylko łaska)
    poly(d, [(120, 160), (130, 176), (136, 190), (130, 202), (120, 206), (110, 202), (104, 190), (110, 176)], BONE,
         3 * SS)  # płomyk Dusz (łza)
    d.line(s([(120, 160), (126, 150), (120, 142)]), fill=BONE_S, width=3 * SS)
    save(im, "assets/sprites/v3/workshop/counter/item-press.png")


def temper() -> None:
    im, d = canvas()
    # kowadło
    poly(d, [(18, 150), (200, 150), (226, 136), (226, 170), (176, 176), (156, 206), (84, 206), (64, 176), (18, 172)],
         PANEL)
    poly(d, [(18, 150), (200, 150), (226, 136), (226, 146), (204, 158), (18, 158)], IRON_HI, 0)
    poly(d, [(70, 206), (170, 206), (196, 260), (44, 260)], VOID2)
    # rozgrzany pręt na kowadle
    rect(d, (52, 128, 184, 146), HOT)
    d.line(s([(60, 134), (176, 134)]), fill=HOT_HI, width=4 * SS)
    # młot
    poly(d, [(140, 20), (152, 14), (214, 112), (202, 120)], WOOD_HI)
    rect(d, (112, 22, 184, 58), ASH)
    d.line(s([(118, 28), (178, 28)]), fill=IRON_HI, width=3 * SS)
    # iskry
    for x, y in [(40, 112), (196, 116), (100, 104), (162, 96)]:
        poly(d, [(x, y - 7), (x + 4, y), (x, y + 7), (x - 4, y)], HOT_HI, 2 * SS)
    save(im, "assets/sprites/v3/workshop/counter/item-temper.png")


def tribute_reduced() -> None:
    """Kielich Daniny (v3 item-tribute.png) bez krwi: czerwień → ciemny płyn (F4)."""
    im = Image.open(ROOT / "assets/sprites/v3/workshop/counter/item-tribute.png").convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a and r > 90 and r > g * 1.6 and r > b * 1.6:
                v = int((r + g + b) / 3 * 0.55)
                px[x, y] = (v + 8, v + 4, v + 10, a)
    out = ROOT / "assets/sprites/v3/reduced/icon_tribute_reduced.png"
    im.save(out)
    print("zapisano", out.relative_to(ROOT))


if __name__ == "__main__":
    floor_slot()
    bloodletting(False)
    bloodletting(True)
    press()
    temper()
    tribute_reduced()
