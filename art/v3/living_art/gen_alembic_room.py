# Ożywione tło sali Alembiku (alembic_room_bg, ilustracja autora 02.01.2027: wielki kocioł z zieloną kipielą).
# Ilustracji NIE zmienia, tylko ją czyta. Ruch: data/living_art/alembic_room_bg.json.
#   python3 art/v3/living_art/gen_alembic_room.py [<katalog na podglądy warstwy.png i mapy.png>]
# Na ekranie widać x 430…1831; na kamieniach (y > 865) stoją naczynia AlembicSlot, więc dół i kocioł mają głębię 0.4.
import sys

import cv2
import numpy as np
from kit import Picture, blur, grown, inner, near

P = Picture("alembic_room_bg")
OUT = sys.argv[1] if len(sys.argv) > 1 else None
L = blur(cv2.cvtColor(np.uint8(P.art), cv2.COLOR_BGR2GRAY), 1.2)  # ta sama jasność co w P.dark
R = blur(P.art[..., 2] - P.art[..., 1], 1.2)


def otsu(v, area):
    """Próg, który najlepiej dzieli punkty obrysu na dwie grupy."""
    pick = np.uint8(np.clip(v[area > 0.5] * 2, 0, 255))
    return cv2.threshold(pick, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)[0] / 2


def figure(shape, seam):
    """Sylwetka dokładnie po brzegu mgły; od `seam` w dół, gdzie wycinek jest zszyty z ciałem – cały obrys."""
    area = P.poly(shape)
    level = otsu(L, area * (P.Y < seam))
    return np.maximum(grown(P.dark(area, level), 1) * area, area * (P.Y > seam) * (L < level + 4))


def cloth(shape):
    """Chorągiew: to, co czerwone w obrysie; u góry, gdzie ginie w mroku – cały obrys."""
    area = P.poly(shape)
    red = grown(grown(np.float32((R > otsu(R, grown(area, 12))) & (area > 0.5)), 3), -3)
    return np.maximum(red, grown(area, -4) * (P.Y < 250))


# --- postacie: cała sylwetka (oddech) i wycinki ---
BODY_L = P.poly([(470, 792), (478, 740), (486, 690), (496, 655), (530, 618), (533, 603), (546, 598), (562, 610),
                 (560, 634), (568, 655), (572, 694), (582, 744), (597, 792)])
BODY_NEAR = P.poly([(878, 860), (884, 830), (888, 750), (897, 737), (911, 729), (911, 717), (922, 712), (935, 721),
                    (932, 738), (947, 750), (950, 772), (941, 776), (951, 820), (954, 842), (962, 860)])
BODY_MID = P.poly([(1232, 864), (1237, 820), (1242, 780), (1256, 770), (1256, 758), (1265, 752), (1276, 760), (1275, 770),
                   (1290, 788), (1291, 806), (1285, 810), (1294, 864)])
BODY_FAR = P.poly([(1518, 866), (1526, 810), (1530, 778), (1544, 768), (1543, 757), (1553, 750), (1564, 758),
                   (1564, 768), (1577, 782), (1581, 802), (1575, 808), (1586, 866)])
BODIES = np.maximum.reduce([BODY_L, BODY_NEAR, BODY_MID, BODY_FAR])
BOOK = [(546, 664), (566, 660), (574, 666), (580, 662), (587, 646), (612, 645), (611, 653), (599, 670), (601, 680),
        (590, 692), (578, 694), (546, 696)]
HEADS = {  # nazwa: (obrys, od którego y zszyte z ciałem)
    "head_l": ([(514, 668), (516, 634), (528, 622), (529, 604), (538, 598), (553, 597), (565, 607), (565, 622),
                (560, 636), (566, 668)], 630),
    "head_near": ([(903, 764), (903, 742), (908, 730), (907, 716), (921, 710), (937, 718), (936, 738), (942, 748),
                   (942, 764)], 736),
    "head_mid": ([(1248, 798), (1250, 774), (1254, 768), (1254, 756), (1265, 750), (1278, 758), (1277, 770),
                  (1283, 778), (1283, 798)], 770),
    "head_far": ([(1535, 794), (1536, 774), (1542, 768), (1541, 754), (1553, 748), (1567, 755), (1566, 769),
                  (1572, 776), (1572, 794)], 768)}
FLAG_L = [(522, 0), (638, 0), (640, 372), (628, 388), (614, 382), (608, 420), (600, 462), (588, 486), (574, 470),
          (566, 420), (556, 400), (548, 348), (540, 366), (522, 364)]
