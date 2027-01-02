# Tło podsumowania po wygranej – mapy i wycinki ożywionej ilustracji. Ilustracji NIE zmienia, tylko ją czyta.
#   python3 art/v3/living_art/gen_summary_win.py [<katalog na podglądy>]
# Tłum na galerii (postacie i uniesione ręce osobno), cienie tłumu na dole, pięć chorągwi, żyrandol (mapa kołysania),
# płomyki. Prawą stronę (x od 1080) zakrywa na ekranie druk raportu.
import sys

import cv2
import numpy as np

from kit import Picture, blur, grown

P = Picture("summary_bg_win")
OUT = sys.argv[1] if len(sys.argv) > 1 else None


def tight(pts, flag=False):
    """Obrys przyciągnięty do malunku: sama ciemna sylwetka w wielokącie, bez jasnej obwódki mgły. `flag` – chorągiew
    gasnąca ku górze: czerwień liczona względem najczerwieńszego miejsca w okolicy wiersza."""
    area, near_by = P.poly(pts), grown(P.poly(pts), 5) > 0.5
    art = np.uint8(blur(P.art, 0.8))
    if flag:
        v = np.maximum(np.float32(art[..., 2]) - art[..., 1], 0)
        top = np.float32([np.percentile(r[n], 90) if n.any() else 0 for r, n in zip(v, near_by)])
        low = np.float32([np.percentile(r[n], 3) if n.any() else 0 for r, n in zip(v, near_by)])
        top = blur(cv2.dilate(top[:, None], np.ones((31, 1))), 8)
        m = np.uint8((v > (top + low[:, None] * 1.9) * 0.35) & (area > 0.5))
    else:
        v = 255 - cv2.cvtColor(art, cv2.COLOR_BGR2GRAY)
        level, _ = cv2.threshold(v[near_by].reshape(-1, 1), 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)
        m = np.uint8((v > level) & (area > 0.5))
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8))
    lines, _ = cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    out = np.zeros_like(m)
    big = max(cv2.contourArea(c) for c in lines)
    cv2.drawContours(out, [c for c in lines if cv2.contourArea(c) > big * 0.12], -1, 1, -1)
    return np.float32(out)


# --- tłum na galerii, od lewej ---
TALL_ARM = [(226, 189), (237, 196), (250, 192), (250, 212), (243, 226), (241, 242), (244, 262), (248, 280), (262, 300),
            (262, 330), (206, 330), (209, 300), (206, 278), (209, 255), (206, 240), (212, 230), (218, 222), (214, 205),
            (218, 199)]
TALL = [(206, 290), (214, 282), (246, 282), (258, 292), (268, 284), (274, 266), (296, 257), (312, 268), (320, 284),
        (328, 292), (331, 318), (322, 336), (330, 362), (336, 400), (324, 425), (330, 452), (204, 420), (206, 385),
        (214, 340), (208, 315)]
BENT_ARM = [(412, 343), (428, 334), (432, 325), (442, 321), (454, 327), (457, 335), (449, 349), (438, 352), (430, 362),
            (428, 385), (395, 385), (395, 352)]
BENT = [(338, 398), (350, 372), (364, 360), (376, 348), (386, 332), (402, 329), (416, 340), (440, 345), (432, 380),
        (420, 388), (427, 418), (430, 465), (340, 452), (346, 430)]
SMALL = [(440, 406), (446, 390), (458, 382), (470, 387), (480, 396), (483, 418), (476, 430), (488, 444), (500, 482),
         (428, 462), (424, 430), (430, 416)]
BIG_LEFT = [(498, 310), (510, 302), (522, 312), (520, 324), (518, 332), (527, 352), (538, 374), (552, 390), (545, 430),
            (508, 430), (510, 410), (498, 376), (494, 352), (489, 342), (498, 326)]
BIG_RIGHT = [(606, 400), (624, 392), (632, 380), (642, 374), (638, 358), (650, 352), (663, 364), (660, 378), (657, 384),
             (661, 396), (652, 416), (640, 426), (622, 444), (590, 440), (590, 400)]
BIG = [(508, 400), (534, 372), (552, 372), (558, 352), (572, 344), (588, 352), (596, 364), (598, 386), (596, 394),
       (608, 399), (624, 396), (628, 436), (618, 450), (615, 470), (618, 518), (508, 486), (518, 450), (516, 420)]
HOOD = [(643, 480), (650, 462), (664, 446), (680, 454), (690, 478), (688, 488), (700, 498), (704, 540), (620, 522),
        (630, 500), (646, 490)]
LAST = [(700, 510), (716, 506), (724, 496), (732, 490), (728, 480), (732, 460), (752, 446), (768, 452), (782, 480),
        (800, 488), (806, 506), (820, 530), (818, 560), (820, 584), (702, 540)]
