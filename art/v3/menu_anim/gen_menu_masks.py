# Mapy do ożywienia tła menu (menu_office) – shaders/menu_alive.gdshader. Ilustracji NIE zmienia, tylko ją czyta.
#   python3 art/v3/menu_anim/gen_menu_masks.py
# depth: R głębia (jasne = bliżej), G faza świecy, B waga języka płomienia
# sway : R chorągwie i żyrandol (waga wychylenia), G oddech urzędników, B faza ruchu obszaru
# light: R blask świec, G zielone światło okien, B mgła
import cv2
import numpy as np

DIR = "assets/sprites/v3/menu/"
W, H = 1920, 1080
Y, X = np.mgrid[0:H, 0:W].astype(np.float32)

# świece: x, czubek, podstawa, zasięg blasku, siła
CANDLES = [(323, 686, 722, 150, 1.0), (1006, 801, 845, 170, 1.0), (1790, 643, 681, 160, 1.0),
           (914, 706, 741, 95, 0.9), (1672, 738, 752, 60, 0.7)]
# chorągwie: lewa, prawa, koniec, siła (dłuższe i bliższe mocniej)
BANNERS = [(162, 254, 410, 1.0), (774, 879, 458, 1.0), (1067, 1122, 700, 0.5), (1782, 1880, 448, 1.0)]
BANNER_TOP = {2: 430}
# urzędnicy: środek, czubek kaptura, blat, pół szerokości, siła
CLERKS = [(515, 607, 800, 80, 0.7), (652, 625, 780, 50, 0.45), (785, 668, 950, 165, 1.0), (1003, 660, 750, 48, 0.5),
          (1245, 632, 760, 55, 0.6), (1386, 670, 755, 35, 0.4), (1552, 640, 785, 62, 0.65)]
# głębia: wielokąt, odległość 0 (ściana) … 1 (pierwszy plan)
SHAPES = [
    (0.22, [(915, 465), (990, 400), (1540, 400), (1560, 740), (915, 740)]),
    (0.02, [(1165, 420), (1415, 420), (1415, 720), (1165, 720)]),
    (0.38, [(280, 465), (375, 470), (380, 535), (570, 550), (620, 580), (750, 600), (920, 640), (980, 760), (280, 800)]),
    (0.38, [(1630, 530), (1730, 485), (1870, 495), (1880, 700), (1640, 760)]),
    (0.5, [(440, 800), (440, 700), (480, 610), (545, 610), (580, 690), (610, 740), (610, 800)]),
    (0.45, [(960, 760), (965, 690), (1003, 660), (1050, 700), (1055, 760)]),
    (0.45, [(1175, 760), (1215, 640), (1260, 632), (1292, 700), (1292, 760)]),
    (0.5, [(1390, 790), (1495, 760), (1500, 690), (1560, 640), (1600, 720), (1700, 750), (1700, 850), (1390, 850)]),
    (0.55, [(0, 440), (110, 440), (300, 510), (300, 640), (420, 770), (420, 850), (0, 850)]),
    (0.6, [(1700, 690), (1920, 680), (1920, 1080), (1590, 1080), (1590, 930), (1740, 830)]),
    (0.72, [(0, 800), (140, 810), (230, 860), (240, 1080), (0, 1080)]),
    (0.9, [(320, 905), (610, 890), (700, 770), (725, 690), (790, 668), (845, 730), (850, 780), (950, 780), (940, 850),
           (965, 800), (1050, 765), (1160, 770), (1230, 865), (1230, 1080), (320, 1080)]),
]


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def blur(m, s):
    return cv2.GaussianBlur(m, (0, 0), s)


def nearest(points):
    """Faza stała w całym obszarze najbliższego punktu – granice wypadają tam, gdzie waga jest zerem."""
    d = np.stack([np.hypot(X - x, (Y - y) * k) for x, y, k, _ in points])
    return np.array([p for *_, p in points], np.float32)[d.argmin(0)]


def apart(layers, phases):
    """Waga najsilniejszego obszaru minus drugiego – na styku zero, więc różne fazy nie rozrywają obrazu."""
    s = np.stack(layers)
    order = np.sort(s, 0)
    return order[-1] - order[-2], np.array(phases, np.float32)[s.argmax(0)]