FLAG_R = [(1654, 0), (1766, 0), (1768, 396), (1752, 412), (1744, 404), (1738, 440), (1726, 500), (1712, 504),
          (1698, 462), (1686, 430), (1680, 378), (1672, 394), (1656, 390)]

P.cut("book", figure(BOOK, 2000), avoid=BODY_L, edge=1)
for name, (shape, seam) in HEADS.items():
    P.cut(name, figure(shape, seam), avoid=BODIES, edge=1)
P.cut("flag_l", cloth(FLAG_L), guide="columns", soft=5, edge=1)
P.cut("flag_r", cloth(FLAG_R), guide="columns", soft=5, edge=1)

# --- kocioł ---
GLASS = P.poly([(856, 505), (880, 488), (950, 470), (1030, 464), (1110, 470), (1180, 486), (1198, 498), (1198, 828),
                (856, 828)])
BOIL = grown(GLASS * (1 - grown(np.maximum(BODY_NEAR, P.poly(HEADS["head_near"][0])), 2)), -2)
TANK = P.poly([(690, 865), (690, 420), (760, 390), (800, 390), (880, 310), (945, 290), (945, 250), (830, 300), (750, 300),
               (750, 260), (830, 265), (900, 215), (1020, 200), (1120, 215), (1150, 260), (1150, 300), (1230, 340),
               (1325, 370), (1325, 430), (1400, 450), (1420, 620), (1480, 800), (1480, 865)])
PIPES = P.poly([(765, 0), (815, 0), (815, 400), (765, 400)], [(1100, 0), (1620, 0), (1560, 190), (1400, 240), (1400, 340),
               (1300, 360), (1150, 300), (1130, 150)])
P.depth(0.2, 0.4, [(0.4, grown(np.maximum(TANK, BODIES), 6)), (0.4, 1.0 * (P.Y > 690) * (P.X < 860)),
                   (0.4, 1.0 * (P.Y > 800)), (0.4, 1.0 * (P.X < 290)), (0.4, 1.0 * (P.X > 1640) * (P.Y > 630))], soft=8)

# --- oddech postaci, każda w swoim rytmie (głowy i ręka oddychają z tej samej mapy) ---
for body, shape, x, feet, late, wide in ((BODY_L, BOOK, 535, 785, 0.0, 70), (BODY_NEAR, HEADS["head_near"][0], 920, 850, 0.35, 45),
                                         (BODY_MID, HEADS["head_mid"][0], 1265, 850, 0.6, 40),
                                         (BODY_FAR, HEADS["head_far"][0], 1553, 852, 0.15, 40)):
    top = int(np.flatnonzero(body.max(1) > 0.5)[0])
    P.breathe(np.maximum(body, P.poly(shape)), x=x, still_y=(top + (feet - top) * 0.45, feet), wide=wide, late=late, reach=14)
# --- płomyki świec i żar po prawej ---
for x, y, top, half in ((147, 500, 424, 14), (168, 755, 686, 14), (1788, 750, 700, 11), (1796, 938, 866, 20)):
    P.flame(P.poly([(x - half, y), (x - half * 0.6, top), (x + half * 0.6, top), (x + half, y)]), (x, y - 12), (x, top),
            y=0.25, reach=6)

# --- mgła: kipiel i para w górę, sala w bok ---
STEAM = P.poly([(900, 0), (1100, 0), (1135, 110), (1140, 205), (1020, 195), (900, 210)])
HALL = P.poly([(290, 360), (760, 250), (690, 420), (700, 790), (420, 790), (400, 700), (290, 600)],
              [(1420, 380), (1660, 300), (1660, 830), (1480, 830), (1430, 620)])
FLAGS = P.poly(FLAG_L, FLAG_R)
STILL = np.maximum.reduce([BODIES, TANK * (1 - BOIL), PIPES, FLAGS, P.poly(BOOK, *[h[0] for h in HEADS.values()])])
ARCHES = np.maximum(P.line([(1530, 870), (1530, 520), (1570, 440), (1640, 395), (1700, 390)], 84),
                    P.line([(470, 610), (540, 555), (620, 575), (670, 640), (690, 780)], 34))
P.mist(up=np.maximum(STEAM, BOIL), side=HALL, hold=[grown(STILL, 2), ARCHES], low=20, high=45, far=26, dark=0)
P.shine(np.maximum(HALL, STEAM) * (1 - near(STILL, 20)), soft=30)
P.glow(BOIL * inner(BOIL, 14), soft=3)
P.smoke_room((blur(grown(TANK, 2), 1), 0.92), (PIPES, 0.8), (BODIES, 0.85), full=blur(BOIL, 2))
P.save(OUT)