# --- cienie tłumu na dole (miękkie) ---
LOW_ARM = [(70, 870), (100, 812), (150, 788), (196, 752), (206, 720), (222, 708), (246, 722), (238, 756), (226, 796),
           (206, 846), (176, 884), (120, 910)]
LOW_HEAD = [(222, 1020), (232, 915), (246, 868), (290, 842), (322, 862), (336, 905), (346, 960), (380, 1020)]
LOW_SIDE = [(350, 1020), (372, 940), (380, 890), (410, 866), (438, 890), (430, 925), (420, 970), (420, 1020)]
# --- chorągwie ---
FLAG_LEFT = [(158, 0), (242, 0), (236, 120), (214, 158), (182, 186), (156, 140)]
FLAG_MID = [(788, 185), (880, 185), (878, 300), (877, 400), (862, 408), (850, 402), (842, 424), (826, 444), (808, 426),
            (806, 400), (788, 394), (784, 370)]
FLAG_RIGHT = [(1478, 70), (1586, 70), (1596, 300), (1606, 410), (1574, 412), (1548, 474), (1508, 436), (1484, 456),
              (1474, 300)]
FLAG_LOW = [(380, 464), (446, 468), (444, 560), (434, 660), (426, 762), (406, 752), (396, 764), (366, 808), (362, 740),
            (374, 620)]
FLAG_LOW2 = [(670, 536), (728, 552), (726, 680), (722, 838), (702, 812), (664, 798), (668, 660)]

TORSOS = P.poly(TALL, BENT, SMALL, BIG, HOOD, LAST)
P.cut("low_arm", LOW_ARM, kind="haze")
P.cut("low_head", LOW_HEAD, kind="haze")
P.cut("low_side", LOW_SIDE, kind="haze")
P.cut("flag_low", tight(FLAG_LOW, True), edge=2, grow=16)
P.cut("flag_low2", tight(FLAG_LOW2, True), edge=2, grow=16)
P.cut("big_left", tight(BIG_LEFT), behind=P.poly(BIG), edge=2, grow=9)
P.cut("big_right", tight(BIG_RIGHT), behind=P.poly(BIG), edge=2, grow=9)
P.cut("big", tight(BIG), avoid=TORSOS, edge=2, grow=9)
P.cut("hood", tight(HOOD), avoid=TORSOS, edge=2, grow=9)
P.cut("last", tight(LAST), avoid=TORSOS, edge=2, grow=9)
P.cut("bent_arm", tight(BENT_ARM), behind=P.poly(BENT), edge=2, grow=9)
P.cut("bent", tight(BENT), avoid=TORSOS, edge=2, grow=9)
P.cut("small", tight(SMALL), avoid=TORSOS, edge=2, grow=9)
P.cut("tall_arm", tight(TALL_ARM), behind=P.poly(TALL), edge=2, grow=9)
P.cut("tall", tight(TALL), avoid=TORSOS, edge=2, grow=9)
P.cut("flag_left", tight(FLAG_LEFT, True), edge=2, grow=16)
P.cut("flag_mid", tight(FLAG_MID, True), edge=2, grow=16)
P.cut("flag_right", tight(FLAG_RIGHT, True), edge=2, grow=16)

# --- mapy ---
GALLERY = P.poly([(0, 205), (200, 290), (200, 410), (330, 455), (500, 482), (820, 588), (1000, 560), (1000, 1080),
                  (0, 1080)])
LAMP = P.poly([(736, 0), (1215, 0), (1205, 90), (1130, 150), (1000, 172), (980, 206), (950, 172), (820, 156), (740, 80)])
P.depth(0.2, 0.4, [(0.5, GALLERY), (0.45, LAMP)])
P.sway(LAMP, (980, -160), (980, 205), x=1.0, y=0.12, waves=0.0, reach=24)
for base, tip, half in (((100, 234), (106, 140), 26), ((910, 558), (912, 496), 28), ((1078, 870), (1078, 785), 28),
                        ((1190, 682), (1190, 590), 24), ((1245, 674), (1245, 580), 28), ((1850, 690), (1850, 600), 26)):
    P.flame(P.poly([(base[0] - half, base[1]), (tip[0] - half * 0.6, tip[1]), (tip[0] + half * 0.6, tip[1]),
                    (base[0] + half, base[1])]), base, tip, x=1.3, y=0.7)
P.mist(up=P.poly([(240, 0), (760, 0), (900, 590), (200, 400)]), side=1.0 * (P.Y > 660), hold=[GALLERY * (P.Y < 660), LAMP])
P.shine(P.poly([(0, 0), (1000, 0), (1000, 590), (820, 588), (500, 482), (200, 410), (0, 205)]))
P.glow(P.poly([(350, 60), (660, 60), (700, 480), (430, 460), (340, 380)]), soft=30)
P.smoke_room((GALLERY * (P.Y < 640), 0.8))
P.save(OUT)
