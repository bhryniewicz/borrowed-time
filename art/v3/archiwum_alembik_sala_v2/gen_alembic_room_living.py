# Ożywione tło sali Alembiku (alembic_room_bg). Ilustracji NIE zmienia, tylko ją czyta. Ruch: data/living_art/alembic_room_bg.json.
#   python3 art/v3/living_art/gen_alembic_room.py [<katalog na podglądy warstwy.png i mapy.png>]
# Na ekranie widać x 263…1664; na ladzie (y > 750) leżą przegrody AlembicSlot, więc lada, piec i kolba mają głębię 0.4 (stoją).
import sys

import cv2
import numpy as np
from kit import Picture, blur, grown, near, smooth

P = Picture("alembic_room_bg")
OUT = sys.argv[1] if len(sys.argv) > 1 else None

# --- postacie ---
SCHOLAR = P.dark(P.poly([(386, 740), (386, 640), (420, 560), (460, 522), (620, 505), (620, 600), (560, 640), (556, 675),
                         (515, 680), (515, 740)]), 33)
ARM_L = [(577, 510), (602, 510), (602, 538), (610, 545), (610, 560), (616, 570), (616, 588), (606, 598), (592, 599),
         (579, 594), (575, 586), (572, 592), (568, 604), (554, 622), (540, 640), (508, 628), (514, 598), (532, 596),
         (550, 576), (562, 564), (564, 550), (577, 542)]
HEAD_L = [(424, 606), (423, 575), (430, 565), (446, 561), (448, 545), (465, 528), (478, 526), (495, 530), (515, 550),
          (513, 564), (504, 570), (506, 600), (504, 628), (424, 628)]
BODY_L = P.poly([(386, 740), (388, 645), (404, 612), (428, 590), (500, 590), (555, 615), (553, 670), (515, 680), (515, 740)])
HEAD_R = [(1300, 640), (1303, 615), (1315, 607), (1330, 598), (1332, 588), (1350, 582), (1370, 585), (1381, 602),
          (1380, 615), (1371, 618), (1373, 645), (1366, 668), (1300, 668)]
BODY_R = P.poly([(1260, 728), (1262, 685), (1290, 630), (1372, 635), (1400, 668), (1452, 695), (1452, 712), (1380, 702),
                 (1356, 690), (1356, 728)])
# --- sztandary ---
FLAG_L = [(563, 90), (689, 90), (689, 342), (672, 342), (668, 326), (658, 324), (659, 372), (652, 386), (643, 386),
          (643, 440), (623, 442), (617, 364), (604, 358), (604, 342), (592, 340), (591, 276), (584, 300), (574, 306),
          (563, 290)]
FLAG_R = [(1521, 120), (1650, 120), (1650, 340), (1633, 352), (1624, 348), (1624, 330), (1610, 342), (1610, 385),
          (1599, 392), (1599, 440), (1579, 442), (1577, 404), (1566, 392), (1566, 354), (1551, 344), (1549, 288),
          (1543, 312), (1521, 306)]
# --- to, co stoi ---
STILL = P.poly([(905, 264), (1025, 264), (1025, 298), (1010, 342), (1090, 340), (1150, 380), (1190, 430), (1230, 440),
                (1230, 520), (1215, 645), (1158, 645), (1140, 520), (1150, 440), (1110, 395), (1012, 385), (1010, 430),
                (1060, 455), (1104, 520), (1140, 575), (1140, 620), (1230, 740), (1540, 745), (1540, 1080), (390, 1080),
                (390, 745), (700, 740), (785, 620), (785, 570), (826, 545), (830, 500), (870, 455), (918, 428), (918, 300),
                (905, 298)])

L = blur(P.art.mean(-1), 1.0)
R = blur(P.art[..., 2] - P.art[..., 1], 1.2)


def figure(shape, seam):
    """Sylwetka dokładnie po brzegu mgły (obrys z ręki zostawiał jasną obwódkę); przy nasadzie cały wielokąt."""
    area = P.poly(shape)
    m = P.dark(area, otsu(L, area))
    return np.maximum(grown(m, 1) * area, area * (P.Y > seam) * (L < otsu(L, area)))


def cloth(shape):
    """Sztandar: to, co czerwone w obrysie; u góry, gdzie ginie w mroku – cały obrys."""
    area = P.poly(shape)
    red = grown(grown(np.float32((R > otsu(R, grown(area, 12))) & (area > 0.5)), 3), -3)
    return np.maximum(red, grown(area, -4) * (P.Y < 245))