def save(name, r, g, b):
    im = np.stack([b, g, r], -1)
    im = cv2.resize(np.clip(im, 0, 1), (W // 2, H // 2), interpolation=cv2.INTER_AREA)
    cv2.imwrite(DIR + name, np.uint8(np.round(im * 255)))


def main():
    art = cv2.imread(DIR + "menu-office.png").astype(np.float32) / 255
    b, g, r = cv2.split(art)

    depth = 0.1 + 0.5 * smooth(760, 1080, Y)
    for d, pts in SHAPES:
        m = np.zeros((H, W), np.float32)
        cv2.fillPoly(m, [np.array(pts, np.int32)], 1.0)
        m = blur(m, 9)
        depth = depth * (1 - m) + d * m
    depth = blur(depth, 5)

    flame, glows = np.zeros_like(X), []
    for x, top, base, reach, k in CANDLES:
        tall = smooth(top + 20, top + 2, Y) * smooth(top - 26, top - 6, Y)  # sam płomień, wosk stoi
        flame = np.maximum(flame, k * tall * (1 - smooth(7, 26, abs(X - x))))
        far = (X - x) ** 2 + ((Y - (top + base) / 2) * 1.15) ** 2
        glows.append(k * np.exp(-far / (2 * (reach * 0.55) ** 2)))
    glow, candle_phase = apart(glows, [(i * 0.37 + 0.05) % 0.95 for i in range(len(CANDLES))])

    sway = np.zeros_like(X)
    for i, (x0, x1, end, k) in enumerate(BANNERS):
        top = BANNER_TOP.get(i, 0)
        down = np.clip((Y - top) / (end - top), 0, 1) ** 1.4 * (1 - smooth(end + 4, end + 40, Y))
        side = smooth(x0 - 34, x0 - 2, X) * (1 - smooth(x1 + 2, x1 + 34, X))
        sway = np.maximum(sway, k * down * side)
    lamp = np.hypot((X - 1438) / 158, (Y - 165) / 60)
    lamp = np.maximum(1 - smooth(1.0, 1.45, lamp), smooth(0, 130, Y) * (1 - smooth(120, 170, Y)) * (1 - smooth(110, 165, abs(X - 1438))))
    sway = np.maximum(sway, 0.3 * lamp)  # ledwo – żeby nie kołysał się jak dzwon

    people = []
    for x, top, base, half, k in CLERKS:
        up = (1 - smooth(top + (base - top) * 0.25, base, Y)) * smooth(top - 30, top - 2, Y)
        wide = half * (0.5 + 0.5 * smooth(top + (base - top) * 0.15, top + (base - top) * 0.5, Y))  # kaptur, barki
        people.append(k * up * (1 - smooth(wide * 0.85, wide * 1.3 + 8, abs(X - x))))
    clerk, who = apart(people, [(i * 0.29 + 0.08) % 0.9 for i in range(len(CLERKS))])
    spots = [((a + c) / 2, e * 0.6, 0.35, 0.1 + 0.21 * i) for i, (a, c, e, _) in enumerate(BANNERS)] + [(1438, 120, 0.8, 0.55)]
    phase = nearest(spots)
    # fala idzie po tkaninie w dół
    phase = np.where(nearest([(x, y, k, 0.0) for x, y, k, _ in spots[:-1]] + [(1438, 120, 0.8, 1.0)]) < 0.5,
                     phase + 0.16 * Y / 450, phase)
    phase = np.where(clerk > sway, who, phase)

    green = blur(smooth(0.035, 0.3, g - np.maximum(r, b) * 0.9), 4)
    mist = smooth(430, 760, Y) * (0.35 + 0.65 * (1 - smooth(0.3, 0.85, depth)))
    mist = np.maximum(mist, 0.55 * smooth(900, 1080, Y))

    save("menu-office-depth.png", depth, candle_phase, flame)
    save("menu-office-sway.png", sway, clerk, phase)
    save("menu-office-light.png", glow, green, blur(mist, 8))


if __name__ == "__main__":
    main()