def otsu(v, area):
    """Próg, który najlepiej dzieli punkty obrysu na dwie grupy."""
    pick = np.uint8(np.clip(v[area > 0.5] * 4, 0, 255))
    return cv2.threshold(pick, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)[0] / 4


DARK = np.maximum(SCHOLAR, BODY_L)
P.cut("arm_l", figure(ARM_L, 620), avoid=DARK, edge=1)
P.cut("head_l", figure(HEAD_L, 598), avoid=DARK, edge=1)
P.cut("head_r", figure(HEAD_R, 640), avoid=BODY_R, edge=1)
P.cut("flag_l", cloth(FLAG_L), guide="columns", soft=5, edge=1)
P.cut("flag_r", cloth(FLAG_R), guide="columns", soft=5, edge=1)

P.depth(0.18, 0.4, [(0.3, np.maximum(BODY_L, BODY_R)), (0.4, grown(STILL, 6)), (0.4, 1.0 * (P.Y > 722))], soft=7)
# łańcuchy pod stropem
P.sway(P.line([(263, 168), (330, 135), (420, 75), (500, 10)], 34), (500, 10), (263, 170), x=0.5, y=0.9)
P.sway(P.line([(1180, 205), (1260, 232), (1330, 205), (1400, 145), (1480, 20)], 34), (1480, 20), (1260, 235), x=0.6, y=0.9)
# dalekie postacie kiwają się, każda w innej chwili
for shape, base, top, way in (
        ([(600, 660), (602, 622), (642, 622), (644, 672), (640, 700), (585, 700)], (620, 712), (620, 625), 1.0),
        ([(664, 700), (668, 640), (700, 628), (712, 660), (708, 712)], (690, 722), (690, 632), -0.8),
        ([(706, 640), (704, 606), (718, 592), (740, 606), (742, 660), (716, 664)], (724, 680), (722, 596), 0.9),
        ([(298, 640), (300, 556), (322, 545), (344, 560), (346, 640)], (322, 650), (322, 548), 1.0)):
    P.sway(P.poly(shape), base, top, x=way, y=0.15, waves=0.1 if way > 0 else 0.5, reach=8)
# oddech dwóch uczonych (głowy i ręka oddychają z tej samej mapy)
P.breathe(np.maximum(BODY_L, P.poly(HEAD_L, ARM_L)), x=470, still_y=(630, 725), wide=120, reach=16)
P.breathe(np.maximum(P.poly(HEAD_R), BODY_R * (P.X < 1380)), x=1320, still_y=(630, 715), wide=110, late=0.4, reach=16)
# płomyki świec
for x, y, h in ((629, 722, 52), (1576, 712, 70)):
    P.flame(P.poly([(x - 9, y - 10), (x - 7, y - h), (x + 7, y - h), (x + 9, y - 10)]), (x, y - 14), (x, y - h), y=0.25, reach=5)
# zielona para nad szyjką i mgła w sali
STEAM = P.poly([(948, 262), (1008, 262), (1006, 190), (1050, 90), (1120, 0), (900, 0), (940, 120), (955, 200)])
HALL = P.poly([(300, 250), (900, 300), (815, 470), (815, 560), (690, 600), (560, 600), (400, 520), (300, 640)],
              [(1030, 300), (1200, 330), (1260, 560), (1230, 690), (1150, 660), (1110, 540), (1060, 440)],
              [(1385, 440), (1500, 440), (1500, 650), (1400, 640)])
FLAGS = P.poly(FLAG_L, FLAG_R)
P.mist(up=STEAM, side=HALL, hold=[grown(STILL, 4), BODY_L, BODY_R, FLAGS, P.poly(HEAD_L, ARM_L, HEAD_R)])
P.shine(np.maximum(HALL, STEAM) * (1 - near(STILL, 20)), soft=40)
# ciecz: kolba i próbówka odbieralnika
LIQUID = P.poly([(836, 574), (842, 540), (880, 512), (965, 496), (1050, 512), (1086, 540), (1090, 574)])
VIAL = P.poly([(1163, 572), (1210, 572), (1210, 618), (1196, 634), (1176, 634), (1163, 618)])
TUBE = P.poly([(1164, 520), (1209, 520), (1209, 620), (1196, 634), (1176, 634), (1164, 620)])
P.glow(np.maximum(LIQUID * smooth(492, 545, P.Y), VIAL * 0.8), soft=3)
# dym za kolbą i za ladą
P.smoke_room((blur(STILL, 1), 0.92), (BODY_L, 0.5), (BODY_R, 0.5),
             full=blur(np.maximum(LIQUID, TUBE), 2))  # bąbelki i kropla w szkle
P.save(OUT)
